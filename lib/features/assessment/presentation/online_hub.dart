import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../auth/domain/auth.dart';
import '../../content/data/content_api.dart';
import '../../learning/presentation/common.dart';
import '../domain/online.dart';
import '../data/assessment_api.dart';

part 'online_editor.dart';
part 'online_attempt.dart';

extension _Labels on BuildContext {
  String tr(String ar, String en) =>
      Localizations.localeOf(this).languageCode == 'ar' ? ar : en;
  String kind(String kind) => switch (kind) {
    'quiz' => tr('اختبار قصير', 'Quiz'),
    'assignment' => tr('واجب', 'Assignment'),
    _ => tr('امتحان', 'Exam'),
  };
  String problem(Object e) =>
      switch (e is DioException ? e.response?.statusCode : null) {
        400 => t.invalidInput,
        401 || 403 => t.notAllowed,
        404 => t.notFound,
        409 => tr(
          'تغيّرت المحاولة أو انتهى وقتها. حدّث الصفحة.',
          'The attempt changed or expired. Refresh.',
        ),
        _ => t.failure,
      };
  String date(DateTime value) =>
      '${MaterialLocalizations.of(this).formatShortDate(value)} • ${TimeOfDay.fromDateTime(value).format(this)}';
}

class OnlineHub extends StatefulWidget {
  final Dio api;
  final Role role;
  final String? course, lesson;
  final String page;
  const OnlineHub(
    this.api,
    this.role, {
    this.course,
    this.lesson,
    this.page = 'exams',
    super.key,
  });
  @override
  State<OnlineHub> createState() => _HubState();
}

