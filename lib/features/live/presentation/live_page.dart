import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme.dart';
import '../../campus.dart';
import '../../learning/presentation/common.dart';
import 'countdown.dart';
import 'reschedule.dart';
import '../../learning/presentation/player.dart';
import '../domain/live.dart';

class LivePage extends StatefulWidget {
  final Campus campus;
  final bool archive;
  const LivePage(this.campus, {super.key, this.archive = false});
  @override
  State<LivePage> createState() => _LivePageState();
}

class _LivePageState extends State<LivePage> {
  late bool archive = widget.archive;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final sessions = widget.campus.live.sessions.where(
      (s) => archive ? s.recording != null : s.canJoin(DateTime.now()),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Section(t.live),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text(t.schedule),
              selected: !archive,
              onSelected: (_) => setState(() => archive = false),
            ),
            ChoiceChip(
              label: Text(t.recordings),
              selected: archive,
              onSelected: (_) => setState(() => archive = true),
            ),
          ],
        ),
        if (!archive) Text(t.zoomNote),
        if (sessions.isEmpty) Text(t.noSessions),
        Tiles([for (final s in sessions) SessionCard(widget.campus, s)]),
      ],
    );
  }
}

class SessionCard extends StatelessWidget {
  final Campus campus;
  final LiveSession session;
  const SessionCard(this.campus, this.session, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final s = session;
    final archived = s.recording != null;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 10,
            children: [
              Icon(
                archived
                    ? Icons.video_library_outlined
                    : Icons.videocam_rounded,
                color: gold,
              ),
              Expanded(
                child: Text(
                  context.label(s.course.title),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          Text(s.course.teacher),
          Text(DateFormat.yMMMd(t.localeName).add_jm().format(s.starts)),
          if (!archived) Countdown(s.starts),
          FilledButton(
            onPressed: () async {
              if (archived) {
                context.push('/student/recording/${s.id}');
                return;
              }
              final ok = await campus.live.join(s);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(t.zoomError)));
              }
            },
            child: Text(archived ? t.watch : t.join),
          ),
          if (!archived && s.starts.isAfter(DateTime.now()))
            ChangeTime(campus, s),
          if (s.canRate(DateTime.now()))
            TextButton(
              onPressed: () => context.push('/student/rate/${s.id}'),
              child: Text(
                campus.faculty.ratingFor(s.id) == null ? t.rate : t.rated,
              ),
            ),
        ],
      ),
    );
  }
}

class RecordingPage extends StatelessWidget {
  final LiveSession session;
  const RecordingPage(this.session, {super.key});
  @override
  Widget build(BuildContext context) => Column(
    spacing: 16,
    children: [
      Section(context.label(session.course.title)),
      Text(session.course.teacher),
      LessonPlayer(session.recording!, key: ValueKey(session.id)),
      if (session.canRate(DateTime.now()))
        OutlinedButton(
          onPressed: () => context.push('/student/rate/${session.id}'),
          child: Text(context.t.rate),
        ),
    ],
  );
}
