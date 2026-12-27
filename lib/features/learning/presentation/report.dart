import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme.dart';
import '../domain/progress.dart';
import 'common.dart';

class Report extends StatelessWidget {
  final Dashboard data;
  const Report(this.data, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final p = data.progress;
    final now = DateTime.now();
    final counts = p.week(now);
    final stats = [
      (t.finished, '${data.completed}'),
      (t.completedLessons, '${p.done.length}'),
      (t.hours, data.hours.toStringAsFixed(3)),
      (t.average, p.scores.isEmpty ? '—' : '${p.average}%'),
      (t.quizzes, '${p.scores.length}'),
      (t.submitted, '${p.submissions.length}'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Section(t.report),
        if (data.enrolled.isEmpty) Text(t.noActivity),
        Panel(
          child: Center(
            child: SizedBox.square(
              dimension: 110,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: data.fraction,
                    color: gold,
                    backgroundColor: gold.withValues(alpha: .2),
                    strokeWidth: 9,
                  ),
                  Center(
                    child: Text(
                      '${(data.fraction * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Tiles([
          for (final stat in stats)
            Panel(
              child: Column(
                children: [
                  Text(
                    stat.$2,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(stat.$1, textAlign: TextAlign.center),
                ],
              ),
            ),
        ], minWidth: 135),
        Text(t.timeNote),
        Section(t.week),
        Panel(
          child: SizedBox(
            height: 190,
            child: BarChart(
              BarChartData(
                maxY: counts.reduce((a, b) => a > b ? a : b) + 1.0,
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                ),
                titlesData: FlTitlesData(
                  show: true,
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      interval: 1,
                    ),
                  ),
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      getTitlesWidget: (x, meta) => Text(
                        DateFormat('d/M').format(day(now, x.toInt() - 6)),
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                ),
                barGroups: [
                  for (final (i, count) in counts.indexed)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: count.toDouble(),
                          color: gold,
                          width: 16,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        Section(t.review),
        if (data.review.isEmpty) Text(t.noReview),
        for (final item in data.review)
          Panel(
            onTap: () => context.push(lessonUrl(item.course, item.lesson)),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.label(item.lesson.title)),
              subtitle: Text(context.label(item.course.title)),
              trailing: Text('${p.scores[item.lesson.id]}%'),
            ),
          ),
        FilledButton(
          onPressed: () => context.go('/student/courses'),
          child: Text(t.browse),
        ),
      ],
    );
  }
}
