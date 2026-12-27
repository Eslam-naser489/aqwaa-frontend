import 'package:aqwaa/core/config.dart';
import 'package:aqwaa/features/school/presentation/remote_accounts.dart';
import 'package:aqwaa/l10n/strings.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reject non-local plaintext API', () {
    expect(
      () => ApiClient(baseUrl: 'http://outside.invalid/'),
      throwsArgumentError,
    );
  });
  for (final width in [360.0, 1150.0]) {
    testWidgets('admin approves teacher at $width', (tester) async {
      tester.view.physicalSize = Size(width, 790);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = ApiClient().dio;
      final teacher = <String, dynamic>{
        'name': 'Teacher',
        'email': 'teacher@example.invalid',
        'role': 'teacher',
        'active': true,
        'approved': false,
        'id': '42',
      };
      api.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            if (o.method == 'PUT') {
              expect(o.path, 'fixture/people/42/rights');
              teacher.addAll(o.data);
              h.resolve(
                Response(requestOptions: o, statusCode: 200, data: teacher),
              );
            } else {
              h.resolve(
                Response(requestOptions: o, statusCode: 200, data: [teacher]),
              );
            }
          },
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: Strings.localizationsDelegates,
          supportedLocales: Strings.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(child: RemoteAccounts(api)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Approve teacher'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(teacher['approved'], true);
      expect(find.text('Withdraw approval'), findsOneWidget);
    });
  }
}
