part of 'remote_manager.dart';

class _ContentEditor extends StatefulWidget {
  final ContentApi source;
  final bool admin, lessonMode;
  final _Row? course, lesson;
  const _ContentEditor(
    this.source,
    this.admin,
    this.course,
    this.lesson,
    this.lessonMode,
  );

  @override
  State<_ContentEditor> createState() => _ContentEditorState();
}

class _ContentEditorState extends State<_ContentEditor> {
  _Row? get initial => widget.lessonMode ? widget.lesson : widget.course;
  late final name = TextEditingController(text: initial?['title']);
  late final body = TextEditingController(text: widget.lesson?['body']);
  late final files = <_Row>[
    for (final item in widget.lesson?['media'] ?? []) item,
  ];
  late String owner = widget.course?['ownerEmail'] ?? '';
  late String price = (widget.course?['price'] ?? 0).toString();
  late Track track = Track.values.byName(widget.course?['track'] ?? 'school');
  late Stage stage = Stage.values.byName(widget.course?['stage'] ?? 'primary');
  bool busy = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    body.dispose();
    super.dispose();
  }

  Future<void> pick(MediaKind kind) async {
    final t = context.t;
    if (files.length >= 24 &&
        !(kind == MediaKind.video && files.any((m) => m['kind'] == 'video'))) {
      setState(() => error = t.invalidMedia);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final file = await widget.source.pick(widget.course!['id'], kind);
      if (!mounted || file == null) return;
      if (kind == MediaKind.video) {
        files.removeWhere((m) => m['kind'] == 'video');
      }
      files.add(file);
    } catch (e) {
      if (mounted) {
        error = e is DioException ? context.problem(e) : t.invalidMedia;
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    final title = name.text.trim();
    final cost = int.tryParse(price);
    final t = context.t;
    final valid = widget.lessonMode
        ? body.text.trim().isNotEmpty || files.isNotEmpty
        : cost != null &&
              cost >= 0 &&
              (!widget.admin || owner.trim().contains('@'));
    if (title.isEmpty || !valid) {
      setState(() => error = t.invalidInput);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      String? id = widget.course?['id'];
      if (widget.lessonMode) {
        await widget.source.saveLesson(id!, widget.lesson?['id'], {
          'title': title,
          'body': body.text.trim(),
          'mediaIds': [for (final m in files) m['id']],
          'published': initial?['published'] ?? false,
        });
      } else {
        id = await widget.source.saveCourse(id, {
          'title': title,
          'price': cost,
          'stage': stage.name,
          'track': track.name,
          'ownerEmail': widget.admin ? owner.trim().toLowerCase() : null,
          'published': initial?['published'] ?? false,
        });
      }
      if (mounted) Navigator.pop(context, id);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = context.problem(e);
          busy = false;
        });
      }
    }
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

  List<Widget> courseFields() {
    final t = context.t;
    return [
      if (widget.admin)
        Field(
          context.copy('بريد المعلم المعتمد', 'Approved teacher email'),
          (v) => owner = v,
          initial: owner,
          type: TextInputType.emailAddress,
        ),
      Select(
        t.trackLabel,
        track,
        Track.values,
        context.track,
        (v) => setState(() => track = v),
      ),
      Select(
        t.stageLabel,
        stage,
        Stage.values,
        context.stage,
        (v) => setState(() => stage = v),
      ),
      Field(
        t.coursePrice,
        (v) => price = v,
        initial: price,
        type: TextInputType.number,
      ),
    ];
  }

  List<Widget> lessonFields() {
    final t = context.t;
    return [
      Text(initial?['published'] == true ? t.liveEdit : t.contentHint),
      TextField(
        controller: body,
        minLines: 4,
        maxLines: 12,
        maxLength: 30000,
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
      Text(
        context.copy(
          'حتى ٢٤ مرفقًا. فيديو MP4 واحد حتى ١٠٠ ميجابايت. الصور وملفات PDF حتى ١٠ ميجابايت لكل ملف.',
          'Up to 24 attachments. One MP4 up to 100 MB. PNG, JPEG and PDF up to 10 MB each.',
        ),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          for (final item in [
            (MediaKind.video, t.pickVideo, Icons.video_file_outlined),
            (MediaKind.image, t.addPicture, Icons.image_outlined),
            (MediaKind.pdf, t.addDocument, Icons.picture_as_pdf_outlined),
          ])
            OutlinedButton.icon(
              onPressed: () => pick(item.$1),
              icon: Icon(item.$3),
              label: Text(item.$2),
            ),
        ],
      ),
      for (final f in files)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(f['name']),
          trailing: IconButton(
            tooltip: t.removeItem,
            icon: const Icon(Icons.close),
            onPressed: () => setState(() => files.remove(f)),
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final title = widget.lessonMode
        ? (initial == null ? t.newLesson : t.lessonEdit)
        : (initial == null ? t.newCourse : t.editItem);
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        title: Text(title),
        content: SizedBox(
          width: 540,
          child: AbsorbPointer(
            absorbing: busy,
            child: StackList([
              TextField(
                controller: name,
                maxLength: 180,
                decoration: InputDecoration(
                  labelText: widget.lessonMode ? t.lessonName : t.courseName,
                ),
              ),
              if (widget.lessonMode) ...lessonFields() else ...courseFields(),
            ]),
          ),
        ),
        actions: [
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (busy) const LinearProgressIndicator(color: gold),
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: Text(t.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(92, 44)),
            onPressed: busy ? null : save,
            child: Text(t.saveChanges),
          ),
        ],
      ),
    );
  }
}
