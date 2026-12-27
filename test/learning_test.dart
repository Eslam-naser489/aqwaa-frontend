import 'dart:convert';
import 'dart:io';

import 'package:aqwaa/features/auth/domain/auth.dart';
import 'package:aqwaa/features/learning/data/mock_learning.dart';
import 'package:aqwaa/features/learning/domain/catalog.dart';
import 'package:aqwaa/features/learning/domain/progress.dart';
import 'package:aqwaa/features/learning/presentation/common.dart';
import 'package:aqwaa/features/learning/presentation/controller.dart';
import 'package:aqwaa/features/learning/presentation/quiz.dart';
import 'package:aqwaa/l10n/strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final text = File('assets/data/learning.json').readAsStringSync();
  final now = DateTime(2026, 12, 31, 19);
  final catalog = Catalog.fromJson(jsonDecode(text), now);
  final course = catalog.find('math')!;
  final lesson = course.lessons.first;
  const student = Account(
    'A',
    'a@example.test',
    '0',
    Role.student,
    stage: Stage.primary,
    track: Track.school,
  );
  MockLearningRepository repository() =>
      MockLearningRepository(clock: () => now, source: () async => text);
  test('catalog roundtrip, media, schedule and combined filters', () {
    expect(catalog.courses.length, 12);
    expect(catalog.courses.map((c) => c.track).toSet(), Track.values.toSet());
    expect(catalog.starts, DateTime(2027, 1, 1, 18));
    final ids = <String>{};
    for (final c in catalog.courses) {
      expect(Course.fromJson(c.toJson()).toJson(), c.toJson());
      for (final l in c.lessons) {
        expect(ids.add(l.id), isTrue);
        expect(l.questions.length, greaterThanOrEqualTo(2));
        for (final q in l.questions) {
          expect(q.correct, inInclusiveRange(0, q.options.length - 1));
        }
        for (final extension in ['mp4', 'txt']) {
          expect(
            File('assets/lessons/${l.id}.$extension').lengthSync(),
            greaterThan(0),
          );
        }
      }
    }
    expect(course.matches('الحساب', Stage.primary, Track.school), isTrue);
    expect(course.matches('MATHS', Stage.primary, Track.school), isTrue);
    expect(course.matches('', Stage.middle, null), isFalse);
    expect(course.matches('', null, Track.languages), isFalse);
  });
  test('completion and points are idempotent, dates cross months', () {
    final p = const Progress()
        .record(Complete(course, lesson), now)
        .record(Complete(course, lesson), now)
        .record(Complete(course, course.lessons.last), day(now, 1));
    expect(p.streak(day(now, 1)), 2);
    expect(p.week(day(now, 1)), [0, 0, 0, 0, 0, 1, 1]);
    expect(p.points, 20);
    expect(p.fraction(course), 1);
  });
  test('grades replace earlier attempts and accounts are isolated', () async {
    final repo = repository();
    final first = (await repo.record(
      student,
      Grade(course, lesson, 50),
    )).value!;
    expect(first.review.single.lesson.id, lesson.id);
    final second = (await repo.record(
      student,
      Grade(course, lesson, 100),
    )).value!;
    expect(second.review, isEmpty);
    expect(second.progress.average, 100);
    expect(second.progress.points, 20);
    await repo.record(student, Submit(course, lesson, 'notes.txt'));
    expect(
      (await repo.load(student)).value!.progress.submissions[lesson.id],
      'notes.txt',
    );
    const other = Account('B', 'b@example.test', '1', Role.student);
    expect((await repo.load(other)).value!.enrolled, isEmpty);
  });
  test('invalid data returns a recoverable failure', () async {
    final repo = MockLearningRepository(source: () async => 'bad');
    expect((await repo.load(student)).error, isNotNull);
  });
  test('provider publishes course enrollment and releases listeners', () async {
    final scope = ProviderContainer(
      overrides: [repositoryProvider.overrideWithValue(repository())],
    );
    addTearDown(scope.dispose);
    final sub = scope.listen(learningProvider(student), (_, _) {});
    final controller = sub.read();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    expect(controller.data!.enrolled, isEmpty);
    expect(await controller.apply(Enroll(course)), isTrue);
    expect(sub.read().data!.enrolled.single.id, course.id);
  });
  Widget wrap(Widget child) => MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: Strings.localizationsDelegates,
    supportedLocales: Strings.supportedLocales,
    home: Scaffold(body: child),
  );
  testWidgets('course card displays localized content and progress', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        CourseCard(
          course,
          const Progress().record(Complete(course, lesson), now),
        ),
      ),
    );
    expect(find.text('Everyday maths'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
  });
  testWidgets('quiz locks answers, records score and resets on retry', (
    tester,
  ) async {
    final scores = <int>[];
    await tester.pumpWidget(
      wrap(
        LessonQuiz(lesson, (n) async {
          scores.add(n);
          return true;
        }, () {}),
      ),
    );
    Future<void> tap(String s) async {
      await tester.tap(find.text(s));
      await tester.pumpAndSettle();
    }

    await tap('Start quiz');
    await tap('7');
    expect(find.text('Review the highlighted answer'), findsOneWidget);
    await tap('8');
    await tap('Next');
    await tap('10');
    await tap('Show result');
    expect(scores, [50]);
    expect(find.text('50%'), findsOneWidget);
    await tap('Try again');
    expect(find.text('3 + 5'), findsOneWidget);
  });
}
