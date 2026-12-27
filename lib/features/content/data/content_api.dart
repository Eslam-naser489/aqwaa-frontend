import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:video_player/video_player.dart';

import '../domain/media.dart';
import 'files.dart';
import 'remote_video.dart' if (dart.library.js_interop) 'remote_video_web.dart';

typedef ContentRow = Map<String, dynamic>;

class ContentApi {
  final Dio api;
  const ContentApi(this.api);

  Future<List<ContentRow>> courses() async {
    final items = <ContentRow>[];
    const size = 100;
    while (true) {
      final response = await api.get<List>(
        'sample-library',
        queryParameters: {'skip': items.length, 'take': size},
      );
      final page = response.data!.cast<ContentRow>();
      items.addAll(page);
      if (page.length < size) return items;
    }
  }

  Future<String> _save(String path, String? id, ContentRow body) async {
    final response = id == null
        ? await api.post<ContentRow>(path, data: body)
        : await api.put<ContentRow>('$path/$id', data: body);
    return response.data!['id'] as String;
  }

  Future<String> saveCourse(String? id, ContentRow body) =>
      _save('sample-library', id, body);
  Future<String> saveLesson(String cid, String? lid, ContentRow body) =>
      _save('sample-library/$cid/units', lid, body);
  Future<void> deleteCourse(String id) async {
    await api.delete('sample-library/$id');
  }

  Future<void> deleteLesson(String cid, String lid) async {
    await api.delete('sample-library/$cid/units/$lid');
  }

  Future<void> access(String cid, String email, bool enabled) async {
    await api.put(
      'sample-library/$cid/rights',
      data: {'email': email, 'enabled': enabled},
    );
  }

  Future<ContentRow?> pick(String cid, MediaKind kind) async {
    final selection = await pickMediaBytes(kind);
    if (selection == null) return null;
    final (name, bytes) = selection;
    return upload(cid, name, bytes);
  }

  Future<ContentRow> upload(String cid, String name, Uint8List bytes) async {
    final body = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: name),
    });
    final res = await api.post<ContentRow>(
      'sample-library/$cid/objects',
      data: body,
      options: Options(
        sendTimeout: const Duration(minutes: 10),
        receiveTimeout: const Duration(minutes: 2),
      ),
    );
    return res.data!;
  }

  Future<Uint8List> bytes(String cid, String id) async {
    final response = await api.get<List<int>>(
      'sample-library/$cid/objects/$id',
      options: Options(
        responseType: ResponseType.bytes,
        receiveTimeout: const Duration(minutes: 5),
      ),
    );
    final data = response.data!;
    return data is Uint8List ? data : Uint8List.fromList(data);
  }

  Future<(VideoPlayerController, void Function())> video(
    String cid,
    String id,
  ) =>
      remoteVideo(api, 'sample-library/$cid/objects/$id', () => bytes(cid, id));
}
