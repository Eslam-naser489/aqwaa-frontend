import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/theme.dart';
import 'common.dart';
import '../../content/data/files.dart';

class LessonPlayer extends StatefulWidget {
  final String id;
  final bool local;
  final Future<(VideoPlayerController, void Function())> Function()? remote;
  const LessonPlayer(this.id, {super.key, this.local = false, this.remote});
  @override
  State<LessonPlayer> createState() => _LessonPlayerState();
}

class _LessonPlayerState extends State<LessonPlayer> {
  VideoPlayerController? video;
  ChewieController? player;
  bool failed = false;
  VoidCallback? release;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final VideoPlayerController current;
      if (widget.local || widget.remote != null) {
        final source = await (widget.remote?.call() ?? localVideo(widget.id));
        if (!mounted) {
          source.$2();
          await source.$1.dispose();
          return;
        }
        current = source.$1;
        release = source.$2;
      } else {
        current = VideoPlayerController.asset(
          'assets/lessons/${widget.id}.mp4',
        );
      }
      video = current;
      await current.initialize().timeout(const Duration(seconds: 15));
      if (!mounted || current != video) return;
      player = ChewieController(
        videoPlayerController: current,
        aspectRatio: 16 / 9,
        showOptions: false,
        materialProgressColors: ChewieProgressColors(
          playedColor: gold,
          handleColor: gold,
        ),
        errorBuilder: (context, _) => Center(
          child: Text(
            context.t.videoError,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
      setState(() {});
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  void dispose() {
    player?.dispose();
    video?.dispose();
    release?.call();
    release = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 16 / 9,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: ColoredBox(
        color: navy,
        child: failed
            ? Center(
                child: TextButton(
                  onPressed: () {
                    video?.dispose();
                    release?.call();
                    release = null;
                    setState(() => failed = false);
                    load();
                  },
                  child: Text(
                    '${context.t.videoError} • ${context.t.retry}',
                    style: const TextStyle(color: gold),
                  ),
                ),
              )
            : player == null
            ? const Center(child: CircularProgressIndicator(color: gold))
            : Chewie(controller: player!),
      ),
    ),
  );
}
