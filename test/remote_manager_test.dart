import 'package:aqwaa/core/theme.dart';
import 'package:aqwaa/features/content/presentation/remote_manager.dart';
import 'package:aqwaa/l10n/strings.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final admin in [false, true]) {
    testWidgets(
      'online authoring and publication as ${admin ? 'admin' : 'teacher'}',
      (tester) async {
        tester.view.physicalSize = Size(admin ? 1120 : 360, 810);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final api = Dio(BaseOptions(baseUrl: 'https://fixture.invalid/'));
        final courses = <Map<String, dynamic>>[];
        final lessons = <Map<String, dynamic>>[];
        api.interceptors.add(
          InterceptorsWrapper(
            onRequest: (request, handler) {
              final data = (request.data as Map?)?.cast<String, dynamic>();
              Object response;
              switch ((request.method, request.uri.path)) {
                case ('GET', '/sample-library'):
                  response = courses;
                case ('POST', '/sample-library'):
                  courses.add({
                    ...data!,
                    'id': 'c1',
                    'lessons': lessons,
                    'students': <String>[],
                  });
                  response = {'id': 'c1'};
                case ('POST', '/sample-library/c1/units'):
                  lessons.add({...data!, 'id': 'l1', 'media': []});
                  response = {'id': 'l1'};
                case ('PUT', '/sample-library/c1/units/l1'):
                  lessons.first.addAll(data!);
                  response = {'id': 'l1'};
                case ('PUT', '/sample-library/c1'):
                  courses.first.addAll(data!);
                  response = {'id': 'c1'};
                default:
                  handler.reject(DioException(requestOptions: request));
                  return;
              }
              handler.resolve(
                Response(
                  requestOptions: request,
                  data: response,
                  statusCode: 200,
                ),
              );
            },
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: academyTheme(false),
            locale: const Locale('en'),
            localizationsDelegates: Strings.localizationsDelegates,
            supportedLocales: Strings.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: RemoteManager(api, 'studio', admin: admin),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        Future<void> press(String text) async {
          final target = find.text(text).last;
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        final fields = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        );
        await press('Create course');
        await tester.enterText(fields.first, 'Algebra');
        if (admin) {
          await tester.enterText(fields.at(1), 'teacher@example.invalid');
        }
        await press('Save');
        expect(courses.single['published'], false);
        expect(
          courses.single['ownerEmail'],
          admin ? 'teacher@example.invalid' : null,
        );
        await press('Add lesson');
        await tester.enterText(fields.first, 'Lesson one');
        await tester.enterText(fields.at(1), 'Learning objectives');
        await press('Save');
        expect(lessons.single['body'], 'Learning objectives');
        expect(lessons.single['published'], false);
        await press('Publish');
        await press('Publish');
        expect(lessons.single['published'], true);
        await press('Publish course');
        await press('Publish');
        expect(courses.single['published'], true);
        expect(
          find.text('Keep one published lesson in an active course.'),
          findsOneWidget,
        );
      },
    );
  }
}
