import '../../assessment/presentation/online_hub.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../l10n/strings.dart';
import '../../auth/presentation/session.dart';
import '../../auth/presentation/pages.dart';
import '../../auth/domain/auth.dart';
import '../../learning/presentation/common.dart';
import '../providers.dart';
import 'shared.dart';
import 'remote_accounts.dart';
import '../../content/presentation/remote_manager.dart';
import 'admin.dart';
import 'parent.dart';
import 'teacher.dart';
import '../../assessment/presentation/manage.dart';
import '../../content/presentation/studio.dart';

typedef Destination = (String, IconData, String);
List<Destination> sections(Role role, Strings t) => [
  ('', Icons.dashboard_outlined, t.home),
  if (role == Role.parent) ...[
    ('attendance', Icons.event_available, t.attendance),
    ('grades', Icons.grade_outlined, t.grades),
    ('assignments', Icons.assignment_outlined, t.assignments),
    ('weekly', Icons.chat_outlined, t.weeklyReport),
    ('alerts', Icons.notifications_none, t.absenceAlerts),
    ('settings', Icons.settings_outlined, t.settings),
  ],
  if (role == Role.teacher) ...[
    ('courses', Icons.auto_stories_outlined, t.courses),
    ('studio', Icons.video_library_outlined, t.contentStudio),
    ('exams', Icons.assignment_outlined, t.examHub),
    ('sessions', Icons.videocam_outlined, t.live),
    ('students', Icons.people_outline, t.students),
    ('grading', Icons.assignment_turned_in_outlined, t.grading),
    ('messages', Icons.chat_bubble_outline, t.replies),
    ('ratings', Icons.star_outline, t.ratingsReceived),
    ('earnings', Icons.wallet_outlined, t.teacherPay),
  ],
  if (role == Role.admin) ...[
    ('teachers', Icons.co_present_outlined, t.teachers),
    ('students', Icons.groups_outlined, t.students),
    ('courses', Icons.menu_book_outlined, t.courses),
    ('studio', Icons.video_library_outlined, t.contentStudio),
    ('exams', Icons.assignment_outlined, t.examHub),
    ('plans', Icons.credit_card, t.plans),
    ('reports', Icons.analytics_outlined, t.reports),
    ('revenue', Icons.payments_outlined, t.income),
    ('settings', Icons.settings_outlined, t.settings),
  ],
];

class RoleDesk extends ConsumerWidget {
  final Role role;
  final String page;
  const RoleDesk(this.role, this.page, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final user = session.user;
    if (!session.ready) return const AcademyPage('/');
    if (user == null || user.role != role) return const SizedBox.shrink();
    final t = context.t;
    final controller = ref.watch(deskProvider(user));
    final repo = controller.repo;
    final unlocked = session.remote == null
        ? repo.canOpenSections
        : switch (role) {
            Role.teacher => user.approved,
            Role.parent => user.childId != null,
            _ => true,
          };
    final options = sections(role, t);
    final remote = session.remote;
    if (remote != null && role == Role.admin) {
      options.removeWhere(
        (d) => ['teachers', 'students', 'settings'].contains(d.$1),
      );
      options.add(('grading', Icons.rate_review_outlined, t.grading));
      options.insert(1, (
        'accounts',
        Icons.manage_accounts,
        t.localeName == 'ar' ? 'الحسابات والصلاحيات' : 'Accounts and access',
      ));
    }
    if (!unlocked) options.removeRange(1, options.length);
    final index = options.indexWhere((d) => d.$1 == page);
    final current = index < 0 ? 0 : index;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 800;
    final title = switch (role) {
      Role.teacher => t.instructorDesk,
      Role.parent => t.family,
      _ => t.adminDesk,
    };
    void navigate(int i) {
      final part = options[i].$1;
      context.go('/${role.name}${part.isEmpty ? '' : '/$part'}');
    }

    Future<void> more() async {
      final selected = await showModalBottomSheet<int>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (ctx) => ListView(
          shrinkWrap: true,
          children: [
            for (final (i, d) in options.indexed)
              ListTile(
                leading: Icon(d.$2),
                title: Text(d.$3),
                selected: i == current,
                onTap: () => Navigator.pop(ctx, i),
              ),
          ],
        ),
      );
      if (context.mounted && selected != null) navigate(selected);
    }

