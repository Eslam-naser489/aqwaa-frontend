import 'dart:typed_data';

import '../../learning/domain/catalog.dart';

enum Kind { text, image, file, voice, announcement, question, discussion }

class Message {
  static const attachmentLimit = 5 * 1024 * 1024;
  final Kind kind;
  final Label body;
  final DateTime time;
  final bool mine;
  final Uint8List? bytes;
  final int seconds;
  const Message(
    this.kind,
    this.body,
    this.time, {
    this.mine = false,
    this.bytes,
    this.seconds = 0,
  });

  bool validFor(String room) {
    if (!mine || body.length != 2 || body.first.trim().isEmpty) return false;
    return switch (kind) {
      Kind.announcement => false,
      Kind.voice => seconds >= 1 && seconds <= 60 && bytes == null,
      Kind.file || Kind.image =>
        bytes != null && bytes!.isNotEmpty && bytes!.length <= attachmentLimit,
      Kind.question || Kind.discussion =>
        room.startsWith('group-') && body.first.length <= 1000 && bytes == null,
      Kind.text => body.first.length <= 1000 && bytes == null,
    };
  }
}

abstract interface class ChatRepository {
  Stream<List<Message>> watch(String room);
  Future<bool> send(String room, Message message);
  void dispose();
}
