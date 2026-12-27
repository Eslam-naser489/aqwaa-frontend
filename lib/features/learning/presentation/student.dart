import '../../assessment/presentation/online_hub.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../auth/presentation/session.dart';
import '../../auth/presentation/pages.dart';
import '../../auth/domain/auth.dart';
import '../../campus_page.dart';
import '../../school/providers.dart';
import '../../community/presentation/hub.dart';
import '../../community/presentation/controller.dart';
import 'common.dart';
import 'states.dart';
import '../../assessment/presentation/student_exams.dart';
import '../../account/presentation/inbox.dart';
import '../../account/presentation/profile.dart';
import '../../account/presentation/resources.dart';
import 'controller.dart';
import 'courses.dart';
import '../../content/presentation/student_library.dart';
import 'home.dart';
import 'lesson.dart';
import 'report.dart';

class StudentPage extends ConsumerWidget {
  final GoRouterState route;
  const StudentPage(this.route, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final user = session.user;
    if (!session.ready) return const AcademyPage('/');
    if (user == null || user.role != Role.student || user.track == null) {
      return const SizedBox.shrink();
    }
    final controller = ref.watch(learningProvider(user));
    final data = controller.data;
    final t = context.t;
    final school = ref.watch(schoolProvider).value;
    final wide = MediaQuery.sizeOf(context).width >= 800;
    final paths = [
      '/student',
      '/student/courses',
      '/student/live',
      '/student/chat',
      '/student/profile',
    ];
    final icons = [
      Icons.home_rounded,
      Icons.auto_stories_outlined,
      Icons.videocam_outlined,
      Icons.chat_bubble_outline,
      Icons.person_outline,
    ];
    final labels = [t.home, t.courses, t.live, t.chat, t.profile];
    final path = route.uri.path.replaceFirst(RegExp(r'/$'), '');
    final courseDetail = path.startsWith('/student/course/');
    final detail = !paths.contains(path);
    final index = switch (route.fullPath) {
      '/student/course/:course' || '/student/course/:course/:lesson' => 1,
      '/student/recording/:id' || '/student/rate/:id' => 2,
      '/student/chat/:id' => 3,
      _ => detail ? 4 : paths.indexOf(path),
    };
    void navigate(int i) => context.go(paths[i]);
    final c = data?.catalog.find(route.pathParameters['course']);
    final lessonId = route.pathParameters['lesson'];
    final lesson = c?.lessons.where((l) => l.id == lessonId).firstOrNull;
    Widget body() {
      final api = session.remote?.api;
      if (api != null && path == '/student/exams') {
        return OnlineHub(
          api,
          Role.student,
          course: route.uri.queryParameters['course'],
          lesson: route.uri.queryParameters['lesson'],
          key: ValueKey(route.uri.toString()),
        );
      }
      if (api != null && courseDetail && c == null) {
        return StudentLibrary(
          api,
          courseId: route.pathParameters['course'],
          lessonId: lessonId,
          key: ValueKey(path),
        );
      }
      if (api != null && path == '/student/courses') {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StudentLibrary(api),
            if (data != null)
              ExpansionTile(
                title: Text(
                  t.localeName == 'ar'
                      ? 'مكتبة تجريبية محلية'
                      : 'Local demo library',
                ),
                children: [
                  CourseCatalog(data, route.uri.queryParameters['track']),
                ],
              ),
          ],
        );
      }
      if (data == null) {
        return controller.failed
            ? EmptyState(
                t.failure,
                icon: Icons.cloud_off_outlined,
                retry: controller.reload,
              )
            : const LoadingSkeleton();
      }
      if (path == '/student/exams') {
        return StudentExams(
          user,
          data.catalog,
          route.uri.queryParameters['course'],
        );
      }
      if (path == '/student/edit') return EditProfile(session);
      if (path == '/student/certificates') return Certificates(data, user);
      if (path == '/student/help') return const SupportPage();
      if (path == '/student/progress') return Report(data);
      if (activityRoutes.contains(path.split('/').last)) {
        return CommunitySurface(
          user,
          data,
          (view, send) => ActivityPage(route.uri, view, send),
        );
      }
      if (campusPaths.contains(route.fullPath)) {
        return CampusPage((catalog: data.catalog, email: user.email), route);
      }
      if (courseDetail) {
        if (c == null || lessonId != null && lesson == null) {
          return EmptyState(t.notFound);
        }
        if (lesson != null) {
          return LessonPage(c, lesson, controller, key: ValueKey(lesson.id));
        }
        return CourseDetails(c, controller);
      }
      return switch (index) {
        0 =>
          api == null
              ? StudentHome(data, user)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    Section(t.hello + user.name),
                    FilledButton.icon(
                      onPressed: () => context.push('/student/exams'),
                      icon: const Icon(Icons.assignment),
                      label: Text(
                        t.localeName == 'ar'
                            ? 'الامتحانات والواجبات والدرجات'
                            : 'Exams, assignments and grades',
                      ),
                    ),
                    StudentLibrary(api),
                    ExpansionTile(
                      title: Text(
                        t.localeName == 'ar'
                            ? 'أنشطة تجريبية محلية'
                            : 'Local demo activities',
                      ),
                      children: [StudentHome(data, user)],
                    ),
                  ],
                ),
        1 => CourseCatalog(
          data,
          route.uri.queryParameters['track'],
          key: ValueKey(route.uri.query),
        ),
        _ => ProfilePage(session, school?.person(user.email)?.id ?? ''),
      };
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        leading: detail
            ? BackButton(
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    navigate(index);
                  }
                },
              )
            : const Icon(Icons.school_rounded, color: gold),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            school?.settings.title ?? t.brand,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        actions: [
          if (data != null && path != '/student/notifications')
            NoticeBell((email: user.email, catalog: data.catalog)),
          IconButton(
            tooltip: t.progress,
            onPressed: () => context.go('/student/progress'),
            icon: const Icon(Icons.insights_rounded),
          ),
          IconButton(
            tooltip: t.logout,
            onPressed: session.logout,
            icon: const Icon(Icons.logout_rounded, color: gold),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: index,
              onDestinationSelected: navigate,
              destinations: [
                for (int i = 0; i < paths.length; i++)
                  NavigationDestination(icon: Icon(icons[i]), label: labels[i]),
              ],
            ),
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              NavigationRail(
                extended: MediaQuery.sizeOf(context).width > 1000,
                scrollable: true,
                selectedIndex: index,
                onDestinationSelected: navigate,
                destinations: [
                  for (int i = 0; i < paths.length; i++)
                    NavigationRailDestination(
                      icon: Icon(icons[i]),
                      label: Text(labels[i]),
                    ),
                ],
              ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1030),
                  child: SingleChildScrollView(
                    key: PageStorageKey(path),
                    padding: EdgeInsets.all(wide ? 30 : 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 8,
                      children: [
                        if (controller.failed && data != null)
                          EmptyState(
                            t.failure,
                            icon: Icons.cloud_off_outlined,
                            retry: controller.reload,
                          ),
                        if (controller.busy && data != null)
                          const LinearProgressIndicator(color: gold),
                        body(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
