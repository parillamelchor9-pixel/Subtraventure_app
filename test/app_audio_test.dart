import 'package:subraventure_app/player_profile.dart';

import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/app_audio.dart';
import 'package:subraventure_app/main.dart';
import 'package:subraventure_app/app_settings.dart';
import 'package:subraventure_app/games/shared/teacher_audio_service.dart';

import 'support/fake_teacher_player.dart';

class _SlowPlayer extends FakeTeacherPlayer {
  final ready = Completer<void>();
  @override
  Future<void> setAudioContext(AudioContext context) async {
    await ready.future;
    await super.setAudioContext(context);
  }
}

void main() {
  setUp(
    () => PlayerProfiles.current.value = const PlayerProfile(
      avatar: 'liam',
      age: 7,
    ),
  );
  tearDown(() => PlayerProfiles.current.value = null);
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<FakeTeacherPlayer> players;
  late AppAudio audio;

  setUp(() async {
    players = [];
    await AppSettings.save([.65, .65, .58]);
    TeacherAudioService.narrationActive.value = false;
    audio = AppAudio(
      createPlayer: () {
        final player = FakeTeacherPlayer();
        players.add(player);
        return player;
      },
    );
  });
  tearDown(() async {
    await audio.stop();
    TeacherAudioService.narrationActive.value = false;
    await AppSettings.save([.65, .65, .58]);
  });

  test('Session cheer uses sound volume, stops, and respects mute', () async {
    audio.selectScene(AppMusic.none);
    await audio.start();
    await audio.celebrate();
    final effect = players.single;
    expect(effect.calls.where((c) => c.startsWith('play:')), [
      'play:${AppAudio.celebrationAsset}',
    ]);
    expect(effect.appliedVolume, closeTo(.65 * .65, .001));
    expect(effect.appliedRelease, ReleaseMode.stop);
    await audio.stopCelebration();
    expect(effect.calls.last, 'stop');
    await AppSettings.save([0, .65, .58]);
    await audio.celebrate();
    expect(effect.calls.where((c) => c.startsWith('play:')).length, 1);
  });

  test('Music loops once and ducks while narration is speaking', () async {
    await audio.start();
    final music = players.single;
    expect(music.appliedRelease, ReleaseMode.loop);
    expect(music.appliedContext!.android.audioFocus, AndroidAudioFocus.none);
    expect(music.appliedVolume, closeTo(.65 * .24, .0001));
    TeacherAudioService.narrationActive.value = true;
    await audio.flush();
    expect(music.appliedVolume, closeTo(.65 * .24 * .25, .0001));
    TeacherAudioService.narrationActive.value = false;
    await audio.flush();
    await audio.start();
    expect(music.appliedVolume, closeTo(.65 * .24, .0001));
    expect(music.calls.where((call) => call.startsWith('play:')), [
      'play:${AppAudio.mainMusicAsset}',
    ]);
  });

  test('Music slider previews, cancels, and saves a silent value', () async {
    await audio.start();
    final music = players.single;
    audio.previewVolumes([.65, 0, .58]);
    await audio.flush();
    expect(music.calls.last, 'pause');
    expect(AppSettings.values[1], .65);
    audio.clearPreview();
    await audio.flush();
    expect(music.calls.last, 'resume');
    await AppSettings.save([.65, 0, .58]);
    await audio.flush();
    expect(music.calls.last, 'pause');
  });

  test('Click respects sound volume without restarting the music', () async {
    await audio.start();
    await audio.click();
    final music = players.first, effects = players.last;
    expect(effects.calls.last, 'play:audio/game/tap.wav');
    expect(effects.appliedVolume, closeTo(.65 * .20, .0001));
    await AppSettings.save([0, .65, .58]);
    await audio.flush();
    expect(effects.appliedVolume, 0);
    final playCount = effects.calls.where((c) => c.startsWith('play:')).length;
    await audio.click();
    expect(effects.calls.where((c) => c.startsWith('play:')).length, playCount);
    expect(music.calls.where((c) => c.startsWith('play:')).length, 1);
  });

  test('Main and map have different themes; gameplay is quiet', () async {
    await audio.start();
    final music = players.single;
    audio.selectScene(AppMusic.map);
    await audio.flush();
    expect(music.calls.last, 'play:${AppAudio.mapMusicAsset}');
    audio.selectScene(AppMusic.none);
    await audio.flush();
    expect(music.calls.last, 'pause');
    audio.selectScene(AppMusic.map);
    await audio.flush();
    expect(music.calls.last, 'resume');
    audio.selectScene(AppMusic.main);
    await audio.flush();
    expect(music.calls.last, 'play:${AppAudio.mainMusicAsset}');
  });

  test(
    'Session entry awaits silence and volume changes cannot restart music',
    () async {
      audio.selectScene(AppMusic.map);
      await audio.start();
      final music = players.single;
      await audio.silenceMusic();
      expect(music.calls.last, 'pause');
      final plays = music.calls
          .where((call) => call.startsWith('play:'))
          .length;
      await AppSettings.save([.65, 1, .58]);
      await audio.flush();
      expect(
        music.calls.where((call) => call.startsWith('play:')).length,
        plays,
      );
      expect(music.calls.last, 'pause');
      audio.selectScene(AppMusic.map);
      await audio.flush();
      expect(music.calls.last, 'resume');
    },
  );

  test(
    'Backgrounding pauses music and effects; foregrounding resumes',
    () async {
      await audio.start();
      await audio.click();
      final music = players.first, effects = players.last;
      audio.didChangeAppLifecycleState(AppLifecycleState.paused);
      await audio.flush();
      expect(music.calls.last, 'pause');
      expect(effects.calls.last, 'stop');
      final previous = List.of(effects.calls);
      await audio.click();
      expect(effects.calls, previous);
      audio.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await audio.flush();
      expect(music.calls.last, 'resume');
    },
  );

  test('Stopping during audio setup cannot restart an old loop', () async {
    await audio.stop();
    final slow = _SlowPlayer();
    final fresh = FakeTeacherPlayer();
    var count = 0;
    audio = AppAudio(createPlayer: () => count++ == 0 ? slow : fresh);
    final starting = audio.start();
    await Future<void>.delayed(Duration.zero);
    final stopping = audio.stop();
    final restarting = audio.start();
    slow.ready.complete();
    await Future.wait([starting, stopping, restarting]);
    expect(slow.calls.where((c) => c.startsWith('play:')), isEmpty);
    expect(slow.calls, contains('dispose'));
    expect(fresh.calls.where((c) => c.startsWith('play:')).length, 1);
  });

  test('Changing screens during setup starts only the latest theme', () async {
    await audio.stop();
    final slow = _SlowPlayer();
    audio = AppAudio(createPlayer: () => slow);
    final starting = audio.start();
    await Future<void>.delayed(Duration.zero);
    audio.selectScene(AppMusic.map);
    slow.ready.complete();
    await starting;
    await audio.flush();
    expect(slow.calls.where((c) => c.startsWith('play:')), [
      'play:${AppAudio.mapMusicAsset}',
    ]);
  });

  test('Two distinct themes and the click add less than 1 MB', () {
    final main = File('assets/${AppAudio.mainMusicAsset}').readAsBytesSync();
    final map = File('assets/${AppAudio.mapMusicAsset}').readAsBytesSync();
    final click = File('assets/audio/game/tap.wav').readAsBytesSync();
    expect(main, isNot(map));
    expect(main.length + map.length + click.length, lessThan(1000000));
    expect(String.fromCharCodes(click.take(4)), 'RIFF');
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final old in [
      'correct.wav',
      'retry.wav',
      'complete.wav',
      'save.wav',
      'adventure_loop.mp3',
    ]) {
      expect(pubspec, isNot(contains(old)));
    }
  });

  testWidgets('Clicks only on main menu and sessions; music follows routes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await AppAudio.instance.stop();
    final created = <FakeTeacherPlayer>[];
    AppAudio.playerFactory = () {
      final player = FakeTeacherPlayer();
      created.add(player);
      return player;
    };
    addTearDown(() => AppAudio.playerFactory = FakeTeacherPlayer.new);
    int clicks() => created
        .expand((p) => p.calls)
        .where((c) => c == 'play:audio/game/tap.wav')
        .length;
    Future<void> press(Finder button) async {
      await tester.ensureVisible(button);
      await tester.pump();
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 650));
      await AppAudio.instance.flush();
    }

    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await AppAudio.instance.flush();
    final music = created.first;
    expect(music.calls, contains('play:${AppAudio.mainMusicAsset}'));
    await press(find.byTooltip('Settings'));
    expect(clicks(), 1);
    tester.widget<Slider>(find.byKey(const ValueKey('Music'))).onChanged!(.2);
    await tester.pump();
    await AppAudio.instance.flush();
    expect(music.appliedVolume, closeTo(.2 * .24, .0001));
    await press(find.byTooltip('Close settings'));
    expect(clicks(), 1);
    expect(music.appliedVolume, closeTo(.65 * .24, .0001));
    await press(find.byTooltip('Settings'));
    await press(find.byTooltip('Save settings'));
    expect(clicks(), 2);
    await press(find.byTooltip('Exit'));
    expect(clicks(), 3);
    await press(find.text('Stay'));
    expect(clicks(), 3);
    await press(find.byTooltip('Start'));
    expect(clicks(), 4);
    expect(music.calls.last, 'play:${AppAudio.mapMusicAsset}');
    final mapPlayCount = music.calls
        .where((c) => c == 'play:${AppAudio.mapMusicAsset}')
        .length;
    await press(find.byKey(const ValueKey('open-map-settings')));
    await press(find.byTooltip('Close settings'));
    expect(clicks(), 4);
    expect(
      music.calls.where((c) => c == 'play:${AppAudio.mapMusicAsset}').length,
      mapPlayCount,
    );
    await press(find.byKey(const ValueKey('map-session-1')));
    expect(clicks(), 5);
    expect(music.calls.last, 'pause');
    await press(find.byTooltip('Next'));
    expect(clicks(), 5);
    await press(find.byTooltip('Back to map'));
    expect(clicks(), 5);
    expect(music.calls.last, 'resume');
    await press(find.byKey(const ValueKey('open-achievements')));
    expect(music.calls.last, 'pause');
    await press(find.byKey(const ValueKey('achievement-back')));
    expect(music.calls.last, 'resume');
    expect(clicks(), 5);
    await press(find.byKey(const ValueKey('map-back-button')));
    expect(music.calls.last, 'play:${AppAudio.mainMusicAsset}');
    expect(clicks(), 5);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await AppAudio.instance.flush();
  });
}