    final onlineGrades =
        remote != null &&
        unlocked &&
        (role == Role.parent
            ? ['', 'grades', 'assignments'].contains(page)
            : ['exams', 'grading'].contains(page));
    final main = onlineGrades
        ? OnlineHub(remote.api, role, page: page, key: ValueKey(page))
        : role == Role.admin &&
              remote != null &&
              (page == 'accounts' || page.isEmpty)
        ? RemoteAccounts(remote.api)
        : remote != null &&
              unlocked &&
              role != Role.parent &&
              (page == 'studio' || page == 'courses')
        ? RemoteManager(
            remote.api,
            page,
            key: ValueKey(page),
            admin: role == Role.admin,
          )
        : unlocked && page == 'exams'
        ? ExamManager(controller)
        : unlocked && page == 'studio'
        ? Studio(controller)
        : switch (role) {
            Role.parent => ParentPage(controller, page),
            Role.teacher => TeacherPage(controller, page),
            _ => AdminPage(controller, page),
          };
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: navy,
        foregroundColor: Colors.white,
        leading: const Icon(Icons.school_rounded, color: gold),
        title: Text(
          wide ? repo.settings.title : title,
          style: TextStyle(
            fontSize: wide ? 21 : 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          if (remote != null)
            IconButton(
              onPressed: session.refreshUser,
              icon: const Icon(Icons.refresh),
            ),
          IconButton(
            tooltip: t.language,
            onPressed: session.language,
            icon: const Icon(Icons.translate),
          ),
          IconButton(
            tooltip: t.dark,
            onPressed: session.theme,
            icon: Icon(
              session.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          if (wide)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: gold),
              onPressed: session.logout,
              icon: const Icon(Icons.logout),
              label: Text(t.logout),
            )
          else
            IconButton(
              tooltip: t.logout,
              onPressed: session.logout,
              icon: const Icon(Icons.logout, color: gold),
            ),
        ],
      ),
      bottomNavigationBar: wide || !unlocked
          ? null
          : NavigationBar(
              selectedIndex: current < 3 ? current : 3,
              onDestinationSelected: (i) {
                if (i == 3) {
                  more();
                } else {
                  navigate(i);
                }
              },
              destinations: [
                for (final d in options.take(3))
                  NavigationDestination(icon: Icon(d.$2), label: d.$3),
                NavigationDestination(
                  icon: const Icon(Icons.menu),
                  label: t.moreMenu,
                ),
              ],
            ),
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              SizedBox(
                width: 224,
                child: Material(
                  color: Theme.of(context).colorScheme.surface,
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 20,
                          horizontal: 12,
                        ),
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      for (final (i, d) in options.indexed)
                        ListTile(
                          selected: current == i,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          selectedTileColor: gold.withValues(alpha: .19),
                          leading: Icon(d.$2),
                          title: Text(d.$3),
                          onTap: () => navigate(i),
                        ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1140),
                  child: SingleChildScrollView(
                    key: PageStorageKey('${role.name}-$page'),
                    padding: EdgeInsets.all(wide ? 28 : 16),
                    child: StackList([
                      Section(
                        index < 0
                            ? t.notFound
                            : current == 0
                            ? t.hello + (repo.self?.name ?? user.name)
                            : options[current].$3,
                      ),
                      if (page.isEmpty && unlocked && role != Role.parent)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final d in options.where(
                              (d) =>
                                  (remote != null && d.$1 == 'courses') ||
                                  d.$1 == 'studio' ||
                                  d.$1 == 'exams',
                            ))
                              OutlinedButton.icon(
                                onPressed: () =>
                                    context.go('/${role.name}/${d.$1}'),
                                icon: Icon(d.$2),
                                label: Text(d.$3),
                              ),
                          ],
                        ),
                      if (remote != null)
                        Text(
                          t.localeName == 'ar'
                              ? 'الحسابات والكورسات والدروس والامتحانات والواجبات والدرجات على الخادم. التقارير والأنشطة الأخرى محلية للتجربة.'
                              : 'Accounts, courses, lessons, assessments and grades are online. Reports and other activities are local previews.',
                        ),
                      if (repo.storageFailed) Text(t.storageWarning),
                      if (index < 0)
                        FilledButton(
                          onPressed: () => navigate(0),
                          child: Text(t.home),
                        )
                      else
                        main,
                    ]),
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
