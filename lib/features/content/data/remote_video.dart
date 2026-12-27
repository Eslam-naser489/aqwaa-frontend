import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:video_player/video_player.dart';

Future<(VideoPlayerController, void Function())> remoteVideo(
  Dio api,
  String path,
  Future<Uint8List> Function() _,
) async {
  final base = Uri.parse(api.options.baseUrl);
  final url = base.resolve(path);
  final authorization = api.options.headers['Authorization'] as String?;
  if (url.origin != base.origin || authorization == null) {
    throw StateError('Missing session');
  }
  return (
    VideoPlayerController.networkUrl(
      url,
      httpHeaders: {'Authorization': authorization},
    ),
    () {},
  );
}
