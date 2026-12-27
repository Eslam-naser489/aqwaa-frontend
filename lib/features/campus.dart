import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'learning/domain/catalog.dart';
import 'live/data/mock_live.dart';
import 'live/domain/live.dart';
import 'teachers/data/mock_teachers.dart';
import 'teachers/domain/teachers.dart';
import 'billing/data/mock_payment.dart';
import 'billing/domain/payment.dart';
import 'chat/data/mock_chat.dart';
import 'chat/domain/chat.dart';
import 'school/providers.dart';
import 'account/domain/notices.dart';
import 'account/data/mock_notices.dart';

class Campus extends ChangeNotifier {
  final NoticeRepository notices;
  final LiveRepository live;
  final TeacherRepository faculty;
  final ChatRepository chat;
  final PaymentService billing;
  final void Function(bool) _simulateFailure;
  Campus(
    this.notices,
    this.live,
    this.faculty,
    this.chat,
    this.billing,
    this._simulateFailure,
  );
  bool _paying = false;

  Future<Receipt?> checkout(
    String plan,
    PaymentMethod method, {
    bool decline = false,
  }) async {
    if (_paying || _disposed) return null;
    _paying = true;
    try {
      _simulateFailure(decline);
      return await update(billing.pay(plan, method));
    } finally {
      _simulateFailure(false);
      _paying = false;
    }
  }

  bool _disposed = false;
  Future<T> update<T>(Future<T> action) async {
    final result = await action;
    if (!_disposed) notifyListeners();
    return result;
  }

  Teacher? teacher(String? id) =>
      faculty.teachers.where((t) => t.id == id).firstOrNull;
  LiveSession? session(String? id) =>
      live.sessions.where((s) => s.id == id).firstOrNull;
  @override
  void dispose() {
    _disposed = true;
    chat.dispose();
    super.dispose();
  }
}

typedef CampusKey = ({String email, Catalog catalog});
final campusProvider = FutureProvider.family<Campus, CampusKey>((
  ref,
  key,
) async {
  final seed = jsonDecode(
    await rootBundle.loadString('assets/data/campus.json'),
  ) as Json;
  final school = await ref.watch(schoolProvider.future);
  final chat = MockChatRepository(seed['messages'])
    ..onSent = (room, message) => school.incoming(key.email, room, message);
  school.attachInbox(key.email, chat.receive);
  final teachers = MockTeacherRepository(seed['teachers'], key.catalog)
    ..onRating = school.rated
    ..directory = () => MockTeacherRepository(
      school.roster(seed['teachers']),
      key.catalog,
    ).teachers;
  final live =
      MockLiveRepository(
          seed['sessions'],
          key.catalog,
          includeAttendance: key.email == 'student@aqwaa.test',
        )
        ..scheduled = () => [
          for (final m in school.schedule)
            if (key.catalog.find(m.course) != null)
              LiveSession(
                'scheduled-${m.course}-${m.time.millisecondsSinceEpoch}',
                key.catalog.find(m.course)!,
                m.time,
                null,
                m.url,
                false,
              ),
        ];
  var decline = false;
  final campus = Campus(
    MockNotices(seed['notifications']),
    live,
    teachers,
    chat,
    MockPaymentService(seed['plans'], reject: () => decline)
      ..priceList = (() => school.prices)
      ..subscription = (() => school.current(key.email))
      ..onPaid = (receipt) => school.purchased(key.email, receipt),
    (value) => decline = value,
  );
  ref.onDispose(campus.dispose);
  return campus;
});
