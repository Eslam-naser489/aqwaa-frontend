import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../auth/domain/auth.dart';
import '../../community/domain/rules.dart';
import '../../community/presentation/controller.dart';
import '../../learning/domain/progress.dart';
import '../../learning/presentation/common.dart';

class Certificates extends StatelessWidget {
  final Dashboard data;
  final Account user;
  const Certificates(this.data, this.user, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return CommunitySurface(user, data, (view, _) {
      final volunteer =
          view.member.volunteerHours(view.data) >= Eligibility.certificateHours;
      Widget award(String title, String subtitle) => Panel(
        dark: true,
        child: Column(
          spacing: 14,
          children: [
            const Icon(Icons.workspace_premium, size: 60, color: gold),
            Text(
              title,
              style: const TextStyle(color: gold, fontWeight: FontWeight.bold),
            ),
            Text(
              user.name,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: Colors.white),
            ),
            Text(
              subtitle,
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Section(t.myCertificates),
          if (data.completed == 0 && !volunteer)
            Panel(
              child: Column(
                spacing: 14,
                children: [
                  const Icon(
                    Icons.workspace_premium_outlined,
                    color: gold,
                    size: 56,
                  ),
                  Text(t.earnCertificate, textAlign: TextAlign.center),
                  FilledButton(
                    onPressed: () => context.go('/student/courses'),
                    child: Text(t.courses),
                  ),
                  TextButton(
                    onPressed: () => context.push('/student/volunteer'),
                    child: Text(t.timeBank),
                  ),
                ],
              ),
            ),
          Tiles([
            for (final c in data.enrolled)
              if (data.progress.fraction(c) == 1)
                award(t.completionAward, context.label(c.title)),
            if (volunteer) award(t.certificate, t.timeBank),
          ]),
        ],
      );
    });
  }
}

class SupportPage extends StatelessWidget {
  const SupportPage({super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(
      spacing: 14,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Section(t.support),
        for (final item in [
          (t.helpLesson, t.helpLessonBody),
          (t.helpSession, t.helpSessionBody),
          (t.myCertificates, t.earnCertificate),
        ])
          Panel(
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(item.$1),
              children: [Text(item.$2)],
            ),
          ),
        FilledButton.icon(
          onPressed: () => context.go('/student/chat'),
          icon: const Icon(Icons.chat_outlined),
          label: Text(t.helpChat),
        ),
      ],
    );
  }
}
