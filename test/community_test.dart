import 'dart:convert';
import 'dart:io';

import 'package:aqwaa/features/auth/domain/auth.dart';
import 'package:aqwaa/features/community/domain/models.dart';
import 'package:aqwaa/features/community/domain/rules.dart';
import 'package:aqwaa/features/community/data/mock_community.dart';
import 'package:aqwaa/features/community/presentation/graduation.dart';
import 'package:aqwaa/features/community/presentation/opportunities.dart';
import 'package:aqwaa/features/learning/domain/catalog.dart';
import 'package:aqwaa/features/learning/domain/progress.dart';
import 'package:aqwaa/features/live/data/mock_live.dart';
import 'package:aqwaa/l10n/strings.dart';
import 'package:aqwaa/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Json read(String name) =>
      jsonDecode(File('assets/data/$name.json').readAsStringSync());
  final now = DateTime(2026, 1, 1, 12);
  final catalog = Catalog.fromJson(read('learning'), now);
  final data = CommunityCatalog.fromJson(read('community'));
  test('catalog identifiers and preview samples are stable', () {
    expect(data.students.map((s) => s.code).toSet(), hasLength(30));
    expect(
      data.gallery.map((p) => p.id).toSet(),
      hasLength(data.gallery.length),
    );
    for (final project in data.gallery) {
      expect(Project.fromJson(project.toJson()).toJson(), project.toJson());
      expect(project.samples.every((pair) => pair.length == 2), isTrue);
    }
  });
  final sessions = MockLiveRepository(
    read('campus')['sessions'],
    catalog,
  ).sessions;
  final course = catalog.courses.first;
  final lesson = course.lessons.first;
  const student = Account(
    'Omar',
    'student@aqwaa.test',
    '01012345678',
    Role.student,
    stage: Stage.primary,
    track: Track.school,
  );
  const other = Account(
    'Sara',
    'other@example.test',
    '01012345679',
    Role.student,
    stage: Stage.primary,
    track: Track.school,
  );
  Eligibility contextFor(Progress p, [Account account = student]) =>
      Eligibility(
        account,
        Dashboard(catalog, p, []),
        account == student ? sessions : [],
      );
  final basic = contextFor(const Progress());
  final second = contextFor(const Progress(), other);
  var all = const Progress();
  for (final c in basic.path) {
    for (final l in c.lessons) {
      all = all.record(Complete(c, l), now);
    }
  }
  final qualified = contextFor(all.record(Grade(course, lesson, 100), now));
  late MockCommunityRepository repo;
  setUp(() {
    repo = MockCommunityRepository(data, clock: () => now);
  });
  test(
    'pass is credited once even after a lower score; windows use local days',
    () {
      final progress = const Progress()
          .record(Complete(course, lesson), day(now, -7))
          .record(Grade(course, lesson, 100), now)
          .record(Grade(course, lesson, 0), now);
      final view = repo.view(contextFor(progress, other));
      expect(progress.average, 0);
      expect(view.ledger.balance, 30);
      expect(view.ledger.earned(now, 7), 20);
      expect(view.ledger.earned(now, 30), 30);
      expect(view.ranks(Board.weekly).length, 31);
    },
  );
  test(
    'verified attendance, redemptions, no overdraft or duplicate debit',
    () async {
      expect(repo.view(basic).ledger.balance, 150);
      expect(await repo.submit(basic, const Redeem('gift')), isFalse);
      expect(await repo.submit(basic, const Redeem('book')), isTrue);
      expect(await repo.submit(basic, const Redeem('book')), isFalse);
      expect(await repo.submit(basic, const Redeem('discount')), isTrue);
      expect(repo.view(basic).ledger.balance, 0);
      expect(repo.view(basic).ledger.earned(now, 30), 150);
      expect(repo.view(second).ledger.balance, 0);
    },
  );
  test(
    'referrals belong to another ambassador and can only be used once',
    () async {
      final code = repo.view(basic).member.code;
      expect(await repo.submit(second, AcceptInvite(code)), isFalse);
      await repo.submit(basic, const BecomeAmbassador());
      expect(await repo.submit(basic, AcceptInvite(code)), isFalse);
      expect(await repo.submit(second, AcceptInvite(code)), isTrue);
      expect(await repo.submit(second, AcceptInvite(code)), isFalse);
      expect(repo.view(basic).referrals, 1);
    },
  );
  test(
    'tournament only advances on a correct answer in the current round',
    () async {
      for (final cup in data.cups) {
        expect(await repo.submit(basic, JoinCup(cup.id)), isTrue);
        expect(await repo.submit(basic, JoinCup(cup.id)), isFalse);
        for (var i = 0; i < cup.courses.length; i++) {
          final option = cup.challenge(catalog, i).correct;
          expect(await repo.submit(basic, Answer(cup.id, i, -1)), isFalse);
          expect(await repo.submit(basic, Answer(cup.id, i, option)), isTrue);
          expect(await repo.submit(basic, Answer(cup.id, i, option)), isFalse);
        }
        expect(repo.view(basic).member.rounds[cup.id], cup.courses.length);
      }
    },
  );
  test(
    'graduation requires the whole path, valid contact data and unique booking',
    () async {
      const booking = Book(
        Party.inPerson,
        'Omar',
        '01012345678',
        'a@example.test',
      );
      expect(await repo.submit(basic, booking), isFalse);
      expect(
        await repo.submit(
          qualified,
          const Book(Party.online, 'Omar', '123', 'wrong'),
        ),
        isFalse,
      );
      expect(await repo.submit(qualified, booking), isTrue);
      expect(await repo.submit(qualified, booking), isFalse);
      expect(
        repo.view(qualified).member.bookings[Track.school]?.party.price,
        499,
      );
    },
  );
  test(
    'volunteer credits are unique; training cannot skip a stage or pay twice',
    () async {
      for (final item in data.volunteer) {
        expect(await repo.submit(basic, LogTeaching(item.id)), isTrue);
        expect(await repo.submit(basic, LogTeaching(item.id)), isFalse);
      }
      expect(repo.view(basic).member.volunteerHours(data), 5);
      final id = data.jobs.first.id;
      expect(await repo.submit(basic, AdvanceJob(id, null)), isFalse);
      expect(
        await repo.submit(qualified, AdvanceJob(id, JobStage.accepted)),
        isFalse,
      );
      for (final stage in [null, JobStage.review, JobStage.accepted]) {
        expect(await repo.submit(qualified, AdvanceJob(id, stage)), isTrue);
        expect(await repo.submit(qualified, AdvanceJob(id, stage)), isFalse);
      }
      expect(repo.view(qualified).member.earnings(data), 1200);
    },
  );
  Future<void> press(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  testWidgets('eligible student can book and complete a demo job', (
    tester,
  ) async {
    bool training = false;
    Future<void> render() async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: Strings.localizationsDelegates,
          supportedLocales: Strings.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (ctx, refresh) {
                  Future<bool> send(ActionRequest action) async {
                    final ok = await repo.submit(qualified, action);
                    refresh(() {});
                    return ok;
                  }

                  return training
                      ? TrainingPage(repo.view(qualified), send)
                      : GraduationPage(repo.view(qualified), send);
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await render();
    await press(tester, find.text('Confirm demo booking'));
    expect(find.text('Booking confirmed'), findsOneWidget);
    training = true;
    await render();
    for (final label in [
      'Apply for project',
      'Simulate acceptance',
      'Simulate delivery and approval',
    ]) {
      await press(tester, find.text(label).first);
    }
    expect(find.text('Completed and credited'), findsOneWidget);
  });
  for (final width in [360.0, 1150.0]) {
    testWidgets('public gallery and student activities $width', (tester) async {
      tester.view.physicalSize = Size(width, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final name in ['users', 'learning', 'campus', 'community']) {
        rootBundle.evict('assets/data/$name.json');
      }
      SharedPreferences.setMockInitialValues({'seen': true});
      await tester.pumpWidget(const ProviderScope(child: Academy()));
      await tester.pumpAndSettle();
      Future<void> tap(String text) => press(tester, find.text(text).first);
      Future<void> back() async {
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }

      await tap('معرض مشاريع التخرّج');
      expect(find.text('عرض المشروع'), findsNWidgets(6));
      await tap('عرض المشروع');
      await press(tester, find.byTooltip('التالي'));
      expect(find.text('2 / 3'), findsOneWidget);
      await tap('رجوع');
      await back();
      await tap('طالب');
      await tap('الجامعة');
      await tap('البرمجة');
      await tap('أنشطة الطالب');
      expect(find.text('160'), findsOneWidget);
      await tap('متجر المكافآت');
      await tap('استبدال');
      await press(tester, find.widgetWithText(TextButton, 'استبدال'));
      expect(find.text('110'), findsOneWidget);
      await back();
      expect(find.text('110'), findsOneWidget);
      await tap('لوحة الترتيب');
      await tap('آخر ٣٠ يومًا');
      await tap('الإحالات');
      await back();
      await tap('سفراء الأكاديمية');
      await tap('انضم للسفراء');
      expect(find.text('نسخ الكود'), findsOneWidget);
      await back();
      await tap('البطولات');
      await tap('انضم للبطولة');
      expect(find.text('3 + 5'), findsOneWidget);
      await back();
      await tap('حفل التخرّج');
      expect(find.text('تأكيد الحجز التجريبي'), findsNothing);
      await back();
      await tap('بنك الوقت');
      for (int i = 0; i < 3; i++) {
        await tap('تسجيل جلسة تطوع');
      }
      expect(find.text('شهادة التطوع'), findsOneWidget);
    });
  }
}
