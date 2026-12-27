import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../learning/presentation/common.dart';
import '../../learning/presentation/player.dart';
import '../data/content_api.dart';
import '../domain/media.dart';
import 'attachments.dart';

class RemoteLesson extends StatelessWidget {
  final Dio api;
  final String courseId;
  final ContentRow lesson;
  const RemoteLesson(this.api, this.courseId, this.lesson, {super.key});

  @override
  Widget build(BuildContext context) {
    final source = ContentApi(api);
    final files = (lesson['media'] as List).cast<ContentRow>().map(
      MediaRef.fromJson,
    );
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Section(lesson['title']),
            for (final file in files.where(
              (item) => item.kind == MediaKind.video,
            ))
              LessonPlayer(
                file.id,
                key: ValueKey(file.id),
                remote: () => source.video(courseId, file.id),
              ),
            if ((lesson['body'] as String).isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: SelectableText(
                  lesson['body'],
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(height: 1.8),
                ),
              ),
            for (final file in files.where(
              (item) => item.kind != MediaKind.video,
            ))
              AttachmentView(
                file,
                key: ValueKey(file.id),
                fetch: () => source.bytes(courseId, file.id),
              ),
          ],
        ),
      ),
    );
  }
}
