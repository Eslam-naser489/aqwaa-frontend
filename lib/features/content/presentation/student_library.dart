import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../learning/presentation/common.dart';
import '../data/content_api.dart';
import 'remote_lesson.dart';

class StudentLibrary extends StatefulWidget {
  final Dio api;
  final String? courseId, lessonId;
  const StudentLibrary(this.api, {this.courseId, this.lessonId, super.key});
  @override
  State<StudentLibrary> createState() => _StudentLibraryState();
}

class _StudentLibraryState extends State<StudentLibrary> {
  late Future<List<ContentRow>> courses = ContentApi(widget.api).courses();
  void reload() {
    final refreshed = ContentApi(widget.api).courses();
    setState(() {
      courses = refreshed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final ar = t.localeName == 'ar';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Section(ar ? 'كورساتي على المنصة' : 'My online courses'),
            ),
            IconButton(
              tooltip: ar ? 'تحديث' : 'Refresh',
              onPressed: reload,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        FutureBuilder<List<ContentRow>>(
          future: courses,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator(color: gold);
            }
            if (snap.hasError) {
              return TextButton(
                onPressed: reload,
                child: Text('${t.failure} • ${t.retry}'),
              );
            }
            final rows = snap.requireData;
            if (widget.courseId == null) {
              if (rows.isEmpty) {
                return Panel(
                  child: Text(
                    ar
                        ? 'هنا هتلاقي الكورسات اللي أتاحها لك المعلم أو الإدارة. لو انضمّيت لكورس جديد، اضغط تحديث.'
                        : 'Your teacher or administrator can grant access. Refresh after joining a course.',
                  ),
                );
              }
              return Column(
                children: [
                  for (final row in rows)
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: navy,
                          child: Icon(Icons.auto_stories, color: gold),
                        ),
                        title: Text(row['title']),
                        subtitle: Text(
                          "${row['ownerName']} • ${row['lessons'].length} ${ar ? 'درس' : 'lessons'}",
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () =>
                            context.push("/student/course/${row['id']}"),
                      ),
                    ),
                ],
              );
            }
            final course = rows
                .where((e) => e['id'] == widget.courseId)
                .firstOrNull;
            if (course == null) return Text(t.notAllowed);
            final lessons = (course['lessons'] as List).cast<ContentRow>();
            final lesson = lessons
                .where((e) => e['id'] == widget.lessonId)
                .firstOrNull;
            if (widget.lessonId != null) {
              if (lesson == null) return Text(t.notAllowed);
              return SizedBox(
                height: MediaQuery.sizeOf(context).height * .7,
                child: Column(
                  children: [
                    OutlinedButton(
                      onPressed: () => context.push(
                        "/student/exams?course=${course['id']}&lesson=${lesson['id']}",
                      ),
                      child: Text(
                        ar
                            ? 'اختبارات وواجبات الدرس'
                            : 'Lesson quizzes and assignments',
                      ),
                    ),
                    Expanded(
                      child: RemoteLesson(widget.api, course['id'], lesson),
                    ),
                  ],
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Panel(
                  dark: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course['title'],
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(color: Colors.white),
                      ),
                      Text(
                        course['ownerName'],
                        style: const TextStyle(color: gold),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      context.push("/student/exams?course=${course['id']}"),
                  icon: const Icon(Icons.assignment),
                  label: Text(
                    ar
                        ? 'الامتحانات والواجبات والدرجات'
                        : 'Exams, assignments and grades',
                  ),
                ),
                for (final (i, l) in lessons.indexed)
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: navy,
                        foregroundColor: gold,
                        child: Text('${i + 1}'),
                      ),
                      title: Text(l['title']),
                      trailing: const Icon(Icons.play_circle_outline),
                      onTap: () => context.push(
                        "/student/course/${course['id']}/${l['id']}",
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
