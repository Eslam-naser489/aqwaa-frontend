import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../campus.dart';
import '../../auth/domain/auth.dart';
import '../../learning/presentation/common.dart';
import '../../live/domain/live.dart';
import '../domain/teachers.dart';

class TeachersPage extends StatefulWidget {
  final Campus campus;
  const TeachersPage(this.campus, {super.key});
  @override
  State<TeachersPage> createState() => _TeachersPageState();
}

class _TeachersPageState extends State<TeachersPage> {
  Track? track;
  String search = '';
  bool best = false;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final list = widget.campus.faculty.teachers.where(
      (v) => v.matches(search, track, best),
    );
    return Column(
      spacing: 16,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Section(t.teachers),
        TextField(
          onChanged: (v) => setState(() => search = v),
          decoration: InputDecoration(
            labelText: t.teacherSearch,
            prefixIcon: const Icon(Icons.search),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final item in <Track?>[null, ...Track.values])
              ChoiceChip(
                label: Text(item == null ? t.all : context.track(item)),
                selected: item == track,
                onSelected: (_) => setState(() => track = item),
              ),
            FilterChip(
              label: Text(t.best),
              selected: best,
              onSelected: (v) => setState(() => best = v),
            ),
          ],
        ),
        if (list.isEmpty) Text(t.noTeachers),
        Tiles([
          for (final teacher in list) TeacherCard(teacher, widget.campus),
        ]),
      ],
    );
  }
}

class TeacherCard extends StatelessWidget {
  final Teacher teacher;
  final Campus campus;
  final bool detail;
  const TeacherCard(
    this.teacher,
    this.campus, {
    super.key,
    this.detail = false,
  });
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final selected = campus.faculty.selected == teacher.id;
    return Panel(
      child: Column(
        spacing: 12,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 12,
            children: [
              CircleAvatar(
                backgroundColor: navy,
                foregroundColor: gold,
                child: Text(teacher.name[0]),
              ),
              Expanded(
                child: Text(
                  teacher.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text('★ ${teacher.rating.toStringAsFixed(1)}'),
            ],
          ),
          Text(
            teacher.courses
                .map((c) => context.track(c.track))
                .toSet()
                .join(' • '),
          ),
          Text(
            '${t.experience}  ${teacher.years}   •   ${t.students}  ${teacher.students}',
          ),
          if (detail) ...[
            FilledButton(
              onPressed: selected
                  ? null
                  : () => campus.update(campus.faculty.select(teacher.id)),
              child: Text(selected ? t.chosen : t.chooseTeacher),
            ),
            OutlinedButton.icon(
              onPressed: () =>
                  context.push('/student/chat/direct-${teacher.id}'),
              icon: const Icon(Icons.chat_outlined),
              label: Text(t.privateChat),
            ),
          ] else
            FilledButton(
              onPressed: () => context.push('/student/teacher/${teacher.id}'),
              child: Text(selected ? t.chosen : t.profileTeacher),
            ),
        ],
      ),
    );
  }
}

class TeacherProfile extends StatelessWidget {
  final Teacher teacher;
  final Campus campus;
  const TeacherProfile(this.teacher, this.campus, {super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final past = campus.live.sessions.where(
      (s) => teacher.courses.contains(s.course) && s.canRate(DateTime.now()),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Section(t.profileTeacher),
        TeacherCard(teacher, campus, detail: true),
        Section(t.courses),
        for (final c in teacher.courses)
          Panel(
            onTap: () => context.push(courseUrl(c)),
            child: Text(context.label(c.title)),
          ),
        Section(t.rate),
        if (past.isEmpty) Text(t.afterSession),
        for (final s in past)
          OutlinedButton(
            onPressed: () => context.push('/student/rate/${s.id}'),
            child: Text(
              '${context.label(s.course.title)} • ${campus.faculty.ratingFor(s.id) == null ? t.rate : t.rated}',
            ),
          ),
      ],
    );
  }
}

class RatingPage extends StatefulWidget {
  final Campus campus;
  final LiveSession session;
  const RatingPage(this.campus, this.session, {super.key});
  @override
  State<RatingPage> createState() => _RatingPageState();
}

class _RatingPageState extends State<RatingPage> {
  final values = [0, 0, 0];
  String comment = '';
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final s = widget.session;
    final campus = widget.campus;
    if (!s.canRate(DateTime.now())) return Text(t.afterSession);
    final saved = campus.faculty.ratingFor(s.id);
    final scores = saved == null
        ? values
        : [saved.clarity, saved.punctuality, saved.interaction];
    return Panel(
      child: Column(
        spacing: 12,
        children: [
          Section(saved == null ? t.rateNote : t.rated),
          Text('${s.course.teacher} • ${context.label(s.course.title)}'),
          for (final (i, label) in [
            t.clarity,
            t.punctual,
            t.interaction,
          ].indexed) ...[
            Text(label),
            Wrap(
              children: [
                for (int star = 1; star <= 5; star++)
                  IconButton(
                    tooltip: '$label $star',
                    onPressed: saved != null || busy
                        ? null
                        : () => setState(() => values[i] = star),
                    icon: Icon(
                      star <= scores[i]
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: gold,
                    ),
                  ),
              ],
            ),
          ],
          if (saved != null)
            Text(saved.comment)
          else ...[
            TextField(
              maxLength: 500,
              maxLines: 2,
              onChanged: (v) => comment = v,
              decoration: InputDecoration(labelText: t.comment),
            ),
            FilledButton(
              onPressed: values.contains(0) || busy
                  ? null
                  : () async {
                      setState(() => busy = true);
                      final ok = await campus.update(
                        campus.faculty.rate(
                          s,
                          FeedbackScore(
                            values[0],
                            values[1],
                            values[2],
                            comment.trim(),
                          ),
                        ),
                      );
                      if (!context.mounted) return;
                      setState(() => busy = false);
                      if (!ok) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(t.failure)));
                      }
                    },
              child: Text(t.submitRating),
            ),
          ],
        ],
      ),
    );
  }
}
