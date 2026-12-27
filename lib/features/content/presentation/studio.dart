import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../assessment/presentation/questions.dart';
import '../../auth/domain/auth.dart';
import '../../learning/domain/catalog.dart';
import '../../learning/presentation/common.dart';
import '../../school/providers.dart';
import '../../school/presentation/shared.dart';
import '../domain/media.dart';
import 'attachments.dart';
import 'editor.dart';

class Studio extends StatefulWidget {
  final DeskController controller;
  const Studio(this.controller, {super.key});
  @override
  State<Studio> createState() => _StudioState();
}

class _StudioState extends State<Studio> {
  String? selected;
  DeskController get desk => widget.controller;
  void edit(Course c, [Lesson? l]) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => LessonEditor(c, desk, lesson: l)),
    );
  }

  Future<void> task(Course c, Lesson l) {
    final t = context.t;
    String text = l.task ?? '';
    return editor(
      context,
      t.newTask,
      (_) => [Field(t.assignment, (v) => text = v, initial: text, lines: 4)],
      () => desk.execute((r) => r.assign(c.id, l.id, text)),
    );
  }

  void preview(Lesson l) {
    final t = context.t;
    previewPage(context, t.previewItem, [
      Section(context.label(l.title)),
      LessonVideo(l),
      SelectableText(context.label(l.summary)),
      for (final m in l.media)
        if (m.kind != MediaKind.video) AttachmentView(m, key: ValueKey(m.id)),
      if (l.task != null) Text(l.task!),
      if (l.questions.isNotEmpty) Section(t.quiz),
      for (final q in l.questions) AnswerField(q),
    ]);
  }

  Widget card(Course c, Lesson l) {
    final t = context.t;
    final bank = desk.repo.bank.where(
      (b) => b.question.kind != QuestionKind.essay && b.course == c.id,
    );
    return Panel(
      child: StackList([
        Text(
          context.label(l.title),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(
          '${l.visible ? t.published : t.draft}   •   ${t.quizQuestions} ${l.questions.length}',
        ),
        if (l.videoName != null) Text(l.videoName!),
        if (l.task != null) Text(l.task!),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            OutlinedButton.icon(
              onPressed: () => edit(c, l),
              icon: const Icon(Icons.edit_outlined),
              label: Text(t.lessonEdit),
            ),
            OutlinedButton.icon(
              onPressed: () => preview(l),
              icon: const Icon(Icons.visibility_outlined),
              label: Text(t.previewItem),
            ),
            OutlinedButton(onPressed: () => task(c, l), child: Text(t.newTask)),
            OutlinedButton(
              onPressed: () => context.commit(
                desk,
                (db) => db.publishLesson(c.id, l.id, !l.visible),
                error: t.lastPublished,
              ),
              child: Text(l.visible ? t.lessonWithdraw : t.publishItem),
            ),
          ],
        ),
        ExpansionTile(
          key: PageStorageKey('lesson-quiz-${l.id}'),
          tilePadding: EdgeInsets.zero,
          title: Text(t.quizQuestions),
          children: [
            Text(t.quickHint),
            for (final (i, q) in l.questions.indexed)
              QuestionTile(
                q,
                () => questionEditor(
                  context,
                  (v) =>
                      desk.execute((r) => r.changeQuestion(c.id, l.id, i, v)),
                  old: q,
                  essays: false,
                ),
                () => context.commit(
                  desk,
                  (r) => r.changeQuestion(c.id, l.id, i, null),
                ),
              ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: () => questionEditor(
                context,
                (q) => desk.execute((r) => r.addQuestion(c.id, l.id, q)),
                essays: false,
              ),
              child: Text(t.newQuiz),
            ),
            if (bank.isNotEmpty)
              PopupMenuButton<String>(
                tooltip: t.bankPick,
                onSelected: (id) => context.commit(
                  desk,
                  (r) => r.addQuestion(
                    c.id,
                    l.id,
                    bank.firstWhere((b) => b.id == id).question,
                  ),
                ),
                itemBuilder: (_) => [
                  for (final b in bank)
                    PopupMenuItem(value: b.id, child: Text(b.question.prompt)),
                ],
                child: Chip(label: Text(t.bankPick)),
              ),
          ],
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final admin = desk.repo.user.role == Role.admin;
    final courses = desk.repo.courses.map((r) => r.course).toList();
    if (courses.isEmpty) return Text(t.noCourse);
    final id =
        selected ?? GoRouterState.of(context).uri.queryParameters['course'];
    final c = courses.where((e) => e.id == id).firstOrNull ?? courses.first;
    return StackList([
      Text(admin ? t.adminStudio : t.ownStudio),
      Select<Course>(
        t.courseLabel,
        c,
        courses,
        (v) => '${context.label(v.title)} • ${v.teacher}',
        (v) => setState(() => selected = v.id),
      ),
      FilledButton.icon(
        onPressed: () => edit(c),
        icon: const Icon(Icons.add),
        label: Text(t.newLesson),
      ),
      OutlinedButton.icon(
        onPressed: () =>
            context.go('/${desk.repo.user.role.name}/exams?course=${c.id}'),
        icon: const Icon(Icons.quiz_outlined),
        label: Text(t.examHub),
      ),
      if (c.lessons.isEmpty) Text(t.noLesson),
      for (final l in c.lessons)
        KeyedSubtree(key: ValueKey(l.id), child: card(c, l)),
    ]);
  }
}
