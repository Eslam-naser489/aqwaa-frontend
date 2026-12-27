import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../learning/domain/catalog.dart';
import '../../learning/presentation/common.dart';
import '../../school/providers.dart';
import '../../school/presentation/shared.dart';
import '../domain/exam.dart';
import 'questions.dart';
import 'results.dart';

class ExamManager extends StatefulWidget {
  final DeskController desk;
  const ExamManager(this.desk, {super.key});
  @override
  State<ExamManager> createState() => _ManagerState();
}

class _ManagerState extends State<ExamManager> {
  DeskController get desk => widget.desk;
  String? selected;
  String search = '';
  int page = 0;
  void compose(Course c, List<BankItem> bank, [Exam? old]) {
    final t = context.t;
    String title = old?.title ?? '',
        minutes = '${old?.minutes ?? 30}',
        pass = '${old?.pass ?? 60}',
        limit = '${old?.limit ?? 1}';
    final ids = {
      for (final i in old?.items ?? <BankItem>[])
        if (bank.any((b) => b.id == i.id)) i.id,
    };
    editor(
      context,
      old == null ? t.examNew : t.editItem,
      (refresh) => [
        Field(t.examTitle, (v) => title = v, initial: title),
        Field(
          t.examTime,
          (v) => minutes = v,
          initial: minutes,
          type: TextInputType.number,
        ),
        Field(
          t.examPass,
          (v) => pass = v,
          initial: pass,
          type: TextInputType.number,
        ),
        Field(
          t.examLimit,
          (v) => limit = v,
          initial: limit,
          type: TextInputType.number,
        ),
        Text(t.examHint),
        Section(t.examSelect),
        Text(t.examSnapshot),
        for (final item in bank)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(item.question.prompt),
            subtitle: Text(kindLabel(t, item.question.kind)),
            value: ids.contains(item.id),
            onChanged: (v) => refresh(() {
              if (v == true) {
                ids.add(item.id);
              } else {
                ids.remove(item.id);
              }
            }),
          ),
      ],
      () => desk.execute(
        (r) => r.saveExam(
          c.id,
          old?.id,
          title,
          int.tryParse(minutes) ?? 0,
          int.tryParse(pass) ?? 0,
          int.tryParse(limit) ?? 0,
          ids.toList(),
        ),
      ),
      error: t.examHint,
    );
  }

  void preview(Exam e) {
    final t = context.t;
    previewPage(context, t.previewItem, [
      Section(e.title),
      Text(examInfo(context, e)),
      Text(t.examTimeHint),
      for (final i in e.items) AnswerField(i.question),
    ]);
  }

  Widget examCard(Course c, Exam e, List<BankItem> bank) {
    final t = context.t;
    final draft = e.state == ExamState.draft, open = e.state == ExamState.open;
    return Panel(
      child: StackList([
        Text(e.title, style: Theme.of(context).textTheme.titleLarge),
        Text(
          draft
              ? t.draft
              : open
              ? t.published
              : t.closedExam,
        ),
        Text(examInfo(context, e)),
        if (!draft) Text(t.examLocked),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            OutlinedButton.icon(
              onPressed: () => preview(e),
              icon: const Icon(Icons.visibility_outlined),
              label: Text(t.previewItem),
            ),
            if (draft) ...[
              OutlinedButton(
                onPressed: bank.isEmpty ? null : () => compose(c, bank, e),
                child: Text(t.editItem),
              ),
              IconButton(
                tooltip: t.removeItem,
                onPressed: () async {
                  if (await confirmRemoval(context, e.title) && mounted) {
                    context.commit(desk, (r) => r.deleteDraft(e.id));
                  }
                },
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ],
        ),
        FilledButton(
          onPressed: () => context.commit(
            desk,
            (r) => r.publishExam(e.id, !open),
            error: t.publishCourseFirst,
          ),
          child: Text(
            draft
                ? t.publishItem
                : open
                ? t.closeExam
                : t.reopenExam,
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final courses = desk.repo.courses.map((r) => r.course).toList();
    if (courses.isEmpty) return Text(t.noCourse);
    final key =
        selected ?? GoRouterState.of(context).uri.queryParameters['course'];
    final course =
        courses.where((c) => c.id == key).firstOrNull ?? courses.first;
    final bank = desk.repo.bank.where((b) => b.course == course.id).toList();
    final exams = desk.repo.exams.where((e) => e.course == course.id);
    final attempts = desk.repo.attempts.where(
      (a) => a.exam.course == course.id,
    );
    final labels = [t.examHub, t.questionBank, t.examResults];
    final filtered = bank.where(
      (b) =>
          b.question.prompt.toLowerCase().contains(search.trim().toLowerCase()),
    );
    return StackList([
      Select<Course>(
        t.courseLabel,
        course,
        courses,
        (v) => '${context.label(v.title)} • ${v.teacher}',
        (v) => setState(() {
          selected = v.id;
          search = '';
        }),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          for (final (i, title) in labels.indexed)
            ChoiceChip(
              label: Text(title),
              selected: page == i,
              showCheckmark: false,
              onSelected: (_) => setState(() {
                page = i;
                search = '';
              }),
            ),
        ],
      ),
      if (page == 0) ...[
        if (bank.isEmpty)
          Panel(
            dark: true,
            child: StackList([
              const Icon(Icons.library_books_outlined, size: 40, color: gold),
              Text(
                t.bankEmpty,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
              FilledButton(
                onPressed: () => setState(() => page = 1),
                child: Text(t.questionBank),
              ),
            ]),
          )
        else
          FilledButton.icon(
            onPressed: () => compose(course, bank),
            icon: const Icon(Icons.add),
            label: Text(t.examNew),
          ),
        for (final e in exams) examCard(course, e, bank),
      ] else if (page == 1) ...[
        FilledButton.icon(
          onPressed: () => questionEditor(
            context,
            (q) => desk.execute((r) => r.saveItem(course.id, null, q)),
          ),
          icon: const Icon(Icons.add),
          label: Text(t.bankAdd),
        ),
        TextField(
          key: ValueKey(course.id),
          onChanged: (v) => setState(() => search = v),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            labelText: t.bankSearch,
          ),
        ),
        if (filtered.isEmpty) Text(t.noItems),
        for (final item in filtered)
          Panel(
            child: QuestionTile(
              item.question,
              () => questionEditor(
                context,
                (q) => desk.execute((r) => r.saveItem(course.id, item.id, q)),
                old: item.question,
              ),
              () => context.commit(desk, (r) => r.removeItem(item.id)),
            ),
          ),
      ] else ...[
        if (attempts.isEmpty) Text(t.noItems),
        for (final a in attempts.toList().reversed) ResultCard(a, desk: desk),
      ],
    ]);
  }
}
