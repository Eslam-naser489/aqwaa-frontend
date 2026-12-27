import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../domain/media.dart';
import 'native.dart' if (dart.library.js_interop) 'browser.dart';
export 'native.dart'
    if (dart.library.js_interop) 'browser.dart'
    show localVideo;

final MediaStorage mediaStorage = LocalStorage();

Future<(String, Uint8List)?> pickMediaBytes(MediaKind kind) async {
  final extensions = switch (kind) {
    MediaKind.video => ['mp4'],
    MediaKind.pdf => ['pdf'],
    MediaKind.image => ['png', 'jpg', 'jpeg'],
  };
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: extensions,
  );
  if (file == null) return null;
  final size = await file.length();
  final ext = file.name.split('.').last.toLowerCase();
  if (size == null ||
      size > MediaRef.limit(kind) ||
      !extensions.contains(ext)) {
    throw const FormatException();
  }
  final data = await file.readAsBytes();
  if (!MediaRef.accepts(kind, data)) throw const FormatException();
  return (file.name, data);
}

Future<MediaRef?> importMedia(MediaKind kind) async {
  final selected = await pickMediaBytes(kind);
  if (selected == null) return null;
  final (name, data) = selected;
  final ext = name.split('.').last.toLowerCase();
  final id =
      '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 30)}.$ext';
  await mediaStorage.write(id, data);
  return MediaRef(id, name, kind);
}
