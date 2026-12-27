import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;
import 'package:video_player/video_player.dart';

import '../domain/media.dart';

class LocalStorage implements MediaStorage {
  Future<web.Cache> get _cache =>
      web.window.caches.open('aqwaa-content-v1').toDart;
  JSString _key(String id) => '/aqwaa-content/${Uri.encodeComponent(id)}'.toJS;
  @override
  Future<Uint8List> read(String id) async {
    final response = await (await _cache).match(_key(id)).toDart;
    if (response == null) throw StateError('Missing media');
    return (await response.arrayBuffer().toDart).toDart.asUint8List();
  }

  @override
  Future<void> write(String id, Uint8List bytes) async {
    await (await _cache).put(_key(id), web.Response(bytes.toJS)).toDart;
  }

  @override
  Future<void> remove(String id) async {
    await (await _cache).delete(_key(id)).toDart;
  }
}

Future<(VideoPlayerController, void Function())> localVideo(String id) async {
  final bytes = await LocalStorage().read(id);
  return videoBytes(bytes);
}

(VideoPlayerController, void Function()) videoBytes(Uint8List bytes) {
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'video/mp4'),
  );
  final url = web.URL.createObjectURL(blob);
  return (
    VideoPlayerController.networkUrl(Uri.parse(url)),
    () => web.URL.revokeObjectURL(url),
  );
}