class _HubState extends State<OnlineHub> {
  late final AssessmentRepository repo = AssessmentApi(widget.api);
  bool get staff => widget.role == Role.teacher || widget.role == Role.admin;
  bool get gradesOnly =>
      widget.role == Role.parent ||
      widget.page == 'grading' ||
      widget.page == 'grades';
  List<OnlineTask> tasks = [];
  List<Attempt> rows = [];
  bool busy = true;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final list = gradesOnly ? <OnlineTask>[] : await repo.tasks();
      final results = await repo.results();
      if (!mounted) return;
      setState(() {
        tasks = list
            .where(
              (t) =>
                  (widget.course == null || widget.course == t.courseId) &&
                  (widget.lesson == null || t.lessonId == widget.lesson),
            )
            .toList();
        rows = results
            .where(
              (r) =>
                  (widget.page != 'assignments' || r.kind == 'assignment') &&
                  (widget.course == null || tasks.any((t) => t.id == r.task)),
            )
            .toList();
        error = null;
        busy = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = context.problem(e);
          busy = false;
        });
      }
    }
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
      if (mounted) await load();
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = context.problem(e);
        });
      }
    }
  }

  Future<void> editor() async {
    final courses = await ContentApi(widget.api).courses();
    if (!mounted) return;
    if (courses.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.t.noCourse)));
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _Editor(repo, courses)),
    );
  }

  Future<void> attempt(String id, {bool review = false}) async {
    final data = review ? await repo.review(id) : await repo.start(id);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _AttemptPage(repo, data, review)),
    );
  }

  Future<void> preview(OnlineTask item) async {
    final questions = await repo.preview(item.id);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(item.title),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final q in questions)
              ListTile(
                title: Text(q['text']),
                subtitle: Text(
                  q['correct'] == null
                      ? c.tr('تصحيح يدوي', 'Manual grading')
                      : q['choices'][q['correct']],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(MaterialLocalizations.of(c).closeButtonLabel),
          ),
        ],
      ),
    );
  }

  Future<void> transition(OnlineTask item) async {
    if (item.state == 'open') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(
            c.tr('إنهاء كل المحاولات الجارية؟', 'Finish all active attempts?'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(MaterialLocalizations.of(c).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(c.tr('إغلاق نهائي', 'Close permanently')),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    await repo.change(item.id, item.state == 'draft' ? 'open' : 'closed');
  }

  Widget tile(OnlineTask t) {
    final history = rows.where((r) => r.task == t.id);
    final active = history.any((r) => !r.finished);
    final canStart = t.open && (active || history.length < t.maxAttempts);
    final status = t.state == 'draft'
        ? context.tr('مسودة', 'Draft')
        : t.open
        ? context.tr('متاح', 'Open')
        : context.tr('مغلق', 'Closed');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text('${context.kind(t.kind)} • ${t.course} • $status'),
            Text(t.title, style: Theme.of(context).textTheme.titleMedium),
            Text(
              [
                if (t.minutes > 0) '${t.minutes} ${context.tr('دقيقة', 'min')}',
                '${context.tr('النجاح', 'Pass')} ${t.pass}%',
                '${context.tr('المحاولات', 'Attempts')} ${staff ? '' : '${history.length}/'}${t.maxAttempts}',
                if (t.due != null) context.date(t.due!),
              ].join(' • '),
            ),
            if (staff)
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: busy ? null : () => run(() => preview(t)),
                    child: Text(context.tr('معاينة', 'Preview')),
                  ),
                  if (t.state != 'closed')
                    FilledButton(
                      onPressed: busy ? null : () => run(() => transition(t)),
                      child: Text(
                        t.state == 'draft'
                            ? context.tr('نشر', 'Publish')
                            : context.tr('إغلاق', 'Close'),
                      ),
                    ),
                ],
              )
            else if (canStart)
              FilledButton(
                onPressed: busy ? null : () => run(() => attempt(t.id)),
                child: Text(
                  active
                      ? context.tr('متابعة', 'Resume')
                      : context.tr('بدء المحاولة', 'Start attempt'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget result(Attempt r) {
    final score = !r.finished
        ? context.tr('قيد الحل', 'In progress')
        : r.grade == null
        ? context.tr('بانتظار التصحيح', 'Pending review')
        : '${r.grade}/100 • ${r.grade! >= r.pass ? context.tr('ناجح', 'Passed') : context.tr('دون حد النجاح', 'Below pass mark')}';
    return Card(
      child: ListTile(
        title: Text('${r.title} • ${r.course}'),
        subtitle: Text(
          '${r.student} • #${r.number}\n$score${r.feedback.isEmpty ? '' : '\n${r.feedback}'}',
        ),
        trailing: staff && r.finished
            ? IconButton(
                tooltip: context.tr('مراجعة وتصحيح', 'Review and grade'),
                icon: const Icon(Icons.rate_review_outlined),
                onPressed: busy
                    ? null
                    : () => run(() => attempt(r.id, review: true)),
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 10,
    children: [
      Row(
        children: [
          Expanded(
            child: Section(
              gradesOnly
                  ? (widget.page == 'assignments'
                        ? context.t.assignments
                        : context.t.grades)
                  : context.tr(
                      'الامتحانات والاختبارات والواجبات',
                      'Exams, quizzes and assignments',
                    ),
            ),
          ),
          IconButton(
            onPressed: busy ? null : () => run(() async {}),
            tooltip: context.t.retry,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      if (busy) const LinearProgressIndicator(color: gold),
      if (error != null)
        Text(
          error!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      if (staff && !gradesOnly)
        FilledButton.icon(
          onPressed: busy ? null : () => run(editor),
          icon: const Icon(Icons.add),
          label: Text(
            context.tr(
              'إنشاء امتحان أو اختبار أو واجب',
              'Create exam, quiz or assignment',
            ),
          ),
        ),
      if (!busy && error == null && tasks.isEmpty && !gradesOnly)
        Text(context.tr('لا توجد تقييمات متاحة حاليًا', 'No assessments yet')),
      for (final t in tasks) tile(t),
      if (!gradesOnly) Section(context.t.grades),
      if (!busy && error == null && rows.isEmpty)
        Text(context.tr('لا توجد محاولات بعد', 'No attempts yet')),
      for (final r in rows) result(r),
    ],
  );
}
