import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:intl/intl.dart' show DateFormat;

import '../../../core/theme.dart';
import '../../auth/domain/auth.dart';
import '../../learning/domain/catalog.dart';
import '../../learning/presentation/common.dart';
import '../domain/models.dart';
import '../providers.dart';
import 'shared.dart';

class CourseManager extends StatelessWidget {
  final DeskController controller;
  const CourseManager(this.controller, {super.key});
  Future<void> edit(BuildContext context, CourseRecord? row) {
    final t = context.t;
    final db = controller.repo;
    final course = row?.course;
    final teachers = db.people(Role.teacher).where((p) => p.active).toList();
    Person? owner = teachers.firstOrNull;
    String title = course == null ? '' : context.label(course.title);
    String price = course?.price.toString() ?? '99';
    String plan = row?.plan ?? db.plans.first.id;
    Track track = course?.track ?? Track.school;
    Stage stage = course?.stages.first ?? Stage.primary;
    return editor(
      context,
      row == null ? t.newCourse : t.editItem,
      (refresh) => [
        if (course == null && db.user.role == Role.admin && owner != null)
          Select<Person>(
            t.teacher,
            owner!,
            teachers,
            (p) => p.name,
            (p) => refresh(() => owner = p),
          ),
        Field(t.courseName, (v) => title = v, initial: title),
        Select(
          t.trackLabel,
          track,
          Track.values,
          context.track,
          (v) => refresh(() => track = v),
        ),
        Select(
          t.stageLabel,
          stage,
          Stage.values,
          context.stage,
          (v) => refresh(() => stage = v),
        ),
        Select<String>(
          t.planLabel,
          plan,
          db.plans.map((p) => p.id).toList(),
          context.planName,
          (v) => refresh(() => plan = v),
        ),
        Field(
          t.coursePrice,
          (v) => price = v,
          initial: price,
          type: TextInputType.number,
        ),
      ],
      () => controller.execute(
        (repo) => repo.saveCourse(course?.id, (
          title: title,
          price: int.tryParse(price) ?? -1,
          plan: plan,
          track: track,
          stage: stage,
        ), owner: owner?.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final repo = controller.repo;
    return StackList([
      if (repo.user.role == Role.teacher ||
          repo.people(Role.teacher).any((p) => p.active)) ...[
        FilledButton.icon(
          onPressed: () => edit(context, null),
          icon: const Icon(Icons.add),
          label: Text(t.newCourse),
        ),
        Text(t.contentHint),
      ],
      if (repo.courses.isEmpty) Text(t.noItems),
      Tiles([
        for (final row in repo.courses)
          Panel(
            child: StackList([
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.label(row.course.title),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: t.editItem,
                    onPressed: () => edit(context, row),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),
              Text(
                '${row.course.teacher} • ${context.track(row.course.track)}',
              ),
              Text(
                '${context.planName(row.plan)} • ${row.course.price} ${t.currency}',
              ),
              Text(
                '${row.published ? t.published : t.draft} • ${t.lessons} ${row.course.lessons.length}',
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final dest in [
                    ('studio', t.contentStudio),
                    ('exams', t.examHub),
                  ])
                    OutlinedButton(
                      onPressed: () => context.go(
                        '/${repo.user.role.name}/${dest.$1}?course=${row.course.id}',
                      ),
                      child: Text(dest.$2),
                    ),
                ],
              ),
            ]),
          ),
      ]),
    ]);
  }
}

class ScheduleManager extends StatelessWidget {
  final DeskController controller;
  const ScheduleManager(this.controller, {super.key});
  Future<void> create(BuildContext context, List<Course> courses) {
    final t = context.t;
    Course course = courses.first;
    String link = '';
    DateTime date = DateTime.now().add(const Duration(days: 1));
    TimeOfDay time = const TimeOfDay(hour: 18, minute: 0);
    return editor(
      context,
      t.newSession,
      (refresh) => [
        Select(
          t.courseLabel,
          course,
          courses,
          (c) => context.label(c.title),
          (v) => refresh(() => course = v),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.event),
          onPressed: () async {
            final chosen = await showDatePicker(
              context: context,
              initialDate: date,
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 730)),
            );
            if (chosen != null) refresh(() => date = chosen);
          },
          label: Text(
            '${t.chooseDate} • ${DateFormat.yMMMd(t.localeName).format(date)}',
          ),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.schedule),
          onPressed: () async {
            final chosen = await showTimePicker(
              context: context,
              initialTime: time,
            );
            if (chosen != null) refresh(() => time = chosen);
          },
          label: Text('${t.chooseTime} • ${time.format(context)}'),
        ),
        Field(t.meetingUrl, (v) => link = v, type: TextInputType.url),
      ],
      () => controller.execute(
        (db) => db.schedule((
          course: course.id,
          time: DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          ),
          url: Uri.tryParse(link.trim()) ?? Uri(),
        )),
      ),
      error: t.badMeeting,
    );
  }

  @override
  Widget build(BuildContext context) {
    final db = controller.repo;
    final t = context.t;
    final courses = db.courses
        .where((r) => r.published)
        .map((r) => r.course)
        .toList();
    if (courses.isEmpty) return Text(t.publishedHint);
    return StackList([
      FilledButton(
        onPressed: () => create(context, courses),
        child: Text(t.newSession),
      ),
      if (db.meetings.isEmpty) Text(t.noItems),
      for (final m in db.meetings)
        Panel(
          child: StackList([
            const Icon(Icons.videocam_outlined, color: gold),
            Text(
              context.label(courses.firstWhere((c) => c.id == m.course).title),
            ),
            Text(DateFormat.yMMMd(t.localeName).add_jm().format(m.time)),
            SelectableText(m.url.toString()),
          ]),
        ),
    ]);
  }
}
