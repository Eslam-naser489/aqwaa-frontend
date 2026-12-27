import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../learning/presentation/common.dart';
import '../domain/chat.dart';

class Conversation extends StatefulWidget {
  final String room, title;
  final ChatRepository chat;
  const Conversation(this.room, this.title, this.chat, {super.key});
  @override
  State<Conversation> createState() => _ConversationState();
}

class _ConversationState extends State<Conversation> {
  final input = TextEditingController();
  late final stream = widget.chat.watch(widget.room);
  bool get group => widget.room.startsWith('group-');
  Kind mode = Kind.question;
  int seconds = 0;
  Timer? timer;
  bool busy = false;
  @override
  void dispose() {
    timer?.cancel();
    input.dispose();
    super.dispose();
  }

  void stop() {
    timer?.cancel();
    setState(() {
      timer = null;
      seconds = 0;
    });
  }

  void record() {
    setState(() => seconds = 1);
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => seconds++);
      if (seconds >= 60) t.cancel();
    });
  }

  void notify(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> send(Kind kind, String text, {Uint8List? bytes}) async {
    if (text.trim().isEmpty || busy) return;
    setState(() => busy = true);
    try {
      final ok = await widget.chat.send(
        widget.room,
        Message(
          kind,
          [text.trim(), text.trim()],
          DateTime.now(),
          mine: true,
          bytes: bytes,
          seconds: seconds,
        ),
      );
      if (!mounted) return;
      if (!ok) {
        notify(context.t.failure);
        return;
      }
      if (kind == Kind.voice) {
        stop();
      } else if (bytes == null) {
        input.clear();
      }
    } catch (_) {
      if (mounted) notify(context.t.failure);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> attach(bool photo) async {
    try {
      final file = await FilePicker.pickFile(
        type: photo ? FileType.image : FileType.any,
      );
      if (file == null) return;
      final length = await file.length();
      if (!mounted) return;
      if (length == null || length > Message.attachmentLimit) {
        notify(context.t.limit);
        return;
      }
      final bytes = await file.readAsBytes();
      if (mounted) {
        await send(photo ? Kind.image : Kind.file, file.name, bytes: bytes);
      }
    } catch (_) {
      if (mounted) notify(context.t.fileError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Section(widget.title),
        Text(t.localChat),
        SizedBox(
          height: (MediaQuery.sizeOf(context).height * .42).clamp(180.0, 520.0),
          child: StreamBuilder<List<Message>>(
            stream: stream,
            builder: (context, snapshot) {
              if (snapshot.hasError) return Text(t.failure);
              final messages = snapshot.data;
              if (messages == null) {
                return const Center(child: CircularProgressIndicator());
              }
              if (messages.isEmpty) return Center(child: Text(t.noMessages));
              return ListView.separated(
                reverse: true,
                primary: false,
                itemCount: messages.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final m = messages[messages.length - 1 - i];
                  return Bubble(m, key: ObjectKey(m));
                },
              );
            },
          ),
        ),
        if (group)
          Wrap(
            spacing: 8,
            children: [
              for (final k in [Kind.question, Kind.discussion])
                ChoiceChip(
                  label: Text(k == Kind.question ? t.question : t.discussion),
                  selected: mode == k,
                  onSelected: (_) => setState(() => mode = k),
                ),
            ],
          ),
        if (timer == null) ...[
          TextField(
            controller: input,
            maxLength: 1000,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: t.message,
              counterText: '',
              suffixIcon: IconButton(
                tooltip: t.sendMessage,
                onPressed: busy
                    ? null
                    : () => send(group ? mode : Kind.text, input.text),
                icon: const Icon(Icons.send_rounded),
              ),
            ),
          ),
          Wrap(
            children: [
              IconButton(
                tooltip: t.attachPhoto,
                onPressed: () => attach(true),
                icon: const Icon(Icons.image_outlined),
              ),
              IconButton(
                tooltip: t.attachFile,
                onPressed: () => attach(false),
                icon: const Icon(Icons.attach_file),
              ),
              IconButton(
                tooltip: t.voice,
                onPressed: record,
                icon: const Icon(Icons.mic_none_rounded),
              ),
            ],
          ),
        ] else ...[
          Text(t.voiceInfo),
          Row(
            children: [
              TextButton(onPressed: stop, child: Text(t.cancel)),
              Expanded(
                child: Text(
                  '$seconds ${t.seconds}',
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                tooltip: t.sendMessage,
                onPressed: () => send(Kind.voice, t.voice),
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class Bubble extends StatelessWidget {
  final Message message;
  const Bubble(this.message, {super.key});
  @override
  Widget build(BuildContext context) {
    final m = message;
    final t = context.t;
    final tag = switch (m.kind) {
      Kind.question => t.question,
      Kind.announcement => t.announcement,
      Kind.discussion => t.discussion,
      _ => null,
    };
    return Align(
      alignment: m.mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: FractionallySizedBox(
        widthFactor: .84,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: m.mine ? navy : Theme.of(context).colorScheme.surface,
            border: Border.all(color: gold.withValues(alpha: .35)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: m.mine
                  ? Colors.white
                  : Theme.of(context).colorScheme.onSurface,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                if (tag != null)
                  Text(
                    tag,
                    style: const TextStyle(
                      color: gold,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                if (m.kind == Kind.voice)
                  DemoVoice(m.seconds)
                else if (m.bytes != null) ...[
                  if (m.kind == Kind.image)
                    Image.memory(
                      m.bytes!,
                      height: 100,
                      cacheWidth: 480,
                      errorBuilder: (_, _, _) => Text(t.fileError),
                    ),
                  Text(context.label(m.body)),
                  IconButton(
                    tooltip: t.showFile,
                    color: gold,
                    onPressed: () async {
                      try {
                        await FilePicker.saveFile(
                          fileName: m.body.first,
                          bytes: m.bytes!,
                        );
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(t.fileError)));
                        }
                      }
                    },
                    icon: const Icon(Icons.download_rounded),
                  ),
                ] else
                  Text(context.label(m.body)),
                Text(
                  TimeOfDay.fromDateTime(m.time).format(context),
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DemoVoice extends StatefulWidget {
  final int seconds;
  const DemoVoice(this.seconds, {super.key});
  @override
  State<DemoVoice> createState() => _DemoVoiceState();
}

class _DemoVoiceState extends State<DemoVoice>
    with SingleTickerProviderStateMixin {
  late final animation = AnimationController(
    vsync: this,
    duration: Duration(seconds: widget.seconds),
  );
  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (_, _) => Column(
      children: [
        Text(context.t.voice),
        Row(
          children: [
            IconButton(
              color: gold,
              tooltip: animation.isAnimating
                  ? context.t.pauseDemo
                  : context.t.playDemo,
              onPressed: () => setState(() {
                if (animation.isAnimating) {
                  animation.stop();
                } else {
                  animation.forward(
                    from: animation.isCompleted ? 0 : animation.value,
                  );
                }
              }),
              icon: Icon(
                animation.isAnimating ? Icons.pause : Icons.play_arrow,
              ),
            ),
            Expanded(
              child: LinearProgressIndicator(
                value: animation.value,
                color: gold,
              ),
            ),
            Text(' ${widget.seconds} ${context.t.seconds}'),
          ],
        ),
      ],
    ),
  );
}
