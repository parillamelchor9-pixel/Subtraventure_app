import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';

import 'app_settings.dart';
import 'games/shared/teacher_audio_service.dart';

enum AppMusic { main, map, none }

/// Separate menu/map themes and explicitly requested navigation clicks.
class AppAudio with WidgetsBindingObserver {
  AppAudio({AudioPlayer Function()? createPlayer})
    : _createPlayer = createPlayer ?? (() => playerFactory());

  static final instance = AppAudio();
  @visibleForTesting
  static AudioPlayer Function() playerFactory = AudioPlayer.new;
  static const mainMusicAsset = 'audio/game/main_theme.mp3';
  static const mapMusicAsset = 'audio/game/map_theme.mp3';
  static const celebrationAsset = 'audio/game/yehey-kids.mp3';
  String? _effectAsset;
  double _effectGain = .20;
  final AudioPlayer Function() _createPlayer;
  AudioPlayer? _music, _effects;
  Future<void> _musicQueue = Future.value(), _effectsQueue = Future.value();
  List<double>? _preview;
  bool _started = false, _foreground = true;
  bool _musicPlaying = false, _reportedError = false;
  String? _loadedMusic;
  AppMusic _scene = AppMusic.main;
  int _generation = 0, _effectRequest = 0;

  static AudioContext get _mixingContext => AudioContext(
    android: const AudioContextAndroid(audioFocus: AndroidAudioFocus.none),
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
  );

