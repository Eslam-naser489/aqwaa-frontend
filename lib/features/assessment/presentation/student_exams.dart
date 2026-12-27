import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../auth/domain/auth.dart';
import '../../learning/domain/catalog.dart';
import '../../learning/presentation/common.dart';
import '../../school/providers.dart';
import '../../school/presentation/shared.dart';
import '../domain/exam.dart';
import 'questions.dart';
import 'results.dart';

class StudentExams extends ConsumerStatefulWidget {
  final Account user;
  final Catalog catalog;
  final String? course;
  const StudentExams(this.user, this.catalog, this.course, {super.key});
  @override
  ConsumerState<StudentExams> createState() => _StudentExamsState();
}

class _StudentExamsState extends ConsumerState<StudentExams> {
  String? active;
  Timer? ticker;
  @override
  void dispose() {
    ticker?.cancel();
    super.dispose();
  }

  void start(DeskController desk, Exam exam) {
    final a = desk.repo.startExam(exam.id);
    if (a == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.t.examDone)));
      return;
    }
    ticker?.cancel();
    ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || a.finished(DateTime.now())) {
        timer.cancel();
        if (mounted) setState(() => active = null);
      } else {
        setState(() {});
      }
    });
    setState(() => active = a.id);
  }

  Future<void> submit(DeskController desk, Sitting a) async {
    final t = context.t;
    if (a.exam.items.any((i) => a.answer(i.id).trim().isEmpty)) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(t.examOmitted),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(t.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t.examFinish),
            ),
          ],
        ),
      );
      if (!mounted || ok != true) return;
    }
    desk.repo.finishExam(a.id);
    ticker?.cancel();
    setState(() => active = null);
  }

  Widget paper(DeskController desk, Sitting a) {
    final t = context.t;
    final left = a.deadline
        .difference(DateTime.now())
        .inSeconds
        .clamp(0, 21600);
    return StackList([
      Panel(
        dark: true,
        child: Column(
          children: [
            Text(
              a.exam.title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 19,
              ),
            ),
            Text(
              '${t.examClock}  ${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}',
              style: const TextStyle(
                color: gold,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
      for (final item in a.exam.items)
        AnswerField(
          item.question,
          key: ValueKey('${a.id}-${item.id}'),
          value: a.answer(item.id),
          onChanged: (v) {
            if (desk.repo.respond(a.id, item.id, v)) {
              if (item.question.kind != QuestionKind.essay) setState(() {});
            } else {
              setState(() => active = null);
            }
          },
        ),
      FilledButton(onPressed: () => submit(desk, a), child: Text(t.examFinish)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final desk = ref.watch(deskProvider(widget.user));
    final attempts = desk.repo.attempts;
    final now = DateTime.now();
    final current = attempts
        .where((a) => a.id == active && !a.finished(now))
        .firstOrNull;
    if (current != null) return paper(desk, current);
    final exams = desk.repo.exams
        .where((e) => widget.course == null || widget.course == e.course)
        .where(
          (e) =>
              e.state == ExamState.open ||
              attempts.any((a) => a.exam.id == e.id),
        );
    return StackList([
      Section(t.examHub),
      if (desk.repo.storageFailed) Text(t.storageWarning),
      if (exams.isEmpty) Text(t.examEmpty),
      for (final exam in exams)
        Builder(
          builder: (context) {
            final history = attempts
                .where((a) => a.exam.id == exam.id)
                .toList();
            final resume = history.any((a) => !a.finished(now));
            final closed = exam.state == ExamState.closed;
            return Panel(
              child: StackList([
                Text(context.label(widget.catalog.find(exam.course)!.title)),
                Text(exam.title, style: Theme.of(context).textTheme.titleLarge),
                Text(examInfo(context, exam)),
                Text('${t.examLimit} • ${history.length} / ${exam.limit}'),
                if (resume || (!closed && history.length < exam.limit)) ...[
                  Text(t.examTimeHint),
                  FilledButton(
                    onPressed: () => start(desk, exam),
                    child: Text(resume ? t.examResume : t.examStart),
                  ),
                ] else
                  Text(closed ? t.closedExam : t.examDone),
                for (final a in history.reversed)
                  if (a.finished(now)) ResultCard(a),
              ]),
            );
          },
        ),
    ]);
  }
}
