import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../core/theme.dart';
import '../../auth/domain/auth.dart';
import '../../learning/presentation/common.dart';
import '../domain/models.dart';
import '../providers.dart';
import 'shared.dart';
import 'studio.dart';

class TeacherPage extends StatelessWidget {
  final DeskController controller;
  final String page;
  const TeacherPage(this.controller, this.page, {super.key});
  Future<void> grade(BuildContext context, Work work) {
    final t = context.t;
    String mark = work.grade?.toString() ?? '';
    String note = context.label(work.note);
    return editor(
      context,
      t.saveGrade,
      (_) => [
        Text(context.label(work.title)),
        Text(work.file),
        Field(
          t.mark,
          (v) => mark = v,
          initial: mark,
          type: TextInputType.number,
        ),
        Field(t.feedback, (v) => note = v, initial: note, lines: 3),
      ],
      () => controller.execute(
        (db) => db.mark(work, int.tryParse(mark) ?? -1, note),
      ),
      error: t.invalidGrade,
    );
  }

  Future<void> reply(BuildContext context, String student) {
    String text = '';
    return editor(
      context,
      context.t.reply,
      (_) => [Field(context.t.message, (v) => text = v, lines: 3)],
      () => controller.execute((db) => db.reply(student, text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final db = controller.repo;
    if (!db.canOpenSections) {
      return Panel(
        child: Column(
          spacing: 14,
          children: [
            const Icon(Icons.hourglass_top_rounded, color: gold, size: 48),
            Text(
              t.pendingApproval,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            Text(t.teacherWait, textAlign: TextAlign.center),
            Text(db.user.email, textDirection: TextDirection.ltr),
          ],
        ),
      );
    }
    final students = db.people(Role.student);
    final ratings = db.reviews;
    final earnings = db.payouts;
    final total = earnings.values.fold<int>(0, (a, b) => a + b);
    final average = ratings.isEmpty
        ? '—'
        : (ratings.fold<double>(0, (a, b) => a + b.score) / ratings.length)
              .toStringAsFixed(1);
    final pending = db.assignments.where((w) => w.grade == null);
    String money(int v) =>
        '${NumberFormat('#,##0', 'en').format(v)} ${t.currency}';
    String studentName(String id) =>
        students.where((s) => s.id == id).firstOrNull?.name ?? id;
    Widget work(Work w) => Panel(
      child: StackList([
        Text(
          studentName(w.student),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        Text(context.label(w.title)),
        Text(w.file),
        Text(w.grade == null ? t.notGraded : '${w.grade} / 100'),
        if (w.note.first.isNotEmpty) Text(context.label(w.note)),
        OutlinedButton(
          onPressed: () => grade(context, w),
          child: Text(t.saveGrade),
        ),
      ]),
    );
    return switch (page) {
      'courses' => CourseManager(controller),

      'sessions' => ScheduleManager(controller),
      'students' => StackList([
        for (final student in students)
          Panel(
            child: StackList([
              Text('${student.name} • ${student.id}'),
              Meter(db.status(student.id)!.progress / 100),
              TextButton(
                onPressed: () => reply(context, student.id),
                child: Text(t.reply),
              ),
            ]),
          ),
      ]),
      'grading' =>
        db.assignments.isEmpty
            ? Text(t.noItems)
            : Tiles([for (final w in db.assignments) work(w)]),
      'messages' => StackList([
        for (final m in db.messages.reversed)
          Panel(
            child: StackList([
              Text(
                '${m.outgoing ? t.teacher : t.student} • ${studentName(m.student)}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(context.label(m.body)),
              if (!m.outgoing)
                OutlinedButton.icon(
                  onPressed: () => reply(context, m.student),
                  icon: const Icon(Icons.reply),
                  label: Text(t.reply),
                ),
            ]),
          ),
      ]),
      'ratings' => StackList([
        for (final r in ratings.reversed)
          Panel(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.star_rounded, color: gold),
              title: Text('${r.score.toStringAsFixed(1)} / 5'),
              subtitle: Text(context.label(r.body)),
            ),
          ),
      ]),
      'earnings' => StackList([
        Stats([(Icons.wallet_outlined, t.total, money(total))]),
        Section(t.courseIncome),
        for (final row in earnings.entries)
          Panel(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                context.label(
                  db.courses
                      .firstWhere((r) => r.course.id == row.key)
                      .course
                      .title,
                ),
              ),
              subtitle: Text(money(row.value)),
            ),
          ),
      ]),
      _ => StackList([
        Stats([
          (Icons.groups_outlined, t.students, '${db.studentCount}'),
          (Icons.menu_book, t.courses, '${db.courseCount}'),
          (Icons.star_outline, t.ratingsReceived, average),
          (Icons.wallet_outlined, t.teacherPay, money(total)),
        ]),
        Section(t.pendingWork),
        if (pending.isEmpty)
          Text(t.noItems)
        else
          Tiles([for (final w in pending.take(3)) work(w)]),
      ]),
    };
  }
}
