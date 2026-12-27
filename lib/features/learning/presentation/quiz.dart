import 'package:flutter/material.dart';

import '../domain/catalog.dart';
import '../domain/quiz.dart';
import 'common.dart';

class LessonQuiz extends StatefulWidget {
  final Lesson lesson;
  final Future<bool> Function(int) save;
  final VoidCallback report;
  const LessonQuiz(this.lesson, this.save, this.report, {super.key});
  @override
  State<LessonQuiz> createState() => _LessonQuizState();
}

class _LessonQuizState extends State<LessonQuiz> {
  QuizAttempt? attempt;
  bool finished = false, saving = false;
  void start() => setState(() {
    attempt = QuizAttempt(widget.lesson.questions);
    finished = false;
  });
  Future<void> advance() async {
    final quiz = attempt!;
    if (!quiz.last) {
      setState(quiz.next);
      return;
    }
    setState(() => saving = true);
    final saved = await widget.save(quiz.percent);
    if (mounted) {
      setState(() {
        finished = saved;
        saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final quiz = attempt;
    if (quiz == null) {
      return FilledButton(onPressed: start, child: Text(t.beginQuiz));
    }
    if (finished) {
      return Column(
        spacing: 12,
        children: [
          Section(t.score),
          Text(
            '${quiz.percent}%',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          FilledButton(onPressed: start, child: Text(t.again)),
          TextButton(onPressed: widget.report, child: Text(t.report)),
        ],
      );
    }
    final q = quiz.question;
    final answered = quiz.answer != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text('${t.answer}   ${quiz.index + 1} / ${quiz.questions.length}'),
        Text(
          q.prompt,

          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        for (final (i, option) in q.options.indexed)
          ListTile(
            shape: RoundedRectangleBorder(
              side: BorderSide(color: Theme.of(context).dividerColor),
              borderRadius: BorderRadius.circular(12),
            ),
            title: Text(
              q.kind == QuestionKind.binary
                  ? (i == 0 ? t.yesTrue : t.noFalse)
                  : option,
            ),
            leading: Icon(
              answered && i == q.correct
                  ? Icons.check_circle
                  : quiz.answer == i
                  ? Icons.cancel
                  : Icons.radio_button_off,
            ),
            selected: answered && i == q.correct,
            onTap: answered ? null : () => setState(() => quiz.choose(i)),
          ),
        if (answered) ...[
          Text(quiz.answer == q.correct ? t.correct : t.incorrect),
          FilledButton(
            onPressed: saving ? null : advance,
            child: Text(quiz.last ? t.result : t.next),
          ),
        ],
      ],
    );
  }
}
