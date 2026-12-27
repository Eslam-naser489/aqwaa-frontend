import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/theme.dart';
import 'core/config.dart';
import 'features/auth/domain/auth.dart';
import 'features/auth/presentation/session.dart';
import 'features/auth/presentation/pages.dart';
import 'l10n/strings.dart';
import 'features/learning/presentation/student.dart';
import 'features/campus_page.dart';
import 'features/community/presentation/gallery.dart';
import 'features/community/presentation/hub.dart';
import 'features/school/presentation/desk.dart';

void main() {
  GoRouter.optionURLReflectsImperativeAPIs = true;
  runApp(const ProviderScope(child: Academy()));
}

String? guard(Session s, String path) {
  if (path == '/gallery') return null;
  if (!s.ready) return null;
  final u = s.user;
  if (u == null) {
    if (!AppConfig.mock && (path == '/otp' || path == '/forgot')) {
      return '/login';
    }
    if (path == '/') return s.seen ? '/login' : '/welcome';
    if (Signup.fromPath(path) != null) return null;
    if (path == '/otp' && s.pending != null) return null;
    if (['/welcome', '/login', '/register', '/forgot'].contains(path)) {
      return null;
    }
    return '/login';
  }
  if (u.role == Role.student) {
    if (path == '/stage') return null;
    if (path == '/path') return s.stage == null ? '/stage' : null;
    if (u.track == null) return '/stage';
    if (path.startsWith('/student/')) return null;
  }
  final home = '/${u.role.name}';
  if (u.role != Role.student && path.startsWith('$home/')) {
    return s.canOpenSections(u) ? null : home;
  }
  return path == home ? null : home;
}

final routerProvider = Provider<GoRouter>((ref) {
  final session = ref.read(sessionProvider);
  final router = GoRouter(
    refreshListenable: session,
    redirect: (_, state) => guard(session, state.uri.path),
    routes: [
      GoRoute(path: '/gallery', builder: (_, _) => const ProjectGallery()),
      for (final role in [Role.parent, Role.teacher, Role.admin])
        for (final suffix in ['', '/:page'])
          GoRoute(
            path: '/${role.name}$suffix',
            builder: (_, state) =>
                RoleDesk(role, state.pathParameters['page'] ?? ''),
          ),
      for (final path in [
        '/student',
        for (final page in activityRoutes) '/student/$page',
        ...campusPaths,
        '/student/courses',
        '/student/profile',
        '/student/edit',
        '/student/exams',
        '/student/certificates',
        '/student/help',
        '/student/progress',
        '/student/course/:course',
        '/student/course/:course/:lesson',
      ])
        GoRoute(path: path, builder: (_, state) => StudentPage(state)),
      for (final path in [
        '/',
        '/welcome',
        '/login',
        '/register',
        for (final signup in Signup.values) signup.path,
        '/forgot',
        '/otp',
        '/stage',
        '/path',
      ])
        GoRoute(
          path: path,
          builder: (_, _) => AcademyPage(path, key: ValueKey(path)),
        ),
    ],
    onException: (_, _, router) => router.go('/'),
  );
  ref.onDispose(router.dispose);
  return router;
});

class Academy extends ConsumerWidget {
  const Academy({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (c) => Strings.of(c).brand,
      theme: academyTheme(false),
      darkTheme: academyTheme(true),
      themeMode: session.dark ? ThemeMode.dark : ThemeMode.light,
      locale: session.english ? const Locale('en') : const Locale('ar', 'EG'),
      localizationsDelegates: Strings.localizationsDelegates,
      supportedLocales: Strings.supportedLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
