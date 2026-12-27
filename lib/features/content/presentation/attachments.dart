import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../../learning/presentation/common.dart';
import '../../learning/presentation/player.dart';
import '../domain/media.dart';
import '../data/files.dart';
import '../../learning/domain/catalog.dart';

class LessonVideo extends StatelessWidget {
  final Lesson lesson;
  const LessonVideo(this.lesson, {super.key});
  @override
  Widget build(BuildContext context) {
    final media = lesson.video;
    if (media != null) {
      return LessonPlayer(media.id, key: ValueKey(media.id), local: true);
    }
    if (lesson.custom) return const SizedBox.shrink();
    return LessonPlayer(lesson.id, key: ValueKey(lesson.id));
  }
}

class AttachmentView extends StatefulWidget {
  final MediaRef file;
  final Future<Uint8List> Function()? fetch;
  const AttachmentView(this.file, {super.key, this.fetch});
  @override
  State<AttachmentView> createState() => _AttachmentState();
}

class _AttachmentState extends State<AttachmentView> {
  late final data = widget.fetch?.call() ?? mediaStorage.read(widget.file.id);
  @override
  Widget build(BuildContext context) {
    final f = widget.file;
    final t = context.t;
    return FutureBuilder<Uint8List>(
      future: data,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Text(t.fileError);
        if (!snapshot.hasData) return const LinearProgressIndicator();
        final bytes = snapshot.requireData;
        return Column(
          children: [
            if (f.kind == MediaKind.image)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(
                  bytes,
                  cacheWidth: 960,
                  fit: BoxFit.contain,
                  height: 220,
                  errorBuilder: (_, _, _) => Text(t.fileError),
                ),
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                f.kind == MediaKind.pdf
                    ? Icons.picture_as_pdf
                    : Icons.image_outlined,
              ),
              title: Text(f.name),
              trailing: IconButton(
                tooltip: t.mediaDownload,
                icon: const Icon(Icons.download),
                onPressed: () async {
                  try {
                    await FilePicker.saveFile(
                      fileName: f.name,
                      bytes: bytes,
                      mimeType: f.kind == MediaKind.pdf
                          ? 'application/pdf'
                          : f.name.toLowerCase().endsWith('.png')
                          ? 'image/png'
                          : 'image/jpeg',
                    );
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(t.fileError)));
                    }
                  }
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
