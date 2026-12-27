import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:video_player/video_player.dart';

import 'browser.dart';

Future<(VideoPlayerController, void Function())> remoteVideo(
  Dio api,
  String path,
  Future<Uint8List> Function() load,
) async => videoBytes(await load());
