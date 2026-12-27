import 'dart:typed_data';

enum MediaKind { video, image, pdf }

class MediaRef {
  final String id, name;
  final MediaKind kind;
  const MediaRef(this.id, this.name, this.kind);
  MediaRef.fromJson(Map<String, dynamic> j)
    : this(j['id'], j['name'], MediaKind.values.byName(j['kind']));
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'kind': kind.name};
  static int limit(MediaKind kind) =>
      (kind == MediaKind.video ? 100 : 10) * 1024 * 1024;
  static bool accepts(MediaKind kind, Uint8List data) {
    bool prefix(List<int> bytes, [int start = 0]) =>
        data.length >= start + bytes.length &&
        bytes.indexed.every((e) => e.$2 == data[e.$1 + start]);
    return data.length <= limit(kind) &&
        switch (kind) {
          MediaKind.pdf => prefix('%PDF-'.codeUnits),
          MediaKind.image =>
            prefix([137, 80, 78, 71, 13, 10, 26, 10]) ||
                prefix([255, 216, 255]),
          MediaKind.video => prefix('ftyp'.codeUnits, 4),
        };
  }
}

abstract interface class MediaStorage {
  Future<void> write(String id, Uint8List bytes);
  Future<Uint8List> read(String id);
  Future<void> remove(String id);
}
