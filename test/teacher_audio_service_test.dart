import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';

import 'support/fake_teacher_player.dart';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/shared/teacher_audio_service.dart';

class MemoryAudioBundle extends CachingAssetBundle {
  final entries = <String, List<String>>{
    'First.': ['audio/session4/first.mp3'],
    'Second.': ['audio/session4/second.mp3'],
    'First. Second.': ['audio/session4/first.mp3', 'audio/session4/second.mp3'],
    'Missing.': ['audio/session4/missing.mp3'],
  };
  Completer<void>? gate;

  @override
  Future<ByteData> load(String key) async {
    if (gate != null) await gate!.future;
    if (key == 'assets/audio/narration_index.json') {
      return ByteData.sublistView(
        Uint8List.fromList(utf8.encode(jsonEncode(entries))),
      );
    }
    if (key.endsWith('missing.mp3')) throw StateError('Missing asset');
    return ByteData(10);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Narration activity follows playback, pause, resume and disposal',
    () async {
      final service = TeacherAudioService(
        volume: .58,
        player: FakeTeacherPlayer(),
        bundle: MemoryAudioBundle(),
      );
      await service.play('First.');
      expect(TeacherAudioService.narrationActive.value, isTrue);
      await service.pause();
      expect(TeacherAudioService.narrationActive.value, isFalse);
      await service.resume();
      expect(TeacherAudioService.narrationActive.value, isTrue);
      service.dispose();
      expect(TeacherAudioService.narrationActive.value, isFalse);
      await Future<void>.delayed(Duration.zero);
    },
  );

  test(
    'corrected math and quotation text still finds legacy narration',
    () async {
      final bundle = MemoryAudioBundle();
      bundle.entries['What is 52 \u00e2\u02c6\u2019 27?'] = [
        'audio/session4/first.mp3',
      ];
      bundle.entries['Choose “Regroup” or “No regrouping”.'] = [
        'audio/session4/second.mp3',
      ];
      final player = FakeTeacherPlayer();
      final service = TeacherAudioService(
        volume: 1,
        player: player,
        bundle: bundle,
      );
      await service.play('What is 52 − 27?');
      expect(player.calls.last, 'play:audio/session4/first.mp3');
      await service.play('Choose "Regroup" or "No regrouping".');
      expect(player.calls.last, 'play:audio/session4/second.mp3');
      service.dispose();
      await Future<void>.delayed(Duration.zero);
    },
  );

  test(
    'plays clips once in order, respects volume, pauses and replays',
    () async {
      final player = FakeTeacherPlayer();
      final service = TeacherAudioService(
        volume: .42,
        player: player,
        bundle: MemoryAudioBundle(),
      );
      await service.play('First. Second.');
      expect(service.speaking, isTrue);
      expect(player.appliedVolume, .42);
      expect(player.appliedRelease, ReleaseMode.stop);
      await service.pause();
      expect(service.paused, isTrue);
      expect(service.speaking, isFalse);
      await service.resume();
      expect(service.speaking, isTrue);
      player.completion.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(player.calls.last, 'play:audio/session4/second.mp3');
      player.completion.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(service.speaking, isFalse);
      expect(
        player.calls.where((call) => call.startsWith('play:')),
        hasLength(2),
      );
      await service.replay();
      expect(player.calls.last, 'play:audio/session4/first.mp3');
      service.dispose();
      await Future<void>.delayed(Duration.zero);
      expect(player.calls.sublist(player.calls.length - 2), [
        'stop',
        'dispose',
      ]);
    },
  );

  test(
    'rapid requests cancel stale playback and stop before replacement',
    () async {
      final player = FakeTeacherPlayer();
      final bundle = MemoryAudioBundle()..gate = Completer<void>();
      final service = TeacherAudioService(
        volume: 1,
        player: player,
        bundle: bundle,
      );
      final first = service.play('First.');
      await Future<void>.delayed(Duration.zero);
      final second = service.play('Second.');
      bundle.gate!.complete();
      await Future.wait([first, second]);
      expect(player.calls.where((call) => call.startsWith('play:')), [
        'play:audio/session4/second.mp3',
      ]);
      expect(player.calls[player.calls.length - 2], 'stop');
      service.dispose();
      await Future<void>.delayed(Duration.zero);
    },
  );

  test(
    'missing clips and unmapped narration never crash or read partial text',
    () async {
      final player = FakeTeacherPlayer();
      final service = TeacherAudioService(
        volume: 1,
        player: player,
        bundle: MemoryAudioBundle(),
      );
      await service.play('Missing.');
      expect(service.unavailable, isTrue);
      await service.play('First. Unmapped.');
      expect(service.unavailable, isTrue);
      expect(player.calls.where((call) => call.startsWith('play:')), isEmpty);
      await service.play('First.');
      expect(service.unavailable, isFalse);
      expect(service.speaking, isTrue);
      service.dispose();
      await Future<void>.delayed(Duration.zero);
    },
  );

  test(
    'zero volume and mute suppress playback; backgrounding pauses and resumes it',
    () async {
      for (final volume in [0.0, .58]) {
        final player = FakeTeacherPlayer();
        final service = TeacherAudioService(
          volume: volume,
          player: player,
          bundle: MemoryAudioBundle(),
        );
        if (volume > 0) service.muted = true;
        await service.play('First.');
        expect(player.calls.where((call) => call.startsWith('play:')), isEmpty);
        service.dispose();
        await Future<void>.delayed(Duration.zero);
      }
      final player = FakeTeacherPlayer();
      final service = TeacherAudioService(
        volume: 1,
        player: player,
        bundle: MemoryAudioBundle(),
      );
      await service.play('First.');
      service.didChangeAppLifecycleState(AppLifecycleState.paused);
      await Future<void>.delayed(Duration.zero);
      expect(service.speaking, isFalse);
      expect(player.calls.last, 'pause');
      expect(service.paused, isTrue);
      service.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await Future<void>.delayed(Duration.zero);
      expect(service.speaking, isTrue);
      expect(player.calls.last, 'resume');
      service.dispose();
      await Future<void>.delayed(Duration.zero);
    },
  );

  test('another screen stops the previous teacher before playing', () async {
    final firstPlayer = FakeTeacherPlayer(), secondPlayer = FakeTeacherPlayer();
    final first = TeacherAudioService(
      volume: 1,
      player: firstPlayer,
      bundle: MemoryAudioBundle(),
    );
    final second = TeacherAudioService(
      volume: 1,
      player: secondPlayer,
      bundle: MemoryAudioBundle(),
    );
    await first.play('First.');
    await second.play('Second.');
    expect(first.speaking, isFalse);
    expect(firstPlayer.calls.last, 'stop');
    expect(second.speaking, isTrue);
    first.dispose();
    second.dispose();
    await Future<void>.delayed(Duration.zero);
  });
}
