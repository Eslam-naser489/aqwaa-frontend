import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../domain/catalog.dart';
import '../domain/progress.dart';
import 'common.dart';
import 'controller.dart';
import '../../content/presentation/attachments.dart';
import '../../content/domain/media.dart';
import 'quiz.dart';

class LessonPage extends StatefulWidget {
  final Course course;
  final Lesson lesson;
  final LearningController controller;
  const LessonPage(this.course, this.lesson, this.controller, {super.key});
  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  int tab = 0;
  bool picking = false;
  String? notes;
  Lesson get lesson => widget.lesson;
  Course get course => widget.course;
  LearningController get controller => widget.controller;
  @override
  void initState() {
    super.initState();
    readNotes();
  }

  Future<void> readNotes() async {
    if (lesson.custom) {
      notes = lesson.summary.first;
      return;
    }
    try {
      final text = await rootBundle.loadString(
        'assets/lessons/${lesson.id}.txt',
      );
      if (mounted) setState(() => notes = text);
    } catch (_) {
      if (mounted) setState(() => notes = '');
    }
  }

  Future<void> fileAction(bool save) async {
    setState(() => picking = true);
    try {
      if (save) {
        await FilePicker.saveFile(
          fileName: '${lesson.id}.txt',
          bytes: utf8.encode(notes!),
          mimeType: 'text/plain',
        );
      } else {
        final file = await FilePicker.pickFile();
        if (file != null && mounted) {
          await controller.apply(Submit(course, lesson, file.name));
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.t.fileError)));
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final p = controller.data!.progress;
    final done = p.done.containsKey(lesson.id);
    final file = p.submissions[lesson.id];
    final next = course.lessons.elementAtOrNull(
      course.lessons.indexOf(lesson) + 1,
    );
    final labels = [t.summary, t.attachment, t.quiz, t.assignment];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Section(context.label(lesson.title)),
        LessonVideo(lesson),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (int i = 0; i < 4; i++)
              ChoiceChip(
                showCheckmark: false,
                label: Text(labels[i]),
                selected: tab == i,
                onSelected: (_) => setState(() => tab = i),
              ),
          ],
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (tab == 0)
                Text(
                  context.label(lesson.summary),
                  style: const TextStyle(fontSize: 17, height: 1.8),
                ),
              if (tab == 0 || tab == 1)
                for (final m in lesson.media)
                  if (m.kind != MediaKind.video &&
                      (tab == 1 || m.kind == MediaKind.image))
                    AttachmentView(m, key: ValueKey(m.id)),
              if (tab == 1 &&
                  (!lesson.custom || lesson.summary.first.isNotEmpty)) ...[
                if (notes == null)
                  const LinearProgressIndicator()
                else if (notes!.isEmpty)
                  TextButton(onPressed: readNotes, child: Text(t.retry))
                else ...[
                  SelectableText(notes!),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: picking ? null : () => fileAction(true),
                    icon: const Icon(Icons.download),
                    label: Text(t.download),
                  ),
                ],
              ],
              if (tab == 1 &&
                  lesson.custom &&
                  lesson.summary.first.isEmpty &&
                  !lesson.media.any((m) => m.kind != MediaKind.video))
                Text(t.noItems),
              if (lesson.questions.isEmpty && tab == 2) Text(t.noItems),
              if (lesson.questions.isNotEmpty)
                Offstage(
                  offstage: tab != 2,
                  child: LessonQuiz(
                    lesson,
                    (score) => controller.apply(Grade(course, lesson, score)),
                    () => context.go('/student/progress'),
                  ),
                ),
              if (tab == 3) ...[
                Text(lesson.task ?? t.task),
                Text(t.demoFile),
                if (file != null) Text('${t.received} • $file'),
                OutlinedButton.icon(
                  onPressed: picking || controller.busy
                      ? null
                      : () => fileAction(false),
                  icon: const Icon(Icons.upload_file),
                  label: Text(t.pick),
                ),
              ],
            ],
          ),
        ),
        FilledButton.icon(
          onPressed: done || controller.busy
              ? null
              : () async {
                  if (await controller.apply(Complete(course, lesson)) &&
                      mounted &&
                      tab == 0) {
                    setState(() => tab = 2);
                  }
                },
          icon: const Icon(Icons.check_circle_outline),
          label: Text(done ? t.done : t.markDone),
        ),
        if (next != null)
          OutlinedButton(
            onPressed: () => context.replace(lessonUrl(course, next)),
            child: Text(t.nextLesson),
          )
        else
          OutlinedButton(
            onPressed: () => context.go('/student/progress'),
            child: Text(t.report),
          ),
      ],
    );
  }
}
