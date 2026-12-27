import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'campus.dart';
import 'account/presentation/inbox.dart';
import 'learning/presentation/common.dart';
import 'learning/presentation/states.dart';
import 'billing/presentation/plans.dart';
import 'live/presentation/live_page.dart';
import 'teachers/presentation/teachers_page.dart';
import 'chat/presentation/inbox.dart';
import 'chat/presentation/conversation.dart';

const campusPaths = [
  '/student/notifications',
  '/student/live',
  '/student/recording/:id',
  '/student/chat',
  '/student/chat/:id',
  '/student/teachers',
  '/student/teacher/:id',
  '/student/rate/:id',
  '/student/plans',
  '/student/checkout/:id',
];

class CampusPage extends ConsumerWidget {
  final CampusKey account;
  final GoRouterState route;
  const CampusPage(this.account, this.route, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = campusProvider(account);
    return ref
        .watch(provider)
        .when(
          loading: () => const LoadingSkeleton(),
          error: (_, _) => EmptyState(
            context.t.failure,
            icon: Icons.cloud_off_outlined,
            retry: () => ref.invalidate(provider),
          ),
          data: (campus) => ListenableBuilder(
            listenable: campus,
            builder: (context, _) => screen(context, campus),
          ),
        );
  }

  Widget screen(BuildContext context, Campus campus) {
    final id = route.pathParameters['id'];
    final catalog = account.catalog;
    final session = campus.session(id);
    final teacher = campus.teacher(id);
    final plan = campus.billing.plans.where((p) => p.id == id).firstOrNull;
    switch (route.fullPath) {
      case '/student/notifications':
        return NotificationPage(campus);
      case '/student/live':
        return LivePage(
          campus,
          archive: route.uri.queryParameters['tab'] == 'recordings',
        );
      case '/student/recording/:id':
        if (session?.recording != null) return RecordingPage(session!);
      case '/student/rate/:id':
        if (session != null) return RatingPage(campus, session);
      case '/student/teachers':
        return TeachersPage(campus);
      case '/student/teacher/:id':
        if (teacher != null) return TeacherProfile(teacher, campus);
      case '/student/plans':
        return Plans(campus);
      case '/student/checkout/:id':
        if (plan != null) return Checkout(campus, plan);
      case '/student/chat':
        return Inbox(campus, catalog);
      case '/student/chat/:id':
        if (id == null) break;
        final course = id.startsWith('group-')
            ? catalog.find(id.substring(6))
            : null;
        final target = id.startsWith('direct-')
            ? campus.teacher(id.substring(7))
            : null;
        if (target != null || course != null) {
          return Conversation(
            id,
            target?.name ?? context.label(course!.title),
            campus.chat,
            key: ValueKey(id),
          );
        }
    }
    return Text(context.t.notFound);
  }
}
