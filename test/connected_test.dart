import 'package:aqwaa/main.dart';
import 'package:aqwaa/core/config.dart';
import 'package:aqwaa/features/auth/domain/auth.dart';
import 'package:aqwaa/features/auth/presentation/session.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'remote teacher registration, approval refresh and session revocation',
    (tester) async {
      SharedPreferences.setMockInitialValues({'seen': true});
      final scope = ProviderContainer();
      addTearDown(scope.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: scope, child: const Academy()),
      );
      await tester.pumpAndSettle();
      final s = scope.read(sessionProvider);
      final router = scope.read(routerProvider);
      const applicant = Account(
        'Demo Teacher',
        'demo@example.invalid',
        '01000000000',
        Role.teacher,
      );
      bool approved = false, blocked = false;
      final requests = <RequestOptions>[];
      s.remote!.api.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            requests.add(o);
            if (blocked) {
              h.reject(
                DioException(
                  requestOptions: o,
                  response: Response(requestOptions: o, statusCode: 401),
                ),
              );
            } else {
              h.resolve(
                Response(
                  requestOptions: o,
                  statusCode: 200,
                  data: {
                    ...applicant.toJson(),
                    'id': 'teacher-1',
                    'approved': approved,
                    'token': 'test',
                  },
                ),
              );
            }
          },
        ),
      );
      expect(s.ready, true);
      final register = s.authenticate(
        () => s.repo.register(applicant, 'test-account-only'),
      );
      await tester.pumpAndSettle();
      expect((requests.first.data as Map).containsKey('approved'), false);
      expect(await register, isNull);
      router.go('/teacher/studio');
      await tester.pumpAndSettle();
      expect(find.text('بانتظار اعتماد الإدارة'), findsOneWidget);
      approved = true;
      final refresh = s.refreshUser();
      await tester.pumpAndSettle();
      await refresh;
      router.go('/teacher/studio');
      await tester.pumpAndSettle();
      expect(find.text('إعداد الدروس'), findsWidgets);
      blocked = true;
      final revoke = s.refreshUser();
      await tester.pumpAndSettle();
      await revoke;
      expect(requests.where((o) => o.path == 'fixture/self').length, 2);
      expect(
        requests
            .skip(1)
            .every((o) => o.headers['Authorization'] == 'Bearer test'),
        true,
      );
      expect(s.user, isNull);
      expect(find.byType(TextFormField), findsNWidgets(2));
    },
    skip: AppConfig.mock,
  );
}
