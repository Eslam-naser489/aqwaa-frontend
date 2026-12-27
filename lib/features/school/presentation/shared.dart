import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../learning/presentation/common.dart';
import '../providers.dart';
import '../domain/repository.dart';

typedef Command = bool Function(SchoolRepository);

extension DeskFeedback on BuildContext {
  bool commit(DeskController controller, Command run, {String? error}) {
    final ok = controller.execute(run);
    final messenger = ScaffoldMessenger.of(this);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok ? t.saved : error ?? t.invalidInput),
        duration: const Duration(seconds: 2),
      ),
    );
    return ok;
  }

  String planName(String? plan) => switch (plan) {
    'basic' => t.basicPlan,
    'premium' => t.premiumPlan,
    'career' => t.careerPlan,
    _ => t.noPlan,
  };
}

class Stats extends StatelessWidget {
  final List<(IconData, String, String)> items;
  const Stats(this.items, {super.key});
  @override
  Widget build(BuildContext context) => Tiles([
    for (final item in items)
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Icon(item.$1, color: gold, size: 27),
            Text(item.$2, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(
              item.$3,
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
  ], minWidth: 144);
}

class StackList extends StatelessWidget {
  final List<Widget> children;
  const StackList(this.children, {super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: children.isEmpty ? [Text(context.t.noItems)] : children,
  );
}

class Field extends StatelessWidget {
  final String label, initial;
  final ValueChanged<String> change;
  final TextInputType? type;
  final int lines;
  const Field(
    this.label,
    this.change, {
    super.key,
    this.initial = '',
    this.type,
    this.lines = 1,
  });
  @override
  Widget build(BuildContext context) => TextFormField(
    initialValue: initial,
    onChanged: change,
    keyboardType: type,
    maxLines: lines,
    decoration: InputDecoration(labelText: label),
  );
}

class Select<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<T> items;
  final String Function(T) title;
  final ValueChanged<T> change;
  const Select(
    this.label,
    this.value,
    this.items,
    this.title,
    this.change, {
    super.key,
  });
  @override
  Widget build(BuildContext context) => InputDecorator(
    decoration: InputDecoration(labelText: label),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        isExpanded: true,
        isDense: true,
        value: value,
        items: [
          for (final item in items)
            DropdownMenuItem(
              value: item,
              child: Text(title(item), overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (item) {
          if (item != null) change(item);
        },
      ),
    ),
  );
}

Future<void> editor(
  BuildContext context,
  String title,
  List<Widget> Function(StateSetter refresh) fields,
  bool Function() save, {
  String? error,
}) async {
  bool invalid = false;
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, refresh) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: SizedBox(
          width: 440,
          child: StackList([
            ...fields(refresh),
            if (invalid)
              Text(
                error ?? context.t.invalidInput,
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
          ]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.t.cancel),
          ),
          TextButton(
            onPressed: () {
              if (save()) {
                Navigator.pop(ctx, true);
              } else {
                refresh(() => invalid = true);
              }
            },
            child: Text(context.t.saveChanges),
          ),
        ],
      ),
    ),
  );
  if (result == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.t.saved),
        duration: const Duration(seconds: 1),
      ),
    );
  }
}
