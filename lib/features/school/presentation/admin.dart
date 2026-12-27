import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;

import '../../../core/theme.dart';
import '../../auth/domain/auth.dart';
import '../../learning/presentation/common.dart';
import '../domain/models.dart';
import '../providers.dart';
import 'shared.dart';
import 'studio.dart';

String amount(int v) => NumberFormat('#,##0', 'en').format(v);

class AdminPage extends StatelessWidget {
  final DeskController controller;
  final String page;
  const AdminPage(this.controller, this.page, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final db = controller.repo;
    final students = db.people(Role.student);
    final pupils = [for (final student in students) db.status(student.id)!];
    final revenue = db.revenue;
    final stats = Stats([
      (Icons.people_outline, t.students, amount(db.studentCount)),
      (Icons.co_present_outlined, t.teachers, amount(db.teacherCount)),
      (Icons.auto_stories, t.courses, amount(db.courseCount)),
      (Icons.payments_outlined, t.income, amount(revenue.last)),
    ]);
    String mean(int? Function(Pupil) select) {
      final values = pupils.map(select).nonNulls.toList();
      return values.isEmpty
          ? '—'
          : '${(values.reduce((a, b) => a + b) / values.length).round()}%';
    }

    final risks = [
      for (final p in students)
        if (p.active &&
            (db.settings.low(db.status(p.id)!) ||
                db.settings.churn(db.status(p.id)!)))
          p,
    ];
    Widget alerts() => StackList([
      Section(t.risk),
      if (risks.isEmpty) Text(t.noItems),
      for (final student in risks)
        Panel(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.warning_amber_rounded, color: gold),
            title: Text(student.name),
            subtitle: Text(
              [
                if (db.settings.low(db.status(student.id)!))
                  '${t.lowAttendance} • ${db.status(student.id)!.attendance}%',
                if (db.settings.churn(db.status(student.id)!))
                  '${t.churn} • ${t.inactiveDays} ${db.status(student.id)!.inactive}',
              ].join('\n'),
            ),
          ),
        ),
    ]);
    final chart = IncomeChart(revenue);
    return switch (page) {
      'teachers' => Directory(controller, Role.teacher),
      'students' => Directory(controller, Role.student),
      'courses' => CourseManager(controller),
      'plans' => Subscriptions(controller),
      'settings' => PlatformSettings(controller),
      'reports' => StackList([
        Text(t.sampleScope),
        Stats([
          (
            Icons.event,
            t.attendance,
            mean((p) => p.trackedDays == 0 ? null : p.attendance),
          ),
          (Icons.insights, t.completion, mean((p) => p.progress)),
          (Icons.wallet, t.monthlyIncome, amount(revenue.last)),
        ]),
        alerts(),
      ]),
      'revenue' => StackList([
        chart,
        for (final (index, value) in revenue.indexed.toList().reversed)
          Panel(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(month(context, index, revenue.length)),
                Text('${amount(value)} ${t.currency}'),
              ],
            ),
          ),
      ]),
      _ => StackList([stats, Text(t.sampleScope), chart, alerts()]),
    };
  }
}

String month(BuildContext context, int index, int count) {
  final date = DateTime.now();
  return DateFormat.MMM(context.t.localeName)
      .format(DateTime(date.year, date.month + index - count + 1));
}

