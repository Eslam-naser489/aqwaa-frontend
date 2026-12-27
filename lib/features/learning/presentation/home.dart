import '../../live/presentation/countdown.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../auth/domain/auth.dart';
import '../../community/presentation/controller.dart';
import '../../community/domain/models.dart';
import '../domain/progress.dart';
import 'common.dart';

class StudentHome extends StatelessWidget {
  final Dashboard data;
  final Account user;
  const StudentHome(this.data, this.user, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final p = data.progress;
    final catalog = data.catalog;
    final active = data.active;
    final current = active.firstOrNull ?? catalog.suggest(user);
    final next = p.resume(current);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        Section(t.hello + user.name),
        Wrap(
          spacing: 20,
          runSpacing: 8,
          children: [
            CommunitySurface(
              user,
              data,
              (view, _) => ActionChip(
                avatar: const Icon(Icons.stars_rounded, color: gold),
                label: Text('${t.points} • ${view.ledger.balance}'),
                onPressed: () => context.push('/student/rewards'),
              ),
            ),
            Chip(
              avatar: const Icon(
                Icons.local_fire_department_rounded,
                color: gold,
              ),
              label: Text('${t.streak} • ${p.streak(DateTime.now())}'),
            ),
            ActionChip(
              avatar: const Icon(Icons.emoji_events_outlined, color: gold),
              label: Text(t.community),
              onPressed: () => context.push('/student/community'),
            ),
            ActionChip(
              avatar: const Icon(Icons.quiz_outlined, color: gold),
              label: Text(t.examHub),
              onPressed: () => context.push('/student/exams'),
            ),
          ],
        ),
        Panel(
          dark: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      active.isEmpty ? t.suggested : t.currentLesson,
                      style: const TextStyle(color: gold),
                    ),
                  ),
                  Icon(symbols[current.track.index], color: gold, size: 34),
                ],
              ),
              Text(
                context.label(current.title),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 23,
                ),
              ),
              Text(
                context.label(next.title),
                style: const TextStyle(color: Colors.white70),
              ),
              Meter(p.fraction(current)),
              FilledButton(
                onPressed: () => context.push(
                  active.isEmpty
                      ? courseUrl(current)
                      : lessonUrl(current, next),
                ),
                child: Text(active.isEmpty ? t.startCourse : t.resume),
              ),
            ],
          ),
        ),
        Section(t.paths, more: () => context.go('/student/courses')),
        Tiles([
          for (final track in Track.values)
            Panel(
              onTap: () => context.go('/student/courses?track=${track.name}'),
              child: Column(
                spacing: 8,
                children: [
                  Icon(symbols[track.index], color: gold, size: 32),
                  SizedBox(
                    height: 50,
                    child: Center(
                      child: Text(
                        context.track(track),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ], minWidth: 133),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in [
              (Icons.people_outline, t.teachers, 'teachers'),
              (Icons.credit_card, t.plans, 'plans'),
              (Icons.insights, t.progress, 'progress'),
            ])
              ActionChip(
                avatar: Icon(item.$1),
                label: Text(item.$2),
                onPressed: () => context.push('/student/${item.$3}'),
              ),
          ],
        ),
        Section(t.upcoming, more: () => context.go('/student/live')),
        Panel(
          onTap: () => context.go('/student/live'),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 8,
            spacing: 18,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.label(catalog.upcoming.title),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(catalog.upcoming.teacher),
                ],
              ),
              Countdown(catalog.starts),
            ],
          ),
        ),
        Section(t.resume),
        if (active.isEmpty)
          Text(t.noActivity)
        else
          Tiles([for (final c in active) CourseCard(c, p)]),
        Section(t.leaders, more: () => context.push('/student/rankings')),
        CommunitySurface(
          user,
          data,
          (view, _) => Panel(
            child: Column(
              children: [
                for (final (i, entry)
                    in view.ranks(Board.weekly).take(3).indexed)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: navy,
                      foregroundColor: gold,
                      child: Text('${i + 1}'),
                    ),
                    title: Text(entry.name),
                    trailing: Text(
                      '${entry.value} ★',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
