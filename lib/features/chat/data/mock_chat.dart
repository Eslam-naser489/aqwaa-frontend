import 'dart:async';

import '../../learning/domain/catalog.dart';
import '../domain/chat.dart';

class MockChatRepository implements ChatRepository {
  void Function(String, Message)? onSent;
  void receive(String room, String text) {
    if (!_closed) _add(room, Message(Kind.text, [text, text], DateTime.now()));
  }

  final Json seed;
  MockChatRepository(this.seed);
  final _history = <String, List<Message>>{};
  final _updates = <String, StreamController<List<Message>>>{};
  final _timers = <Timer>{};
  static const maxAttachmentBytes = 20 * 1024 * 1024;
  int _attachmentBytes = 0;
  bool _closed = false;
  List<Message> _messages(String room) => _history.putIfAbsent(room, () {
    final group = room.startsWith('group-');
    return [
      Message(
        group ? Kind.announcement : Kind.text,
        List<String>.from(seed[group ? 'announcement' : 'greeting']),
        DateTime.now(),
      ),
    ];
  });
  StreamController<List<Message>> _room(String room) =>
      _updates.putIfAbsent(room, () => StreamController.broadcast());
  @override
  Stream<List<Message>> watch(String room) => Stream.multi((sink) {
    if (_closed) {
      sink.close();
      return;
    }
    final sub = _room(room).stream.listen(sink.add, onDone: sink.close);
    sink.onCancel = sub.cancel;
    sink.add(List.unmodifiable(_messages(room)));
  });
  void _add(String room, Message message) {
    final history = _messages(room)..add(message);
    if (history.length > 100) {
      _attachmentBytes -= history.removeAt(0).bytes?.length ?? 0;
    }
    _attachmentBytes += message.bytes?.length ?? 0;
    _room(room).add(List.unmodifiable(history));
  }

  @override
  Future<bool> send(String room, Message message) async {
    if (_closed ||
        !message.validFor(room) ||
        _attachmentBytes + (message.bytes?.length ?? 0) > maxAttachmentBytes) {
      return false;
    }
    _add(room, message);
    onSent?.call(room, message);
    late final Timer timer;
    timer = Timer(const Duration(milliseconds: 850), () {
      _timers.remove(timer);
      final reply = room.startsWith('group-') ? 'groupReply' : 'reply';
      _add(
        room,
        Message(Kind.text, List<String>.from(seed[reply]), DateTime.now()),
      );
    });
    _timers.add(timer);
    return true;
  }

  @override
  void dispose() {
    _closed = true;
    for (final timer in _timers) {
      timer.cancel();
    }
    for (final room in _updates.values) {
      room.close();
    }
    _history.clear();
    _updates.clear();
    _timers.clear();
  }
}
