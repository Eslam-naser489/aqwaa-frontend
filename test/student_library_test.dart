import 'package:aqwaa/features/content/presentation/student_library.dart';
import 'package:aqwaa/l10n/strings.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  for (final width in [360.0, 1150.0]) {
    testWidgets(
      'enrolled learner opens published text and refreshes after revocation $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final api = Dio(BaseOptions(baseUrl: 'https://example.invalid/'));
        bool revoked = false;
        api.interceptors.add(
          InterceptorsWrapper(
            onRequest: (o, h) {
              h.resolve(
                Response(
                  requestOptions: o,
                  statusCode: 200,
                  data: revoked
                      ? []
                      : [
                          {
                            'id': 'c1',
                            'title': 'الهندسة',
                            'ownerName': 'محمد',
                            'lessons': [
                              {
                                'id': 'l1',
                                'title': 'المثلث',
                                'body': 'مجموع زوايا المثلث',
                                'media': [],
                              },
                            ],
                          },
                        ],
                ),
              );
            },
          ),
        );
        final router = GoRouter(
          routes: [
            for (final path in [
              '/',
              '/student/course/:course',
              '/student/course/:course/:lesson',
            ])
              GoRoute(
                path: path,
                builder: (context, state) => Scaffold(
                  body: SingleChildScrollView(
                    child: StudentLibrary(
                      api,
                      courseId: state.pathParameters['course'],
                      lessonId: state.pathParameters['lesson'],
                    ),
                  ),
                ),
              ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(
            locale: const Locale('ar', 'EG'),
            localizationsDelegates: Strings.localizationsDelegates,
            supportedLocales: Strings.supportedLocales,
            routerConfig: router,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('الهندسة'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('المثلث'));
        await tester.pumpAndSettle();
        expect(find.text('مجموع زوايا المثلث'), findsOneWidget);
        revoked = true;
        await tester.tap(find.byIcon(Icons.refresh));
        await tester.pumpAndSettle();
        expect(find.text('مجموع زوايا المثلث'), findsNothing);
      },
    );
  }
}
