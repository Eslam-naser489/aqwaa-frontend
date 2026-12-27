import 'package:aqwaa/main.dart';
import 'package:aqwaa/features/auth/domain/auth.dart';
import 'package:aqwaa/features/auth/data/mock_auth.dart';
import 'package:aqwaa/features/auth/presentation/session.dart';
import 'package:aqwaa/core/config.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    rootBundle.evict('assets/data/users.json');
    rootBundle.evict('assets/data/learning.json');
    rootBundle.evict('assets/data/campus.json');
    rootBundle.evict('assets/data/community.json');
  });
  testWidgets('register, recover and sign in', (tester) async {
    SharedPreferences.setMockInitialValues({'seen': true});
    await tester.pumpWidget(const ProviderScope(child: Academy()));
    await tester.pumpAndSettle();
    Future<void> tap(String text) async {
      final item = find.text(text).last;
      await tester.ensureVisible(item);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    Future<void> fill(int i, String text) =>
        tester.enterText(find.byType(TextFormField).at(i), text);
    const email = 'test@aqwaa.test';
    await tap('إنشاء حساب');
    await tap('حساب طالب');
    await fill(0, 'سلمى');
    await fill(1, '01012345678');
    await fill(2, email);
    await fill(3, 'password');
    await tap('إنشاء حساب');
    await tap('تسجيل الخروج');
    await tap('نسيت كلمة المرور؟');
    await fill(0, email);
    await tap('طلب رمز التحقق');
    await fill(0, '123456');
    await fill(1, 'new-pass');
    await tap('حفظ كلمة المرور الجديدة');
    await fill(0, email);
    await fill(1, 'new-pass');
    await tap('تسجيل الدخول');
    expect(find.text('اختر مرحلتك التعليمية'), findsOneWidget);
  });
  test('reset codes are scoped and single use', () async {
    const u = Account('Test', 'a@test.io', '01012345678', Role.student);
    final repo = MockAuthRepository([u]);
    expect((await repo.register(u, 'password')).error, Failure.duplicate);
    await repo.requestCode(u.email);
    expect(
      (await repo.reset(u.email, '000000', 'new-pass')).error,
      Failure.invalidCode,
    );
    expect((await repo.reset(u.email, '123456', 'new-pass')).value, true);
    expect(
      (await repo.reset(u.email, '123456', 'another')).error,
      Failure.invalidCode,
    );
    expect((await repo.login(u.email, 'new-pass')).value, u);
  });
  test('role guards protect all dashboards', () {
    final session = Session()..ready = true;
    expect(guard(session, '/admin'), '/login');
    for (final role in Role.values) {
      session.user = Account(
        'n',
        'e',
        'p',
        role,
        stage: Stage.primary,
        track: Track.school,
      );
      for (final other in Role.values) {
        expect(
          guard(session, '/${other.name}'),
          role == other ? null : '/${role.name}',
        );
      }
    }
  });
  for (final width in [360.0, 1150.0]) {
    testWidgets('onboarding and role switching $width', (tester) async {
      tester.view.physicalSize = Size(width, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const ProviderScope(child: Academy()));
      await tester.pumpAndSettle();
      Future<void> tap(String text) async {
        final item = find.text(text).last;
        await tester.ensureVisible(item);
        await tester.pumpAndSettle();
        await tester.tap(item);
        await tester.pumpAndSettle();
      }

      await tap('التالي');
      await tap('التالي');
      await tap('ابدأ الآن');
      await tap('تسجيل الدخول');
      expect(find.text('أكمل هذا الحقل'), findsNWidgets(2));
      await tap('طالب');
      await tap('الجامعة');
      await tap('البرمجة');
      expect(find.text('أهلًا بك، أحمد محمود'), findsOneWidget);
      await tap('الكورسات');
      await tester.enterText(find.byType(TextField), 'flutter');
      await tester.pumpAndSettle();
      await tap('أساسيات Flutter');
      expect(find.text('محتوى الكورس'), findsOneWidget);
      await tester.tap(find.byTooltip('تقدّمي'));
      await tester.pumpAndSettle();
      expect(find.text('تقرير التقدّم'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      await tap('حسابي');
      await tap('تسجيل الخروج');
      for (final item in [
        ('ولي أمر', 'متابعة الأبناء'),
        ('معلّم', 'لوحة المعلّم'),
        ('الإدارة', 'لوحة الإدارة'),
      ]) {
        await tap(item.$1);
        expect(find.text(item.$2), findsOneWidget);
        if (width < 800) {
          await tester.tap(find.byTooltip('تسجيل الخروج'));
          await tester.pumpAndSettle();
        } else {
          await tap('تسجيل الخروج');
        }
      }
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tap('English');
      expect(find.text('Sign in'), findsOneWidget);
    });
  }
}
