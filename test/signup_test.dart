import 'package:aqwaa/main.dart';
import 'package:aqwaa/features/auth/domain/auth.dart';
import 'package:aqwaa/features/auth/data/mock_auth.dart';
import 'package:aqwaa/features/auth/presentation/session.dart';
import 'package:aqwaa/features/school/providers.dart';
import 'package:aqwaa/features/school/domain/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'public registration rejects administrators and invalid routes',
    () async {
      final session = Session()..ready = true;
      for (final signup in Signup.values) {
        expect(guard(session, signup.path), isNull);
      }
      expect(guard(session, '/register/admin'), '/login');
      expect(Signup.fromPath('/register/admin'), isNull);
      const admin = Account(
        'Admin',
        'other@example.test',
        '01012345678',
        Role.admin,
      );
      expect(
        (await MockAuthRepository([]).register(admin, 'password')).error,
        isNotNull,
      );
    },
  );
  for (final type in [Signup.teacher, Signup.parent]) {
    testWidgets('registration restrictions and unlock for ${type.name}', (
      tester,
    ) async {
      for (final file in [
        'users',
        'campus',
        'community',
        'learning',
        'school',
      ]) {
        rootBundle.evict('assets/data/$file.json');
      }
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 780);
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'seen': true});
      final scope = ProviderContainer();
      addTearDown(scope.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: scope, child: const Academy()),
      );
      await tester.pumpAndSettle();
      final session = scope.read(sessionProvider);
      final router = scope.read(routerProvider);
      Future<void> tap(String title) async {
        final f = find.text(title).last;
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap('إنشاء حساب');
      expect(find.text('الإدارة'), findsNothing);
      await tap('حساب طالب');
      await tap('تغيير نوع الحساب');
      final teacher = type == Signup.teacher;
      await tap(teacher ? 'حساب معلّم' : 'حساب ولي أمر');
      expect(router.state.uri.path, type.path);
      final values = [
        'مريم خالد',
        '01012345678',
        'new@example.test',
        'password',
      ];
      for (final (i, text) in values.indexed) {
        await tester.enterText(find.byType(TextFormField).at(i), text);
      }
      await tap('إنشاء حساب');
      expect(session.user?.role, type.role);
      expect(find.byType(NavigationBar), findsNothing);
      final target = teacher ? '/teacher/studio' : '/parent/weekly';
      for (final page in [
        target,
        '/admin/teachers',
        '/student/chat',
        '/register/student',
      ]) {
        router.go(page);
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/${type.name}');
      }
      if (teacher) {
        expect(find.text('بانتظار اعتماد الإدارة'), findsOneWidget);
        final db = scope.read(schoolProvider).requireValue;
        final id = db.person(values[2])!.id;
        session.logout();
        await tester.pumpAndSettle();
        await tap('الإدارة');
        expect(
          db.workspace(session.user!).setAccess(id, Access.active),
          isTrue,
        );
        session.logout();
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).first, values[2]);
        await tester.enterText(find.byType(TextFormField).last, values[3]);
        await tap('تسجيل الدخول');
      } else {
        await tester.enterText(find.byType(TextFormField), 'S1001');
        await tap('ربط طالب');
        expect(find.text('أحمد محمود'), findsOneWidget);
      }
      expect(find.byType(NavigationBar), findsOneWidget);
      router.go(target);
      await tester.pumpAndSettle();
      expect(router.state.uri.path, target);
      expect(guard(session, '/admin/reports'), '/${type.name}');
    });
  }
}