  List<double> get _levels => _preview ?? AppSettings.values;
  String? get _requestedMusic => switch (_scene) {
    AppMusic.main => mainMusicAsset,
    AppMusic.map => mapMusicAsset,
    AppMusic.none => null,
  };

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (!_reportedError) {
        _reportedError = true;
        debugPrint('Game audio unavailable: $error');
      }
    }
  }

  Future<void> start() {
    if (_started) return _musicQueue;
    _started = true;
    _generation++;
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    AppSettings.changes.addListener(_settingsChanged);
    TeacherAudioService.narrationActive.addListener(_syncMusic);
    _syncMusic();
    return _musicQueue;
  }

  void selectScene(AppMusic scene) {
    _scene = scene;
    _syncMusic();
  }

  /// Complete the music pause before revealing a session, including launches
  /// from widgets embedded without the app's navigator observer.
  Future<void> silenceMusic() async {
    selectScene(AppMusic.none);
    // Pause immediately instead of waiting behind theme loading or volume
    // updates. The scene guards also cancel any in-flight theme start.
    await _guard(() async {
      await _music?.pause();
    });
    _musicPlaying = false;
  }

  void _settingsChanged() {
    _preview = null;
    _syncMusic();
    _syncEffectVolume();
  }

  void previewVolumes(List<double> values) {
    _preview = List.of(values);
    _syncMusic();
    _syncEffectVolume();
  }

  void clearPreview() {
    _preview = null;
    _syncMusic();
    _syncEffectVolume();
  }

  void _syncEffectVolume() {
    if (!_started) return;
    _effectsQueue = _effectsQueue.then(
      (_) => _guard(() async {
        final player = _effects;
        if (!_started || player == null) return;
        final volume = _levels[0] * _effectGain;
        await player.setVolume(volume);
        if (volume <= 0) await player.stop();
      }),
    );
  }

  void _syncMusic() {
    if (!_started) return;
    final generation = _generation;
    _musicQueue = _musicQueue.then(
      (_) => _guard(() async {
        if (!_started || generation != _generation) return;
        final asset = _requestedMusic;
        final volume =
            _levels[1] *
            .24 *
            (TeacherAudioService.narrationActive.value ? .25 : 1);
        if (!_foreground || volume <= 0 || asset == null) {
          if (_musicPlaying) await _music?.pause();
          _musicPlaying = false;
          return;
        }
        if (_music == null) {
          final player = _createPlayer();
          _music = player;
          await player.setAudioContext(_mixingContext);
          await player.setReleaseMode(ReleaseMode.loop);
        }
        if (!_started ||
            generation != _generation ||
            asset != _requestedMusic) {
          return;
        }
        final player = _music!;
        await player.setVolume(volume);
        if (_loadedMusic != asset) {
          _loadedMusic = null;
          _musicPlaying = false;
          await player.stop();
          if (!_started ||
              generation != _generation ||
              asset != _requestedMusic) {
            return;
          }
          await player.play(AssetSource(asset));
          if (!_started ||
              generation != _generation ||
              asset != _requestedMusic) {
            await player.stop();
            return;
          }
          _loadedMusic = asset;
        } else if (!_musicPlaying) {
          await player.resume();
        }
        if (_started && generation == _generation) _musicPlaying = true;
      }),
    );
  }

  /// Called only by the three main menu buttons and unlocked map sessions.
  Future<void> click() {
    return _playEffect('audio/game/tap.wav', .20);
  }

  /// A single cheer when a session finishes, separate from navigation clicks.
  Future<void> celebrate() => _playEffect(celebrationAsset, .65);

  Future<void> stopCelebration() {
    if (_effectAsset != celebrationAsset) return Future.value();
    _effectAsset = null;
    _effectRequest++;
    _effectsQueue = _effectsQueue.then(
      (_) => _guard(() async {
        await _effects?.stop();
      }),
    );
    return _effectsQueue;
  }

  Future<void> _playEffect(String asset, double gain) {
    if (!_started || !_foreground) return Future.value();
    _effectAsset = asset;
    _effectGain = gain;
    final request = ++_effectRequest;
    final generation = _generation;
    _syncMusic();
    _effectsQueue = _effectsQueue.then(
      (_) => _guard(() async {
        if (!_started ||
            !_foreground ||
            generation != _generation ||
            request != _effectRequest ||
            _levels[0] <= 0) {
          return;
        }
        if (_effects == null) {
          final player = _createPlayer();
          _effects = player;
          await player.setAudioContext(_mixingContext);
          await player.setReleaseMode(ReleaseMode.stop);
        }
        if (!_started ||
            !_foreground ||
            generation != _generation ||
            request != _effectRequest) {
          return;
        }
        if (asset == celebrationAsset) {
          await TeacherAudioService.stopActive();
        }
        if (!_started ||
            !_foreground ||
            generation != _generation ||
            request != _effectRequest) {
          return;
        }
        final player = _effects!;
        await player.stop();
        await player.setVolume(_levels[0] * gain);
        if (!_started ||
            !_foreground ||
            generation != _generation ||
            request != _effectRequest) {
          return;
        }
        if (_levels[0] <= 0) return;
        await player.play(AssetSource(asset));
      }),
    );
    return _effectsQueue;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncMusic();
    if (!_foreground) {
      _effectRequest++;
      _effectsQueue = _effectsQueue.then(
        (_) => _guard(() async {
          await _effects?.stop();
        }),
      );
    }
  }

  Future<void> flush() async {
    await _musicQueue;
    await _effectsQueue;
  }

  Future<void> stop() async {
    if (!_started) return;
    _started = false;
    _generation++;
    _effectRequest++;
    _preview = null;
    WidgetsBinding.instance.removeObserver(this);
    AppSettings.changes.removeListener(_settingsChanged);
    TeacherAudioService.narrationActive.removeListener(_syncMusic);
    final music = _music, effects = _effects;
    _music = _effects = null;
    _loadedMusic = null;
    _musicPlaying = false;
    _musicQueue = _musicQueue.then(
      (_) => _guard(() async {
        await music?.stop();
        await music?.dispose();
      }),
    );
    _effectsQueue = _effectsQueue.then(
      (_) => _guard(() async {
        await effects?.stop();
        await effects?.dispose();
      }),
    );
    await flush();
  }
}
