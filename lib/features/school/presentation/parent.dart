import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/theme.dart';
import '../../auth/domain/auth.dart';
import '../../learning/presentation/common.dart';

import '../providers.dart';
import 'shared.dart';

class ParentPage extends StatelessWidget {
  final DeskController controller;
  final String page;
  const ParentPage(this.controller, this.page, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final db = controller.repo;
    final child = db.people(Role.student).firstOrNull;
    if (child == null) {
      return db.self?.role == Role.parent
          ? Text(
              t.localeName == 'ar'
                  ? 'في انتظار ربط الطالب عن طريق الإدارة'
                  : 'Waiting for an administrator to link a student',
            )
          : LinkChild(controller);
    }
    final info = db.status(child.id)!;
    final assignments = db.assignments;
    final marks = assignments.where((w) => w.grade != null).toList();
    final notes = marks
        .where((w) => w.note.first.isNotEmpty)
        .map((w) => context.label(w.note))
        .join('\n');
    final now = DateTime.now();
    String date(int i) =>
        DateFormat.yMMMd(t.localeName)
            .format(DateTime(now.year, now.month, now.day - i - 1));
    final attendance = info.trackedDays == 0 ? '—' : '${info.attendance}%';
    final stats = Stats([
      (Icons.event_available, t.attendance, attendance),
      (Icons.school, t.average, info.grades.isEmpty ? '—' : '${info.average}%'),
      (Icons.insights, t.completion, '${info.progress}%'),
      (
        Icons.assignment_turned_in_outlined,
        t.assignments,
        '${marks.length} / ${assignments.length}',
      ),
    ]);
    Widget days(bool onlyAbsent) => StackList([
      for (int i = 0; i < info.trackedDays; i++)
        if (!onlyAbsent || info.absences.contains(i))
          Panel(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                info.absences.contains(i)
                    ? Icons.event_busy
                    : Icons.event_available,
                color: gold,
              ),
              title: Text(date(i)),
              trailing: Text(info.absences.contains(i) ? t.absent : t.present),
            ),
          ),
    ]);
    final content = switch (page) {
      'attendance' => days(false),
      'alerts' => days(true),
      'grades' => StackList([
        for (final entry in info.grades.entries)
          Panel(
            child: ListTile(
              title: Text(
                context.label(
                  db.lessonTitle(entry.key) ?? [entry.key, entry.key],
                ),
              ),
              trailing: Text('${entry.value}%'),
            ),
          ),
        for (final w in marks)
          Panel(
            child: ListTile(
              title: Text(context.label(w.title)),
              subtitle: Text(context.label(w.note)),
              trailing: Text('${w.grade}%'),
            ),
          ),
      ]),
      'assignments' => StackList([
        for (final w in assignments)
          Panel(
            child: StackList([
              Text(context.label(w.title)),
              Text(w.file),
              Text(w.grade == null ? t.notGraded : '${w.grade} / 100'),
              if (w.note.first.isNotEmpty) Text(context.label(w.note)),
            ]),
          ),
      ]),
      'weekly' => StackList([
        Text(t.waPreview),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.tertiaryContainer
                .withValues(alpha: .36),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Panel(
            child: StackList([
              Row(
                children: [
                  const Icon(Icons.chat_rounded, color: gold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t.weeklyReport,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              Text('${date(6)} — ${date(0)}'),
              Text(child.name),
              Text('${t.attendance} • $attendance'),
              Text(
                '${t.grades} • ${info.grades.isEmpty ? '—' : '${info.average}%'}',
              ),
              Text(
                '${t.assignments} • ${marks.length} / ${assignments.length}',
              ),
              for (final w in marks)
                Text('${context.label(w.title)} • ${w.grade}%'),
              Text('${t.completion} • ${info.progress}%'),
              const Divider(),
              Text(t.teacherNotes),
              Text(notes.isEmpty ? '—' : notes),
            ]),
          ),
        ),
      ]),
      'settings' => StackList([
        ReportSettings(controller, key: ValueKey(child.id)),
        if (db.self?.role != Role.parent) LinkChild(controller, changing: true),
      ]),
      _ => StackList([
        stats,
        Section(t.absenceAlerts),
        if (info.absences.isEmpty) Text(t.noItems) else days(true),
      ]),
    };
    return StackList([
      Panel(
        dark: true,
        child: Row(
          spacing: 14,
          children: [
            const CircleAvatar(
              backgroundColor: gold,
              foregroundColor: navy,
              child: Icon(Icons.school),
            ),
            Expanded(
              child: Text(
                child.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Text(child.id, style: const TextStyle(color: gold)),
          ],
        ),
      ),
      content,
    ]);
  }
}

class LinkChild extends StatefulWidget {
  final DeskController controller;
  final bool changing;
  const LinkChild(this.controller, {super.key, this.changing = false});
  @override
  State<LinkChild> createState() => _LinkState();
}

class _LinkState extends State<LinkChild> {
  String code = '';
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Panel(
      child: StackList([
        const Icon(Icons.family_restroom, size: 52, color: gold),
        Text(t.linkHint, textAlign: TextAlign.center),
        Field(t.studentId, (v) => code = v),
        FilledButton(
          onPressed: () => context.commit(
            widget.controller,
            (db) => db.link(code),
            error: t.badId,
          ),
          child: Text(widget.changing ? t.changeChild : t.linkChild),
        ),
      ]),
    );
  }
}

class ReportSettings extends StatefulWidget {
  final DeskController controller;
  const ReportSettings(this.controller, {super.key});
  @override
  State<ReportSettings> createState() => _ReportState();
}

class _ReportState extends State<ReportSettings> {
  late bool enabled = widget.controller.repo.family.enabled;
  late String phone = widget.controller.repo.family.phone;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Panel(
      child: StackList([
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(t.weeklyOpt),
          value: enabled,
          onChanged: (v) => setState(() => enabled = v),
        ),
        Field(
          t.phone,
          (v) => phone = v,
          initial: phone,
          type: TextInputType.phone,
        ),
        Text(t.waPreview),
        FilledButton(
          onPressed: () => context.commit(
            widget.controller,
            (db) => db.setReports(enabled, phone),
            error: t.badPhone,
          ),
          child: Text(t.saveChanges),
        ),
      ]),
    );
  }
}
