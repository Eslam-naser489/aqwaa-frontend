import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../domain/media.dart';

Future<File> _file(String id, [Directory? directory]) async {
  if (!RegExp(r'^\d+-\d+\.(mp4|png|jpg|jpeg|pdf)$').hasMatch(id)) {
    throw const FormatException();
  }
  final root = directory ?? await getApplicationSupportDirectory();
  final dir = await Directory('${root.path}/aqwaa-content')
      .create(recursive: true);
  return File('${dir.path}/$id');
}

class LocalStorage implements MediaStorage {
  final Directory? directory;
  LocalStorage({this.directory});
  @override
  Future<Uint8List> read(String id) async =>
      (await _file(id, directory)).readAsBytes();
  @override
  Future<void> write(String id, Uint8List bytes) async {
    await (await _file(id, directory)).writeAsBytes(bytes, flush: true);
  }

  @override
  Future<void> remove(String id) async {
    final file = await _file(id, directory);
    if (await file.exists()) await file.delete();
  }
}

Future<(VideoPlayerController, void Function())> localVideo(String id) async =>
    (VideoPlayerController.file(await _file(id)), () {});
