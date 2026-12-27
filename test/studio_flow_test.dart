import 'package:aqwaa/main.dart';
import 'package:aqwaa/features/school/providers.dart';
import 'package:aqwaa/features/auth/presentation/session.dart';
import 'package:aqwaa/features/auth/domain/auth.dart';
import 'package:aqwaa/features/assessment/presentation/questions.dart';
import 'package:aqwaa/features/learning/domain/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final width in [360.0, 1150.0]) {
    testWidgets('teacher authors, admin previews, student sits exam $width', (
      tester,
    ) async {
      for (final name in [
        'users',
        'learning',
        'school',
        'campus',
        'community',
      ]) {
        rootBundle.evict('assets/data/$name.json');
      }
      SharedPreferences.setMockInitialValues({'seen': true});
      tester.view.physicalSize = Size(width, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final scope = ProviderContainer();
      addTearDown(scope.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: scope, child: const Academy()),
      );
      await tester.pumpAndSettle();
      final router = scope.read(routerProvider);
      final session = scope.read(sessionProvider);
      Future<void> go(String path) async {
        router.go(path);
        await tester.pumpAndSettle();
      }

      Future<void> press(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      Future<void> tap(String title) => press(find.text(title).first);
      Future<void> role(Role r) async {
        session.logout();
        await tester.pumpAndSettle();
        session.authenticate(() => session.repo.demo(r));
        await tester.pumpAndSettle();
      }

      await role(Role.teacher);
      await go('/teacher/studio');
      await tap('إضافة درس');
      await tester.enterText(find.byType(TextField).first, 'Decimals');
      await tester.enterText(
        find.byType(TextField).last,
        'Working with decimal places',
      );
      await tap('حفظ');
      expect(find.text('Decimals'), findsOneWidget);
      await press(find.text('معاينة').last);
      expect(find.textContaining('Working with'), findsOneWidget);
      await press(find.byType(CloseButton));
      await press(find.text('نشر').last);
      final db = scope.read(schoolProvider).requireValue;
      final repo = db.workspace(session.user!);
      final c = repo.courses.first.course;
      expect(db.catalog.find(c.id)!.lessons.last.title.first, 'Decimals');
      await go('/teacher/exams');
      await press(find.text('بنك الأسئلة').last);
      await tap('إضافة سؤال');
      for (final (i, v) in ['2 + 2', '4', '5', '6', '7'].indexed) {
        await tester.enterText(find.byType(TextFormField).at(i), v);
      }
      await tap('حفظ');
      expect(repo.bank.single.question.kind, QuestionKind.choice);
      await press(find.widgetWithText(ChoiceChip, 'الامتحانات'));
      await tap('إنشاء امتحان');
      await tester.enterText(find.byType(TextFormField).first, 'First test');
      await tap('2 + 2');
      await tap('حفظ');
      expect(repo.exams.single.title, 'First test');
      await role(Role.admin);
      await go('/admin/exams?course=${c.id}');
      await tap('معاينة');
      expect(find.text('2 + 2'), findsOneWidget);
      await press(find.byType(CloseButton));
      await tap('نشر');
      await role(Role.student);
      await tap('الجامعة');
      await tap('البرمجة');
      await go('/student/exams');
      await tap('ابدأ الامتحان');
      expect(find.byType(AnswerField), findsOneWidget);
      await tap('4');
      await tap('تسليم الامتحان');
      expect(find.textContaining('100%'), findsOneWidget);
      expect(find.text('انتهت المحاولات'), findsOneWidget);
    });
  }
}
