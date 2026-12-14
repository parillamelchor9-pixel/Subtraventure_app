import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeTeacherPlayer extends Fake implements AudioPlayer {
  @override
  Future<void> setAudioContext(AudioContext context) async {
    appliedContext = context;
  }

  AudioContext? appliedContext;
  final completion = StreamController<void>.broadcast();
  final calls = <String>[];
  double? appliedVolume;
  ReleaseMode? appliedRelease;
  @override
  Stream<void> get onPlayerComplete => completion.stream;
  @override
  Future<void> stop() async {
    calls.add('stop');
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
  }

  @override
  Future<void> resume() async {
    calls.add('resume');
  }

  @override
  Future<void> setVolume(double value) async {
    appliedVolume = value;
  }

  @override
  Future<void> setReleaseMode(ReleaseMode value) async {
    appliedRelease = value;
  }

  @override
  Future<void> play(
    Source source, {
    double? volume,
    double? balance,
    AudioContext? ctx,
    Duration? position,
    PlayerMode? mode,
  }) async {
    calls.add('play:${(source as AssetSource).path}');
  }

  @override
  Future<void> dispose() async {
    calls.add('dispose');
    await completion.close();
  }
}
