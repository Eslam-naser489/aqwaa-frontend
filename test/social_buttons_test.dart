import 'package:aqwaa/core/config.dart';
import 'package:aqwaa/core/theme.dart';
import 'package:aqwaa/features/auth/data/remote_auth.dart';
import 'package:aqwaa/features/auth/domain/auth.dart';
import 'package:aqwaa/features/auth/presentation/forms.dart';
import 'package:aqwaa/features/auth/presentation/session.dart';
import 'package:aqwaa/l10n/strings.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final signup in <Signup?>[null, ...Signup.values]) {
    testWidgets(
      'provider UI validates code for ${signup?.name ?? 'login'} without requiring password',
      (tester) async {
        tester.view.physicalSize = const Size(360, 790);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final auth = RemoteAuth(
          ApiClient(baseUrl: 'https://fixture.invalid/'),
        );
        final session = Session()
          ..remote = auth
          ..repo = auth;
        final submitted = <Map>[];
        auth.api.interceptors.add(
          InterceptorsWrapper(
            onRequest: (o, h) {
              if (o.path == 'fixture/apple/open') {
                h.reject(
                  DioException(
                    requestOptions: o,
                    response: Response(requestOptions: o, statusCode: 503),
                  ),
                );
                return;
              }
              final finish = o.path == 'fixture/exchange';
              if (finish) submitted.add(o.data);
              final data = finish
                  ? <String, dynamic>{
                      'id': 's1',
                      'name': 'Social user',
                      'phone': '01000000000',
                      'email': 'learner@example.invalid',
                      'token': 'mock',
                      'role': signup?.name ?? 'student',
                    }
                  : <String, dynamic>{
                      'url': 'https://fixture.invalid/fixture/return/xyz',
                      'secret': 'example',
                    };
              h.resolve(
                Response(requestOptions: o, statusCode: 200, data: data),
              );
            },
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            theme: academyTheme(signup != null),
            localizationsDelegates: Strings.localizationsDelegates,
            supportedLocales: Strings.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: AuthForm(
                  signup?.path ?? '/login',
                  session,
                  signup: signup,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        Future<void> tap(Finder target) async {
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        await tap(find.byKey(const ValueKey('social-apple')));
        expect(find.textContaining('not configured yet'), findsOneWidget);
        expect(session.user, isNull);
        await tap(find.byKey(const ValueKey('social-google')));
        final fields = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        );
        final submit = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(FilledButton),
        );
        expect(fields, findsNWidgets(signup == null ? 1 : 3));
        if (signup != null) {
          await tester.enterText(fields.first, 'Social user');
          await tester.enterText(fields.at(1), '01000000000');
        }
        await tester.enterText(fields.last, '123');
        await tap(submit);
        expect(submitted, isEmpty);
        await tester.enterText(fields.last, '12345678');
        await tap(submit);
        expect(submitted.single['role'], signup?.name);
        expect(submitted.single['name'], signup == null ? '' : 'Social user');
        expect(submitted.single.containsKey('password'), false);
        expect(session.user?.role, signup?.role ?? Role.student);
        session.dispose();
      },
    );
  }
}
