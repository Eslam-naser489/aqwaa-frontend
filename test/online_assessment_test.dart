import 'package:aqwaa/features/assessment/presentation/online_hub.dart';
import 'package:aqwaa/features/auth/domain/auth.dart';
import 'package:aqwaa/l10n/strings.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final role in Role.values) {
    testWidgets('remote assessment access and actions for ${role.name}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 850);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = Dio();
      final task = {
        'id': 'a',
        'courseId': 'c',
        'course': 'الجبر',
        'title': 'تدريب',
        'kind': 'quiz',
        'state': 'open',
        'pass': 60,
        'minutes': 10,
        'maxAttempts': 1,
      };
      final result = {
        ...task,
        'id': 'r',
        'assessmentId': 'a',
        'student': 'طالب',
        'number': 1,
        'deadline': DateTime.now()
            .toUtc()
            .add(const Duration(minutes: 10))
            .toIso8601String(),
        'finished': true,
        'feedback': 'ممتاز',
        'grade': 100,
        'version': 'AQ==',
      };
      var submitted = role != Role.student;
      api.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            dynamic data;
            switch (o.path) {
              case 'sample-tasks':
                expect(role, isNot(Role.parent));
                data = [task];
              case 'sample-results':
                data = submitted ? [result] : [];
              case 'sample-tasks/a/enter':
                data = {
                  ...result,
                  'finished': false,
                  'grade': null,
                  'answers': [''],
                  'questions': [
                    {
                      'text': 'ناتج ١ + ١',
                      'choices': ['٢', '٣'],
                    },
                  ],
                };
              case 'sample-results/r':
                expect(o.data['answers'], ['0']);
                expect(o.data.containsKey('grade'), false);
                submitted = o.data['submit'];
                data = result;
              case 'sample-library':
                data = [
                  {'id': 'c', 'title': 'الجبر', 'lessons': []},
                ];
              default:
                fail(o.path);
            }
            h.resolve(Response(requestOptions: o, data: data, statusCode: 200));
          },
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar', 'EG'),
          localizationsDelegates: Strings.localizationsDelegates,
          supportedLocales: Strings.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(child: OnlineHub(api, role)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final create = find.text('إنشاء امتحان أو اختبار أو واجب');
      if (role == Role.student) {
        expect(create, findsNothing);
        await tester.tap(find.text('بدء المحاولة'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('٢'));
        await tester.pump();
        await tester.tap(find.text('تسليم نهائي'));
        await tester.pumpAndSettle();
        expect(submitted, isTrue);
        expect(find.textContaining('100/100'), findsOneWidget);
      } else if (role == Role.parent) {
        expect(create, findsNothing);
        expect(find.textContaining('ممتاز'), findsOneWidget);
        expect(find.byIcon(Icons.rate_review_outlined), findsNothing);
      } else {
        await tester.tap(create);
        await tester.pumpAndSettle();
        expect(find.text('تقييم جديد'), findsOneWidget);
        await tester.tap(find.text('واجب'));
        await tester.pumpAndSettle();
        expect(find.textContaining('إجابة مكتوبة'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
