import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../learning/domain/catalog.dart';
import '../../learning/presentation/common.dart';
import '../../school/providers.dart';
import '../../school/presentation/shared.dart';
import '../data/files.dart';
import '../domain/media.dart';

class LessonEditor extends StatefulWidget {
  final Lesson? lesson;
  final Course course;
  final DeskController desk;
  const LessonEditor(this.course, this.desk, {super.key, this.lesson});
  @override
  State<LessonEditor> createState() => _LessonEditorState();
}

class _LessonEditorState extends State<LessonEditor> {
  late final TextEditingController name, body;
  final added = <MediaRef>[];
  late final files = [...?widget.lesson?.media];
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    final old = widget.lesson;
    // Read inherited translations in didChangeDependencies.
    name = TextEditingController(text: old?.title.first);
    body = TextEditingController(text: old?.summary.first);
  }

  bool initialized = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (initialized) return;
    initialized = true;
    final old = widget.lesson;
    if (old != null) {
      name.text = context.label(old.title);
      body.text = context.label(old.summary);
    }
  }

  Future<void> cleanup(Iterable<MediaRef> media) async {
    for (final m in media) {
      try {
        await mediaStorage.remove(m.id);
      } catch (_) {
        /* A missing local file is already removed. */
      }
    }
  }

  @override
  void dispose() {
    cleanup(added);
    name.dispose();
    body.dispose();
    super.dispose();
  }

  Future<void> pick(MediaKind kind) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final chosen = await importMedia(kind);
      if (chosen == null) return;
      if (!mounted) {
        await cleanup([chosen]);
        return;
      }
      added.add(chosen);
      if (kind == MediaKind.video) files.removeWhere((m) => m.kind == kind);
      files.add(chosen);
    } catch (_) {
      if (mounted) error = context.t.invalidMedia;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    final t = context.t;
    final ok = widget.desk.execute(
      (r) => r.saveContent(
        widget.course.id,
        widget.lesson?.id,
        name.text,
        body.text,
        files,
      ),
    );
    if (!ok) {
      setState(() => error = t.invalidInput);
      return;
    }
    added.removeWhere(files.contains);
    setState(() => busy = true);
    await widget.desk.repo.flush();
    if (!widget.desk.repo.storageFailed) {
      await cleanup(
        (widget.lesson?.media ?? []).where((m) => !files.contains(m)),
      );
    }
    if (mounted) Navigator.pop(context);
  }

  void insert(String text) {
    final selection = body.selection;
    final start = selection.isValid ? selection.start : body.text.length;
    final end = selection.isValid ? selection.end : start;
    body.value = TextEditingValue(
      text: body.text.replaceRange(start, end, text),
      selection: TextSelection.collapsed(offset: start + text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.lesson == null ? t.newLesson : t.lessonEdit),
          backgroundColor: navy,
          foregroundColor: Colors.white,
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: AbsorbPointer(
                  absorbing: busy,
                  child: StackList([
                    Text(
                      context.label(widget.course.title),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      widget.lesson?.visible == true
                          ? t.liveEdit
                          : t.contentHint,
                    ),
                    TextField(
                      controller: name,
                      decoration: InputDecoration(labelText: t.lessonName),
                    ),
                    TextField(
                      controller: body,
                      minLines: 6,
                      maxLines: 15,
                      keyboardType: TextInputType.multiline,
                      decoration: InputDecoration(
                        labelText: t.lessonBody,
                        alignLabelWithHint: true,
                      ),
                    ),
                    Wrap(
                      children: [
                        IconButton(
                          onPressed: () => insert('\n• '),
                          icon: const Icon(Icons.format_list_bulleted),
                        ),
                        IconButton(
                          onPressed: () => insert('\n1. '),
                          icon: const Icon(Icons.format_list_numbered),
                        ),
                        IconButton(
                          onPressed: () => insert('\n────────\n'),
                          icon: const Icon(Icons.horizontal_rule),
                        ),
                      ],
                    ),
                    Text(t.localMedia),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        for (final m in [
                          (
                            MediaKind.video,
                            t.pickVideo,
                            Icons.video_file_outlined,
                          ),
                          (MediaKind.image, t.addPicture, Icons.image_outlined),
                          (
                            MediaKind.pdf,
                            t.addDocument,
                            Icons.picture_as_pdf_outlined,
                          ),
                        ])
                          OutlinedButton.icon(
                            onPressed: () => pick(m.$1),
                            icon: Icon(m.$3),
                            label: Text(m.$2),
                          ),
                      ],
                    ),
                    for (final f in files)
                      ListTile(
                        title: Text(f.name),
                        trailing: IconButton(
                          tooltip: t.removeItem,
                          onPressed: () => setState(() => files.remove(f)),
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    if (busy) const LinearProgressIndicator(),
                    if (error != null)
                      Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    FilledButton(
                      onPressed: busy ? null : save,
                      child: Text(t.saveChanges),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
