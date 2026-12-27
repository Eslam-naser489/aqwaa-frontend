import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../campus.dart';
import '../../learning/presentation/common.dart';
import '../domain/live.dart';

class ChangeTime extends StatelessWidget {
  final Campus campus;
  final LiveSession session;
  const ChangeTime(this.campus, this.session, {super.key});
  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDate: now.add(const Duration(days: 1)),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(session.starts),
    );
    if (time == null || !context.mounted) return;
    final proposed = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    final success = await campus.update(
      campus.live.requestChange(session.id, proposed),
    );
    if (!success && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.t.badTime)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final requested = campus.live.proposal(session.id);
    if (requested != null) {
      return Column(
        children: [
          Text(context.t.requestedTime),
          Text(
            DateFormat.yMMMd(context.t.localeName).add_jm().format(requested),
          ),
        ],
      );
    }
    return TextButton.icon(
      onPressed: () => _pick(context),
      icon: const Icon(Icons.edit_calendar),
      label: Text(context.t.reschedule),
    );
  }
}
