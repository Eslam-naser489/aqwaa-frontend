import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../l10n/strings.dart';
import '../../auth/domain/auth.dart';
import '../domain/catalog.dart';
import '../domain/progress.dart';

extension LearningContext on BuildContext {
  Strings get t => Strings.of(this);
  String label(Label pair) =>
      pair[Localizations.localeOf(this).languageCode == 'ar' ? 0 : 1];
  String track(Track value) =>
      [t.school, t.coding, t.languages, t.career][value.index];
  String stage(Stage value) =>
      [t.primary, t.middle, t.secondary, t.university, t.graduate][value.index];
}

const symbols = [
  Icons.auto_stories_outlined,
  Icons.code_rounded,
  Icons.translate_rounded,
  Icons.work_outline_rounded,
];
String courseUrl(Course c) => '/student/course/${c.id}';
String lessonUrl(Course c, Lesson l) => '${courseUrl(c)}/${l.id}';

class Panel extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool dark;
  const Panel({super.key, required this.child, this.onTap, this.dark = false});
  @override
  Widget build(BuildContext context) => Material(
    color: dark ? navy : Theme.of(context).colorScheme.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(
        color: dark
            ? ink
            : Theme.of(context).dividerColor.withValues(alpha: .14),
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      excludeFromSemantics: onTap == null,
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(18), child: child),
    ),
  );
}

class Section extends StatelessWidget {
  final String text;
  final VoidCallback? more;
  const Section(this.text, {super.key, this.more});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
      ),
      if (more != null)
        TextButton(onPressed: more, child: Text(context.t.viewAll)),
    ],
  );
}

class CourseCard extends StatelessWidget {
  final Course course;
  final Progress progress;
  const CourseCard(this.course, this.progress, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = course;
    return Panel(
      onTap: () => context.push(courseUrl(c)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: navy,
                foregroundColor: gold,
                child: Icon(symbols[c.track.index]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.label(c.title),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
          Wrap(
            spacing: 10,
            children: [
              Text(c.teacher),
              Text('★ ${c.rating.toStringAsFixed(1)}'),
              Text('${c.price} ${t.currency}'),
            ],
          ),
          if (progress.enrolled.contains(c.id)) Meter(progress.fraction(c)),
        ],
      ),
    );
  }
}

class Meter extends StatelessWidget {
  final double value;
  const Meter(this.value, {super.key});
  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      Expanded(
        child: LinearProgressIndicator(
          value: value,
          minHeight: 7,
          color: gold,
          backgroundColor: gold.withValues(alpha: .2),
          borderRadius: BorderRadius.circular(6),
        ),
      ),
      Text(
        '${(value * 100).round()}%',
        style: const TextStyle(color: gold, fontWeight: FontWeight.bold),
      ),
    ],
  );
}

class Tiles extends StatelessWidget {
  final List<Widget> children;
  final double minWidth;
  const Tiles(this.children, {super.key, this.minWidth = 310});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      final count = ((box.maxWidth + 12) / (minWidth + 12)).floor().clamp(1, 4);
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final child in children)
            SizedBox(
              width: (box.maxWidth - 12 * (count - 1)) / count,
              child: child,
            ),
        ],
      );
    },
  );
}
