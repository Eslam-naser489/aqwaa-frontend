import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../learning/domain/progress.dart';
import '../../learning/presentation/common.dart';

class Countdown extends StatefulWidget {
  final DateTime starts;
  const Countdown(this.starts, {super.key});
  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!widget.starts.isAfter(DateTime.now())) timer.cancel();
      setState(() {});
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final left = widget.starts.difference(now);
    if (left.isNegative) return Text(context.t.liveNow);
    final time = [
      left.inHours,
      left.inMinutes % 60,
      left.inSeconds % 60,
    ].map((n) => n.toString().padLeft(2, '0')).join(':');
    return Column(
      children: [
        Text(
          '${day(now) == day(widget.starts) ? context.t.today : context.t.tomorrow} • ${TimeOfDay.fromDateTime(widget.starts).format(context)}',
        ),
        Text(
          time,
          textDirection: TextDirection.ltr,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: gold,
          ),
        ),
      ],
    );
  }
}
