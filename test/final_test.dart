import 'dart:convert';
import 'dart:io';

import 'package:aqwaa/features/account/data/mock_notices.dart';
import 'package:aqwaa/features/auth/data/mock_auth.dart';
import 'package:aqwaa/features/auth/domain/auth.dart';
import 'package:aqwaa/features/learning/domain/catalog.dart';
import 'package:aqwaa/features/live/data/mock_live.dart';
import 'package:aqwaa/features/account/presentation/inbox.dart';
import 'package:aqwaa/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Json read(String path) => jsonDecode(File(path).readAsStringSync());
  final seed = read('assets/data/campus.json');
  test('English and Arabic ship identical non-empty message keys', () {
    Set<String> keys(String locale) {
      final data = read('lib/l10n/app_$locale.arb');
      final keys = data.keys.where((k) => !k.startsWith('@')).toSet();
      for (final key in keys) {
        expect((data[key] as String).trim(), isNotEmpty, reason: key);
      }
      return keys;
    }

    expect(keys('en'), keys('ar'));
  });
  test(
    'notice read status and badge preference belong to each account',
    () async {
      final a = MockNotices(seed['notifications']),
          b = MockNotices(seed['notifications']);
      expect(a.items.map((e) => e.toJson()).toList(), seed['notifications']);
      expect(await a.markRead(id: 'missing'), false);
      final count = a.unread;
      expect(count, greaterThan(1));
      await a.markRead(id: a.items.first.id);
      await a.markRead(id: a.items.first.id);
      expect(a.unread, count - 1);
      await a.setEnabled(false);
      expect(a.enabled, false);
      await a.markRead();
      expect(a.unread, 0);
      expect(b.unread, count);
      expect(b.enabled, true);
    },
  );
  test(
    'schedule change is unique, future only and leaves original time intact',
    () async {
      final now = DateTime.now();
      final catalog = Catalog.fromJson(read('assets/data/learning.json'), now);
      final live = MockLiveRepository(seed['sessions'], catalog);
      final first = live.sessions.firstWhere((s) => s.starts.isAfter(now));
      final old = live.sessions.firstWhere((s) => s.starts.isBefore(now));
      final next = now.add(const Duration(days: 3));
      expect(await live.requestChange(old.id, next), false);
      expect(await live.requestChange('missing', next), false);
      expect(
        await live.requestChange(
          first.id,
          now.subtract(const Duration(days: 1)),
        ),
        false,
      );
      expect(await live.requestChange(first.id, first.starts), false);
      expect(await live.requestChange(first.id, next), true);
      expect(
        await live.requestChange(first.id, next.add(const Duration(hours: 1))),
        false,
      );
      expect(live.proposal(first.id), next);
      expect(
        live.sessions.firstWhere((e) => e.id == first.id).starts,
        first.starts,
      );
    },
  );
  test('profile saves preserve access and cannot change role', () async {
    const user = Account('Omar', 'demo@test.io', '01000000000', Role.student);
    final auth = MockAuthRepository([user]);
    expect(
      (await auth.save(Account('X', user.email, user.phone, Role.admin))).error,
      isNotNull,
    );
    expect(
      (await auth.login(user.email, 'Aqwaa123')).value?.role,
      Role.student,
    );
  });
  for (final width in [360.0, 1150.0]) {
    testWidgets(
      'English dark mode student services and role navigation $width',
      (tester) async {
        for (final name in ['users', 'campus', 'community', 'learning']) {
          rootBundle.evict('assets/data/$name.json');
        }
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        SharedPreferences.setMockInitialValues({
          'english': true,
          'dark': true,
          'seen': true,
        });
        await tester.pumpWidget(const ProviderScope(child: Academy()));
        await tester.pumpAndSettle();
        Future<void> press(Finder f) async {
          await tester.ensureVisible(f);
          await tester.pumpAndSettle();
          await tester.tap(f);
          await tester.pumpAndSettle();
        }

        Future<void> tap(String text) => press(find.text(text).first);
        await tap('Student');
        await tap('University');
        await tap('Programming');
        final bell = find.byType(NoticeBell);
        expect(Theme.of(tester.element(bell)).brightness, Brightness.dark);
        expect(Directionality.of(tester.element(bell)), TextDirection.ltr);
        await press(find.byTooltip('Notifications'));
        await tap('Mark all as read');
        expect(find.text('Unread'), findsNothing);
        await press(find.byType(Switch));
        await press(find.byIcon(Icons.person_outline).first);
        await tap('Edit profile');
        await tester.enterText(find.byType(TextFormField).first, 'Mona Saleh');
        await tester.enterText(find.byType(TextFormField).last, '1');
        await tap('Save');
        expect(find.text('Enter a valid phone number'), findsOneWidget);
        await tester.enterText(find.byType(TextFormField).last, '01012345678');
        await tap('Save');
        expect(find.text('Mona Saleh'), findsOneWidget);
        await tap('My certificates');
        expect(find.textContaining('Finish every lesson'), findsOneWidget);
        await press(find.byType(BackButton));
        await tap('Help and support');
        await tap('What if I miss a session?');
        expect(find.textContaining('original schedule'), findsOneWidget);
        await press(find.byTooltip('Sign out'));
        for (final role in ['Parent', 'Teacher', 'Admin']) {
          await tap(role);
          expect(find.text('$role dashboard'), findsWidgets);
          if (width < 800) {
            await press(find.byTooltip('Sign out'));
          } else {
            await tap('Sign out');
          }
        }
      },
    );
  }
}
