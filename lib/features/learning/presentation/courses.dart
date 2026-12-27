import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../auth/domain/auth.dart';
import '../domain/catalog.dart';
import '../domain/progress.dart';
import 'common.dart';
import 'states.dart';
import 'controller.dart';

class CourseCatalog extends StatefulWidget {
  final Dashboard data;
  final String? filter;
  const CourseCatalog(this.data, this.filter, {super.key});
  @override
  State<CourseCatalog> createState() => _CourseCatalogState();
}

class _CourseCatalogState extends State<CourseCatalog> {
  late Track? track = Track.values
      .where((v) => v.name == widget.filter)
      .firstOrNull;
  Stage? stage;
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final courses = widget.data.catalog.courses.where(
      (c) => c.matches(search.text, stage, track),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Section(t.courses),
        TextField(
          controller: search,
          decoration: InputDecoration(
            labelText: t.search,
            prefixIcon: const Icon(Icons.search),
          ),
          onChanged: (_) => setState(() {}),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final v in <Track?>[null, ...Track.values])
              ChoiceChip(
                label: Text(v == null ? t.all : context.track(v)),
                selected: track == v,
                onSelected: (_) => setState(() => track = v),
              ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: DropdownButton<Stage?>(
                isExpanded: true,
                hint: Text(t.stage),
                value: stage,
                items: [
                  DropdownMenuItem(value: null, child: Text(t.all)),
                  for (final s in Stage.values)
                    DropdownMenuItem(value: s, child: Text(context.stage(s))),
                ],
                onChanged: (v) => setState(() => stage = v),
              ),
            ),
            TextButton(
              onPressed: () => setState(() {
                track = null;
                stage = null;
                search.clear();
              }),
              child: Text(t.clear),
            ),
          ],
        ),
        if (courses.isEmpty)
          EmptyState(t.noResults)
        else
          Tiles([for (final c in courses) CourseCard(c, widget.data.progress)]),
      ],
    );
  }
}

class CourseDetails extends StatelessWidget {
  final Course course;
  final LearningController controller;
  const CourseDetails(this.course, this.controller, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = course;
    final p = controller.data!.progress;
    final enrolled = p.enrolled.contains(c.id);
    final plan = switch (c.plan) {
      'basic' => t.basicPlan,
      'premium' => t.premiumPlan,
      'career' => t.careerPlan,
      _ => switch (c.track) {
        Track.school => t.basicPlan,
        Track.career => t.careerPlan,
        _ => t.premiumPlan,
      },
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        Panel(
          dark: true,
          child: Column(
            spacing: 12,
            children: [
              Icon(symbols[c.track.index], color: gold, size: 64),
              Text(
                context.label(c.title),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text(
                '${c.teacher}    ★ ${c.rating.toStringAsFixed(1)}',
                style: const TextStyle(color: gold, fontSize: 17),
              ),
              Text(
                '${c.lessons.length} ${t.lessons}   •   ${c.seconds} ${t.seconds}',
                style: const TextStyle(color: Colors.white),
              ),
              Text(
                '$plan   •   ${c.price} ${t.currency}',
                style: const TextStyle(color: Colors.white),
              ),
              if (enrolled) Meter(p.fraction(c)),
              FilledButton(
                onPressed: controller.busy
                    ? null
                    : () async {
                        if (await controller.apply(Enroll(c)) &&
                            context.mounted) {
                          context.push(lessonUrl(c, p.resume(c)));
                        }
                      },
                child: Text(enrolled ? t.resume : t.startCourse),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              label: Text(t.groups),
              onPressed: () => context.push('/student/chat/group-${c.id}'),
            ),
            ActionChip(
              label: Text(t.teachers),
              onPressed: () => context.push('/student/teachers'),
            ),
            ActionChip(
              label: Text(t.plans),
              onPressed: () => context.push('/student/plans'),
            ),
          ],
        ),
        OutlinedButton.icon(
          onPressed: () => context.push('/student/exams?course=${c.id}'),
          icon: const Icon(Icons.quiz_outlined),
          label: Text(t.examHub),
        ),
        Section(t.courseContent),
        for (final (i, l) in c.lessons.indexed)
          Panel(
            onTap: () async {
              if (await controller.apply(Enroll(c)) && context.mounted) {
                context.push(lessonUrl(c, l));
              }
            },
            child: Row(
              spacing: 12,
              children: [
                Icon(
                  p.done.containsKey(l.id)
                      ? Icons.check_circle
                      : Icons.play_circle_outline,
                  color: gold,
                ),
                Expanded(child: Text('${i + 1}. ${context.label(l.title)}')),
                Text('${l.seconds} ${t.seconds}'),
              ],
            ),
          ),
      ],
    );
  }
}