class IncomeChart extends StatelessWidget {
  final List<int> values;
  const IncomeChart(this.values, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Panel(
      child: StackList([
        Section(t.monthlyIncome),
        Text(
          '${amount(values.last)} ${t.currency}',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
        SizedBox(
          height: 208,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 14),
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: values.reduce((a, b) => a > b ? a : b) * 1.15,
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(drawVerticalLine: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  topTitles: const AxisTitles(),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      reservedSize: 30,
                      getTitlesWidget: (v, meta) => Text(
                        month(context, v.toInt(), values.length),
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      for (final (i, v) in values.indexed)
                        FlSpot(i.toDouble(), v.toDouble()),
                    ],
                    color: gold,
                    barWidth: 3,
                    isCurved: true,
                    preventCurveOverShooting: true,
                    belowBarData: BarAreaData(
                      show: true,
                      color: gold.withValues(alpha: .13),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class Directory extends StatefulWidget {
  final DeskController controller;
  final Role role;
  const Directory(this.controller, this.role, {super.key});
  @override
  State<Directory> createState() => _DirectoryState();
}

class _DirectoryState extends State<Directory> {
  String query = '';
  bool get teachers => widget.role == Role.teacher;
  Future<void> edit(Person? item) {
    final t = context.t;
    String name = item?.name ?? '', email = item?.email ?? '';
    return editor(
      context,
      item != null
          ? t.editItem
          : teachers
          ? t.newTeacher
          : t.newStudent,
      (_) => [
        Field(t.name, (v) => name = v, initial: name),
        if (item == null) ...[
          Field(t.email, (v) => email = v, type: TextInputType.emailAddress),
          Text(t.sampleOnly),
        ] else
          Text(item.email),
      ],
      () => widget.controller.execute(
        (db) => db.savePerson(widget.role, item?.id, name, email),
      ),
      error: t.nameTaken,
    );
  }

  Future<void> remove(Person item) async {
    final t = context.t;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.confirmRemove),
        content: Text('${item.name} • ${item.id}'),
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
    );
    if (mounted && confirm == true) {
      context.commit(widget.controller, (db) => db.remove(item.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final controller = widget.controller;
    final list = controller.repo
        .people(widget.role)
        .where(
          (p) => '${p.id} ${p.name} ${p.email}'.toLowerCase().contains(
            query.trim().toLowerCase(),
          ),
        );
    return StackList([
      FilledButton.icon(
        onPressed: () => edit(null),
        icon: const Icon(Icons.person_add_alt),
        label: Text(teachers ? t.newTeacher : t.newStudent),
      ),
      Field(t.directory, (v) => setState(() => query = v)),
      if (list.isEmpty) Text(t.noItems),
      Tiles([
        for (final p in list)
          Panel(
            child: StackList([
              Text(
                '${p.name} • ${p.id}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(p.email, textDirection: TextDirection.ltr),
              Text(switch (p.access) {
                Access.active => t.enabled,
                Access.suspended => t.paused,
                Access.pending => t.pendingApproval,
              }),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(onPressed: () => edit(p), child: Text(t.editItem)),
                  OutlinedButton(
                    onPressed: () => context.commit(
                      controller,
                      (db) => db.setAccess(
                        p.id,
                        p.active ? Access.suspended : Access.active,
                      ),
                    ),
                    child: Text(
                      p.active
                          ? t.suspend
                          : p.access == Access.pending
                          ? t.approve
                          : t.restore,
                    ),
                  ),
                  IconButton(
                    tooltip: t.removeItem,
                    onPressed: () => remove(p),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ]),
          ),
      ]),
    ]);
  }
}

class Subscriptions extends StatelessWidget {
  final DeskController controller;
  const Subscriptions(this.controller, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final db = controller.repo;
    return StackList([
      Section(t.planPrices),
      Tiles([
        for (final plan in db.plans)
          Panel(
            child: StackList([
              Text(context.planName(plan.id)),
              Text(
                '${plan.price} ${t.currency}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              OutlinedButton(
                onPressed: () {
                  String value = plan.price.toString();
                  editor(
                    context,
                    t.planPrices,
                    (_) => [
                      Field(
                        t.coursePrice,
                        (v) => value = v,
                        initial: value,
                        type: TextInputType.number,
                      ),
                    ],
                    () => controller.execute(
                      (r) => r.reprice(plan.id, int.tryParse(value) ?? 0),
                    ),
                  );
                },
                child: Text(t.editItem),
              ),
            ]),
          ),
      ], minWidth: 210),
      Section(t.managePlan),
      for (final p in db.people(Role.student))
        Panel(
          child: StackList([
            Text('${p.name} • ${p.id}'),
            Select<String>(
              t.planLabel,
              db.subscription(p.id) ?? 'none',
              ['none', for (final plan in db.plans) plan.id],
              context.planName,
              (id) => context.commit(
                controller,
                (r) => r.subscribe(p.id, id == 'none' ? null : id),
              ),
            ),
          ]),
        ),
    ]);
  }
}

class PlatformSettings extends StatefulWidget {
  final DeskController controller;
  const PlatformSettings(this.controller, {super.key});
  @override
  State<PlatformSettings> createState() => _SettingsState();
}

class _SettingsState extends State<PlatformSettings> {
  late final initial = widget.controller.repo.settings;
  late String title = initial.title,
      threshold = initial.threshold.toString(),
      days = initial.days.toString();
  late bool signup = initial.signup;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Panel(
      child: StackList([
        Field(t.platformName, (v) => title = v, initial: title),
        Field(
          t.attendanceThreshold,
          (v) => threshold = v,
          initial: threshold,
          type: TextInputType.number,
        ),
        Field(
          t.daysThreshold,
          (v) => days = v,
          initial: days,
          type: TextInputType.number,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(t.allowSignup),
          value: signup,
          onChanged: (v) => setState(() => signup = v),
        ),
        FilledButton(
          onPressed: () => context.commit(
            widget.controller,
            (db) => db.configure(
              Platform(
                title: title.trim(),
                threshold: int.tryParse(threshold) ?? -1,
                days: int.tryParse(days) ?? 0,
                signup: signup,
              ),
            ),
          ),
          child: Text(t.saveChanges),
        ),
      ]),
    );
  }
}
