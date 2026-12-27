import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../auth/domain/auth.dart';
import '../../learning/presentation/common.dart';
import '../../school/presentation/shared.dart';
import '../data/content_api.dart';
import '../domain/media.dart';
import 'remote_lesson.dart';

part 'remote_editor.dart';

typedef _Row = Map<String, dynamic>;

extension _StaffLabels on BuildContext {
  String copy(String ar, String en) =>
      Localizations.localeOf(this).languageCode == 'ar' ? ar : en;

  String problem(Object error) {
    if (error is FormatException) return t.invalidMedia;
    if (error is! DioException) return t.failure;
    return switch (error.response?.statusCode) {
      400 => t.invalidInput,
      401 || 403 => t.notAllowed,
      404 => t.notFound,
      409 => copy(
        'تغيّر المحتوى، حدّث الصفحة ثم حاول مجددًا.',
        'Content changed. Refresh and try again.',
      ),
      413 || 415 => t.invalidMedia,
      _ => t.failure,
    };
  }
}

class RemoteManager extends StatefulWidget {
  final Dio api;
  final String page;
  final bool admin;
  const RemoteManager(this.api, this.page, {super.key, this.admin = false});

  @override
  State<RemoteManager> createState() => _RemoteManagerState();
}

class _RemoteManagerState extends State<RemoteManager> {
  late final source = ContentApi(widget.api);
  List<_Row> courses = [];
  String? selected, error;
  bool busy = false;
  final student = TextEditingController();

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    student.dispose();
    super.dispose();
  }

  Future<void> load([String? preferred]) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final rows = await source.courses();
      if (!mounted) return;
      courses = rows;
      final id = preferred ?? selected;
      selected = rows.any((c) => c['id'] == id) ? id : rows.firstOrNull?['id'];
    } catch (e) {
      if (mounted) error = context.problem(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<bool> confirm(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            scrollable: true,
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(ctx.t.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(title),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> change(
    Future<void> Function() action, {
    bool grant = false,
  }) async {
    final t = context.t;
    setState(() => busy = true);
    try {
      await action();
      if (!mounted) return;
      student.clear();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t.saved)));
      await load();
    } catch (e) {
      if (!mounted) return;
      final message =
          grant &&
              e is DioException &&
              [400, 404].contains(e.response?.statusCode)
          ? context.copy(
              'تأكد من البريد وأن حساب الطالب نشط.',
              'Check the email and that the student account is active.',
            )
          : context.problem(e);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit({
    _Row? course,
    _Row? lesson,
    bool lessonMode = false,
  }) async {
    final courseId = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _ContentEditor(source, widget.admin, course, lesson, lessonMode),
    );
    if (courseId != null && mounted) {
      student.clear();
      await load(courseId);
    }
  }

  Future<void> remove(_Row course, [_Row? lesson]) async {
    final label = lesson?['title'] ?? course['title'];
    final note = lesson != null
        ? label
        : '$label\n${context.copy('سيُحذف الكورس ودروسه.', 'The course and its lessons will be removed.')}';
    if (await confirm(context.t.confirmRemove, note) && mounted) {
      await change(
        () => lesson == null
            ? source.deleteCourse(course['id'])
            : source.deleteLesson(course['id'], lesson['id']),
      );
    }
  }

  Future<void> publish(_Row course, [_Row? lesson]) async {
    final t = context.t;
    final target = lesson ?? course;
    final value = !(target['published'] as bool);
    if (!await confirm(
          value ? t.publishItem : t.lessonWithdraw,
          target['title'],
        ) ||
        !mounted) {
      return;
    }
    await change(() async {
      if (lesson == null) {
        await source.saveCourse(course['id'], {
          for (final key in ['title', 'stage', 'track', 'price'])
            key: course[key],
          'ownerEmail': widget.admin ? course['ownerEmail'] : null,
          'published': value,
        });
      } else {
        await source.saveLesson(course['id'], lesson['id'], {
          'title': lesson['title'],
          'body': lesson['body'],
          'mediaIds': [for (final m in lesson['media']) m['id']],
          'published': value,
        });
      }
    });
  }

  Widget accessPanel(_Row c) {
    final t = context.t;
    final students = (c['students'] as List).cast<String>();
    return Panel(
      child: ExpansionTile(
        key: PageStorageKey('members-${c['id']}'),
        tilePadding: EdgeInsets.zero,
        leading: const Icon(Icons.group_outlined, color: gold),
        title: Text('${t.students}  •  ${students.length}'),
        children: [
          StackList([
            Text(
              context.copy(
                'الطلاب المضافون فقط يمكنهم فتح الكورس بعد نشره.',
                'Only enrolled students can open this course after publication.',
              ),
            ),
            TextField(
              controller: student,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                labelText: context.copy('بريد الطالب', 'Student email'),
              ),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.person_add_alt),
              label: Text(context.copy('إتاحة الكورس للطالب', 'Grant access')),
              onPressed: () {
                final email = student.text.trim().toLowerCase();
                if (!email.contains('@')) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(t.badEmail)));
                  return;
                }
                change(() => source.access(c['id'], email, true), grant: true);
              },
            ),
            for (final email in students)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(email, textDirection: TextDirection.ltr),
                trailing: IconButton(
                  tooltip: t.removeItem,
                  icon: const Icon(Icons.person_remove_outlined),
                  onPressed: () async {
                    if (await confirm(t.confirmRemove, email) && mounted) {
                      await change(() => source.access(c['id'], email, false));
                    }
                  },
                ),
              ),
          ]),
        ],
      ),
    );
  }

  Widget lessonCard(_Row course, _Row lesson, bool locked) {
    final t = context.t;
    final live = lesson['published'] == true;
    return Panel(
      child: StackList([
        Text(lesson['title'], style: Theme.of(context).textTheme.titleMedium),
        Text(
          '${live ? t.published : t.draft}  •  ${t.attachment} ${lesson['media'].length}',
        ),
        if (locked) Text(t.lastPublished),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.visibility_outlined),
              label: Text(t.previewItem),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(
                      backgroundColor: navy,
                      foregroundColor: Colors.white,
                      title: Text(t.previewItem),
                    ),
                    body: SafeArea(
                      child: RemoteLesson(widget.api, course['id'], lesson),
                    ),
                  ),
                ),
              ),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.edit_outlined),
              label: Text(t.lessonEdit),
              onPressed: () =>
                  edit(course: course, lesson: lesson, lessonMode: true),
            ),
            OutlinedButton(
              onPressed: locked ? null : () => publish(course, lesson),
              child: Text(live ? t.lessonWithdraw : t.publishItem),
            ),
            IconButton(
              tooltip: t.removeItem,
              onPressed: locked ? null : () => remove(course, lesson),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ]),
    );
  }

  Widget coursePanel(_Row c, bool canPublish) {
    final t = context.t;
    final live = c['published'] == true;
    final track = Track.values.byName(c['track']);
    final stage = Stage.values.byName(c['stage']);
    return Panel(
      child: StackList([
        Row(
          children: [
            CircleAvatar(
              backgroundColor: navy,
              foregroundColor: gold,
              child: Icon(symbols[track.index]),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                c['title'],
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Text(live ? t.published : t.draft),
          ],
        ),
        if (widget.admin)
          Text(c['ownerEmail'], textDirection: TextDirection.ltr),
        Text(
          '${context.track(track)}  •  ${context.stage(stage)}  •  ${c['price']} ${t.currency}',
        ),
        if (!canPublish)
          Text(
            context.copy(
              'انشر درسًا أولًا، ثم انشر الكورس وأضف الطلاب.',
              'Publish a lesson first, then publish the course and add students.',
            ),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            OutlinedButton.icon(
              onPressed: () => edit(course: c),
              icon: const Icon(Icons.edit_outlined),
              label: Text(t.editItem),
            ),
            OutlinedButton.icon(
              onPressed: live || canPublish ? () => publish(c) : null,
              icon: Icon(
                live ? Icons.hide_source_outlined : Icons.publish_outlined,
              ),
              label: Text(
                live
                    ? context.copy('إخفاء الكورس', 'Unpublish course')
                    : context.copy('نشر الكورس', 'Publish course'),
              ),
            ),
            IconButton(
              onPressed: () => remove(c),
              tooltip: t.removeItem,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = courses.where((row) => row['id'] == selected).firstOrNull;
    final lessons = (c?['lessons'] as List?)?.cast<_Row>() ?? [];
    final count = lessons.where((l) => l['published'] == true).length;
    final studio = widget.page == 'studio';
    return AbsorbPointer(
      absorbing: busy,
      child: StackList([
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => edit(),
                icon: const Icon(Icons.add),
                label: Text(t.newCourse),
              ),
            ),
            IconButton(
              onPressed: load,
              tooltip: t.retry,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        if (busy) const LinearProgressIndicator(color: gold),
        if (error != null)
          Text(error!)
        else if (c == null && !busy)
          Text(t.noCourse)
        else if (c != null) ...[
          Select<String>(
            t.courseLabel,
            selected!,
            [for (final course in courses) course['id']],
            (id) => courses.firstWhere((row) => row['id'] == id)['title'],
            (id) => setState(() {
              selected = id;
              student.clear();
            }),
          ),
          coursePanel(c, count > 0),
          if (!studio) accessPanel(c),
          Section('${t.lessons}  •  ${lessons.length}'),
          FilledButton.icon(
            onPressed: () => edit(course: c, lessonMode: true),
            icon: const Icon(Icons.post_add),
            label: Text(t.newLesson),
          ),
          if (lessons.isEmpty) Text(t.noLesson),
          Tiles([
            for (final l in lessons)
              lessonCard(
                c,
                l,
                l['published'] == true && count == 1 && c['published'] == true,
              ),
          ]),
          if (studio) accessPanel(c),
        ],
      ]),
    );
  }
}
