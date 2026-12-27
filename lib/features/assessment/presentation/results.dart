import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/theme.dart';
import '../../learning/domain/catalog.dart';
import '../../learning/presentation/common.dart';
import '../../school/presentation/shared.dart';
import '../../school/providers.dart';
import '../domain/exam.dart';
import 'questions.dart';

String examInfo(BuildContext context, Exam e) {
  final t = context.t;
  return '${e.items.length} ${t.question}   •   ${e.minutes} ${t.examMin}   •   ${t.examPass} ${e.pass}%   •   ${t.examLimit} ${e.limit}';
}

class ResultCard extends StatelessWidget {
  final Sitting attempt;
  final DeskController? desk;
  const ResultCard(this.attempt, {super.key, this.desk});
  void grade(BuildContext context) {
    final t = context.t;
    final scores = <String, int>{};
    editor(
      context,
      t.examReview,
      (_) => [
        Text(t.examReviewHint),
        for (final i in attempt.essays) ...[
          Text(i.question.prompt),
          SelectableText(attempt.answer(i.id)),
          Field(
            t.mark,
            (v) => scores[i.id] = int.tryParse(v) ?? -1,
            type: TextInputType.number,
          ),
        ],
      ],
      () => desk!.execute((r) => r.gradeEssays(attempt.id, scores)),
      error: t.invalidGrade,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final score = attempt.percent(DateTime.now());
    final passed = score != null && score >= attempt.exam.pass;
    return Panel(
      child: StackList([
        if (desk != null) ...[
          Text(
            '${attempt.name} • ${attempt.student}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(attempt.exam.title),
        ],
        Text(
          '${t.examNumber} ${attempt.id} • ${DateFormat.yMd(t.localeName).add_jm().format(attempt.deadline.toLocal().subtract(Duration(minutes: attempt.exam.minutes)))}',
        ),
        Row(
          spacing: 10,
          children: [
            Icon(
              score == null
                  ? Icons.pending_actions
                  : passed
                  ? Icons.check_circle_outline
                  : Icons.info_outline,
              color: gold,
            ),
            Expanded(
              child: Text(
                score == null
                    ? t.examWait
                    : '$score% • ${passed ? t.examPassed : t.examFailed}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
        if (desk != null) ...[
          ExpansionTile(
            key: PageStorageKey('review-${attempt.id}'),
            title: Text(t.previewItem),
            children: [
              for (final i in attempt.exam.items)
                ListTile(
                  title: Text(i.question.prompt),
                  subtitle: Text(
                    attempt.answer(i.id).trim().isEmpty
                        ? t.examNoAnswer
                        : i.question.kind == QuestionKind.essay
                        ? attempt.answer(i.id)
                        : optionText(
                            t,
                            i.question,
                            int.parse(attempt.answer(i.id)),
                          ),
                  ),
                ),
            ],
          ),
          if (score == null)
            FilledButton(
              onPressed: () => grade(context),
              child: Text(t.examReview),
            ),
        ],
      ]),
    );
  }
}
