import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../l10n/strings.dart';
import '../../learning/domain/catalog.dart';
import '../../learning/presentation/common.dart';
import '../../school/presentation/shared.dart';

String kindLabel(Strings t, QuestionKind kind) => switch (kind) {
  QuestionKind.choice => t.kindChoice,
  QuestionKind.binary => t.kindBinary,
  QuestionKind.essay => t.kindEssay,
};
String optionText(Strings t, Question q, int i) => q.kind == QuestionKind.binary
    ? (i == 0 ? t.yesTrue : t.noFalse)
    : q.options[i];

Future<bool> confirmRemoval(BuildContext context, String title) async {
  final t = context.t;
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(t.confirmRemove),
          content: Text(title),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(t.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t.removeItem),
            ),
          ],
        ),
      ) ??
      false;
}

Future<void> questionEditor(
  BuildContext context,
  bool Function(Question) save, {
  Question? old,
  bool essays = true,
}) {
  final t = context.t;
  var prompt = old?.prompt ?? '';
  var kind = old?.kind ?? QuestionKind.choice;
  var correct = old?.correct ?? 0;
  final options = old?.kind == QuestionKind.choice
      ? old!.options.toList()
      : List.filled(4, '', growable: true);
  return editor(
    context,
    old == null ? t.bankAdd : t.editItem,
    (refresh) => [
      Select<QuestionKind>(
        t.kindLabel,
        kind,
        [
          QuestionKind.choice,
          QuestionKind.binary,
          if (essays) QuestionKind.essay,
        ],
        (v) => kindLabel(t, v),
        (v) => refresh(() {
          kind = v;
          correct = 0;
        }),
      ),
      Field(t.question, (v) => prompt = v, initial: prompt, lines: 3),
      if (kind == QuestionKind.choice)
        for (int i = 0; i < options.length; i++)
          Field(
            '${t.optionLabel} ${i + 1}',
            (v) => options[i] = v,
            initial: options[i],
            key: ValueKey(i),
          ),
      if (kind != QuestionKind.essay)
        Select<int>(
          t.correctOption,
          correct,
          [
            for (
              var i = 0;
              i < (kind == QuestionKind.binary ? 2 : options.length);
              i++
            )
              i,
          ],
          (i) => kind == QuestionKind.binary
              ? (i == 0 ? t.yesTrue : t.noFalse)
              : '${t.optionLabel} ${i + 1}',
          (i) => refresh(() => correct = i),
        ),
    ],
    () {
      final q = Question(kind, prompt.trim(), switch (kind) {
        QuestionKind.choice => options.map((v) => v.trim()).toList(),
        QuestionKind.binary => ['true', 'false'],
        QuestionKind.essay => [],
      }, kind == QuestionKind.essay ? -1 : correct);
      return q.valid && save(q);
    },
  );
}

class QuestionTile extends StatelessWidget {
  final Question question;
  final VoidCallback edit, remove;
  const QuestionTile(this.question, this.edit, this.remove, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(question.prompt),
      subtitle: Text(
        [
          kindLabel(t, question.kind),
          if (question.kind != QuestionKind.essay)
            '${t.correctOption} • ${optionText(t, question, question.correct)}',
        ].join('   '),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: edit,
            tooltip: t.editItem,
            icon: const Icon(Icons.edit_outlined, color: gold),
          ),
          IconButton(
            onPressed: () async {
              if (await confirmRemoval(context, question.prompt) &&
                  context.mounted) {
                remove();
              }
            },
            tooltip: t.removeItem,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}

Future<void> previewPage(
  BuildContext context,
  String title,
  List<Widget> children,
) => showDialog<void>(
  context: context,
  builder: (ctx) => Dialog.fullscreen(
    child: Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        title: Text(title),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [StackList(children)],
            ),
          ),
        ),
      ),
    ),
  ),
);

class AnswerField extends StatelessWidget {
  final Question question;
  final String value;
  final ValueChanged<String>? onChanged;
  const AnswerField(
    this.question, {
    this.value = '',
    this.onChanged,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Panel(
      child: StackList([
        Text(question.prompt, style: Theme.of(context).textTheme.titleMedium),
        if (question.kind == QuestionKind.essay)
          TextFormField(
            initialValue: value,
            maxLines: 4,
            maxLength: 5000,
            onChanged: onChanged,
            readOnly: onChanged == null,
            decoration: InputDecoration(hintText: t.examWritten),
          )
        else
          for (final i in question.options.asMap().keys)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                value == '$i'
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: gold,
              ),
              title: Text(optionText(t, question, i)),
              onTap: onChanged == null ? null : () => onChanged!('$i'),
            ),
      ]),
    );
  }
}
