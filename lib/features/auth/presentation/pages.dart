import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../l10n/strings.dart';
import '../domain/auth.dart';
import 'session.dart';
import 'frame.dart';
import 'forms.dart';
import 'signup.dart';

List<String> stages(Strings t) => [
  t.primary,
  t.middle,
  t.secondary,
  t.university,
  t.graduate,
];
List<String> tracks(Strings t) => [t.school, t.coding, t.languages, t.career];

class AcademyPage extends ConsumerWidget {
  final String path;
  const AcademyPage(this.path, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionProvider);
    final t = Strings.of(context);
    if (!s.ready || path == '/') {
      return Scaffold(
        backgroundColor: navy,
        body: Center(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const Brand(large: true),
                const SizedBox(height: 32),
                if (s.failed) ...[
                  Text(t.failure, style: const TextStyle(color: Colors.white)),
                  TextButton(
                    onPressed: s.init,
                    child: Text(t.retry, style: const TextStyle(color: gold)),
                  ),
                ] else
                  const CircularProgressIndicator(color: gold),
              ],
            ),
          ),
        ),
      );
    }

    return AcademyFrame(
      s,
      child: switch (path) {
        '/welcome' => Intro(s),
        '/register' => const SignupPicker(),
        '/login' || '/forgot' || '/otp' => AuthForm(path, s),
        _ when Signup.fromPath(path) != null => AuthForm(
          path,
          s,
          signup: Signup.fromPath(path),
        ),
        '/stage' || '/path' => Choices(s, path == '/stage'),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class Intro extends StatefulWidget {
  final Session session;
  const Intro(this.session, {super.key});
  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> {
  int page = 0;
  void finish() {
    widget.session.finish();
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final t = Strings.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 20,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(onPressed: finish, child: Text(t.skip)),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Column(
            key: ValueKey(page),
            spacing: 20,
            children: [
              Container(
                width: 146,
                height: 146,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: gold.withValues(alpha: .14),
                  border: Border.all(color: gold.withValues(alpha: .4)),
                ),
                child: Center(
                  child: CircleAvatar(
                    radius: 56,
                    backgroundColor: navy,
                    child: Icon(
                      [
                        Icons.auto_stories_rounded,
                        Icons.video_camera_front_outlined,
                        Icons.emoji_events_outlined,
                      ][page],
                      color: gold,
                      size: 60,
                    ),
                  ),
                ),
              ),
              Heading([t.introOne, t.introTwo, t.introThree][page]),
              Text(
                [t.descOne, t.descTwo, t.descThree][page],
                textAlign: TextAlign.center,
                style: const TextStyle(height: 1.8, fontSize: 16),
              ),
            ],
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 6,
          children: [
            for (var i = 0; i < 3; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: i == page ? 28 : 8,
                height: 8,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: i == page ? gold : Theme.of(context).dividerColor,
                ),
              ),
          ],
        ),
        FilledButton(
          onPressed: page == 2 ? finish : () => setState(() => page++),
          child: Text(page == 2 ? t.start : t.next),
        ),
        if (page > 0)
          TextButton(
            onPressed: () => setState(() => page--),
            child: Text(t.back),
          ),
      ],
    );
  }
}

class Choices extends StatelessWidget {
  final Session session;
  final bool stage;
  const Choices(this.session, this.stage, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = Strings.of(context);
    final items = stage ? stages(t) : tracks(t);
    final icons = stage
        ? [
            Icons.child_care,
            Icons.auto_stories,
            Icons.school,
            Icons.account_balance,
            Icons.workspace_premium,
          ]
        : [Icons.menu_book, Icons.code, Icons.language, Icons.work_outline];
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 14,
      children: [
        Heading(stage ? t.stage : t.path),
        LinearProgressIndicator(value: stage ? 0.5 : 1, color: gold),
        for (var i = 0; i < items.length; i++)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(58),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: Icon(icons[i], color: gold),
            label: Row(
              children: [
                Expanded(child: Text(items[i])),
                const Icon(Icons.arrow_forward_ios, size: 16),
              ],
            ),
            onPressed: () async {
              if (stage) {
                session.select(Stage.values[i]);
                context.go('/path');
              } else {
                final error = await session.choose(Track.values[i]);
                if (context.mounted) {
                  if (error == null) {
                    context.go('/student');
                  } else {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(t.failure)));
                  }
                }
              }
            },
          ),
        if (!stage)
          TextButton(onPressed: () => context.go('/stage'), child: Text(t.back))
        else if (session.user?.track != null)
          TextButton(
            onPressed: () => context.go('/student'),
            child: Text(t.back),
          )
        else
          TextButton(onPressed: session.logout, child: Text(t.logout)),
      ],
    );
  }
}
