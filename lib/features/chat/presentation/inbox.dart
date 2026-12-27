import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../campus.dart';
import '../../learning/domain/catalog.dart';
import '../../learning/presentation/common.dart';

class Inbox extends StatefulWidget {
  final Campus campus;
  final Catalog catalog;
  const Inbox(this.campus, this.catalog, {super.key});
  @override
  State<Inbox> createState() => _InboxState();
}

class _InboxState extends State<Inbox> {
  bool group = false;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final repo = widget.campus.faculty;
    final people = [...repo.teachers]
      ..sort(
        (a, b) => (a.id == repo.selected ? 0 : 1).compareTo(
          b.id == repo.selected ? 0 : 1,
        ),
      );
    final rooms = group
        ? [
            for (final c in widget.catalog.courses)
              ('group-${c.id}', context.label(c.title), c.teacher),
          ]
        : [
            for (final p in people)
              (
                'direct-${p.id}',
                p.name,
                p.id == repo.selected
                    ? t.chosen
                    : context.track(p.courses.first.track),
              ),
          ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Section(t.chat),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text(t.privateChat),
              selected: !group,
              onSelected: (_) => setState(() => group = false),
            ),
            ChoiceChip(
              label: Text(t.groups),
              selected: group,
              onSelected: (_) => setState(() => group = true),
            ),
          ],
        ),
        Tiles([
          for (final room in rooms)
            Panel(
              onTap: () => context.push('/student/chat/${room.$1}'),
              child: Row(
                spacing: 12,
                children: [
                  CircleAvatar(
                    backgroundColor: navy,
                    foregroundColor: gold,
                    child: Icon(
                      group ? Icons.groups_outlined : Icons.person_outline,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          room.$2,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Text(room.$3),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
        ]),
      ],
    );
  }
}
