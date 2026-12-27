import 'dart:convert';
import 'dart:io';

import 'package:aqwaa/main.dart';
import 'package:aqwaa/features/campus.dart';
import 'package:aqwaa/features/learning/domain/catalog.dart';
import 'package:aqwaa/features/live/data/mock_live.dart';
import 'package:aqwaa/features/teachers/data/mock_teachers.dart';
import 'package:aqwaa/features/teachers/domain/teachers.dart';
import 'package:aqwaa/features/chat/data/mock_chat.dart';
import 'package:aqwaa/features/chat/domain/chat.dart';
import 'package:aqwaa/features/billing/data/mock_payment.dart';
import 'package:aqwaa/features/billing/domain/payment.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Json read(String name) =>
      jsonDecode(File('assets/data/$name.json').readAsStringSync());
  final catalog = Catalog.fromJson(read('learning'), DateTime.now());
  final seed = read('campus');
  testWidgets(
    'separate account state for billing, teacher, messages and attendance',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      rootBundle.evict('assets/data/campus.json');
      final scope = ProviderContainer();
      addTearDown(scope.dispose);
      final first = await scope.read(
        campusProvider((email: 'student@aqwaa.test', catalog: catalog)).future,
      );
      final second = await scope.read(
        campusProvider((email: 'new@example.test', catalog: catalog)).future,
      );
      await first.faculty.select('t1');
      expect(second.faculty.selected, isNull);
      expect(second.live.sessions.any((v) => v.attended), isFalse);
      expect(first.live.sessions.any((v) => v.attended), isTrue);
      expect(second.chat, isNot(same(first.chat)));
      final pay = first.checkout('career', PaymentMethod.wallet);
      await tester.pump(const Duration(seconds: 1));
      expect(await pay, isNotNull);
      expect(second.billing.current, isNull);
    },
  );
  test('attachment and voice limits are enforced in the domain', () {
    Message media(Kind kind, int size, int duration) => Message(
      kind,
      ['clip', 'clip'],
      DateTime.now(),
      mine: true,
      seconds: duration,
      bytes: size > 0 ? Uint8List(size) : null,
    );
    expect(media(Kind.image, 100, 0).validFor('direct-t1'), isTrue);
    expect(
      media(Kind.file, Message.attachmentLimit + 1, 0).validFor('group-web'),
      isFalse,
    );
    expect(media(Kind.voice, 0, 60).validFor('direct-t1'), isTrue);
    expect(media(Kind.voice, 0, 61).validFor('direct-t1'), isFalse);
  });
  test('sessions match the home schedule and allow Zoom links only', () async {
    final opened = <Uri>[];
    final repo = MockLiveRepository(
      seed['sessions'],
      catalog,
      launch: (uri) async {
        opened.add(uri);
        return true;
      },
    );
    expect(repo.sessions.first.starts, catalog.starts);
    expect(await repo.join(repo.sessions.first), isTrue);
    expect(opened.single.host, 'zoom.us');
    expect(await repo.join(repo.sessions.last), isFalse);
    final bad = MockLiveRepository(
      [
        {...seed['sessions'][0] as Json, 'url': 'https://zoom.us.invalid/'},
      ],
      catalog,
      launch: (_) async => true,
    );
    expect(await bad.join(bad.sessions.first), isFalse);
    for (final s in repo.sessions.where((s) => s.recording != null)) {
      expect(s.course.lessons.any((l) => l.id == s.recording), isTrue);
    }
  });
  test('teacher selection and session eligibility', () async {
    final people = MockTeacherRepository(seed['teachers'], catalog);
    expect(people.teachers.length, 8);
    expect(
      people.teachers.expand((t) => t.courses).toSet(),
      catalog.courses.toSet(),
    );
    expect(await people.select('missing'), isFalse);
    expect(await people.select('t2'), isTrue);
    expect(people.selected, 't2');
    final sessions = MockLiveRepository(seed['sessions'], catalog).sessions;
    const rating = FeedbackScore(4, 5, 3, 'Good');
    expect(await people.rate(sessions.first, rating), isFalse);
    expect(
      await people.rate(
        sessions.firstWhere((s) => s.recording != null && !s.attended),
        rating,
      ),
      isFalse,
    );
    final past = sessions.firstWhere((s) => s.attended);
    expect(await people.rate(past, const FeedbackScore(0, 4, 5, '')), isFalse);
    expect(await people.rate(past, rating), isTrue);
    expect(await people.rate(past, rating), isFalse);
    expect(people.ratingFor(past.id)?.interaction, 3);
  });
  test(
    'messages are live, scoped to the room and cannot forge announcements',
    () async {
      final chat = MockChatRepository(seed['messages']);
      addTearDown(chat.dispose);
      final listener = chat
          .watch('direct-t2')
          .firstWhere((items) => items.length == 3);
      expect(
        await chat.send(
          'direct-t2',
          Message(Kind.text, ['test', 'test'], DateTime.now(), mine: true),
        ),
        isTrue,
      );
      expect((await listener).last.mine, isFalse);
      expect(
        (await chat.watch('group-js').first).single.kind,
        Kind.announcement,
      );
      expect(
        await chat.send(
          'group-js',
          Message(
            Kind.announcement,
            ['bad', 'bad'],
            DateTime.now(),
            mine: true,
          ),
        ),
        isFalse,
      );
    },
  );
  test(
    'payment rejects duplicates and maintains last paid plan on failure',
    () async {
      bool reject = false;
      final payment = MockPaymentService(seed['plans'], reject: () => reject);
      expect(payment.plans.map((p) => p.price), [99, 199, 299]);
      final charge = payment.pay('basic', PaymentMethod.paymob);
      expect(await payment.pay('premium', PaymentMethod.wallet), isNull);
      expect((await charge)?.plan.id, 'basic');
      reject = true;
      expect(await payment.pay('premium', PaymentMethod.fawry), isNull);
      expect(payment.current?.plan.id, 'basic');
      reject = false;
      expect(
        (await payment.pay('premium', PaymentMethod.fawry))?.reference,
        contains('FAWRY'),
      );
      expect(
        (await payment.pay('career', PaymentMethod.wallet))?.plan.price,
        299,
      );
    },
  );
  for (final width in [360.0, 1150.0]) {
    testWidgets('student sessions, teachers, chat and checkout $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final name in ['users', 'learning', 'campus', 'community']) {
        rootBundle.evict('assets/data/$name.json');
      }
      SharedPreferences.setMockInitialValues({'seen': true});
      await tester.pumpWidget(const ProviderScope(child: Academy()));
      await tester.pumpAndSettle();
      Future<void> press(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      Future<void> tap(String label) => press(find.text(label).first);
      await tap('طالب');
      await tap('الجامعة');
      await tap('البرمجة');
      await tap('الجلسات');
      expect(find.text('انضم الآن'), findsNWidgets(3));
      await tap('التسجيلات');
      await tap('تقييم المعلّم');
      for (final label in ['جودة الشرح', 'الالتزام بالموعد', 'التفاعل']) {
        await press(find.byTooltip('$label 5'));
      }
      await tap('إرسال التقييم');
      expect(find.text('تم تسجيل تقييمك'), findsOneWidget);
      await tap('الرئيسية');
      await tap('المعلّمون');
      await tap('ملف المعلّم');
      await tap('اختيار المعلّم');
      expect(find.text('المعلّم المختار'), findsOneWidget);
      await tap('خاص');
      await tester.enterText(find.byType(TextField), 'سؤال تجريبي');
      await press(find.byTooltip('إرسال رسالة'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('سؤال تجريبي'), findsOneWidget);
      await tap('الشات');
      await tap('مجموعات الكورسات');
      await tap('أساسيات Flutter');
      expect(find.text('إعلان'), findsOneWidget);
      expect(find.text('سؤال تجريبي'), findsNothing);
      await tap('حسابي');
      await tap('الاشتراكات');
      await tap('اشترك الآن');
      await tap('كود فوري');
      await tap('محاكاة رفض الدفع');
      await tap('تأكيد الدفع التجريبي');
      expect(find.text('رُفض الدفع. لم تتغير باقتك.'), findsOneWidget);
      await tap('إعادة المحاولة');
      expect(find.text('تم تفعيل الاشتراك التجريبي'), findsOneWidget);
      await tap('عرض الباقات');
      expect(find.text('باقتك الحالية'), findsOneWidget);
    });
  }
}
