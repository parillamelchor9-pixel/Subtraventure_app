import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Plays bundled MP3 narration without device TTS or runtime API requests.
class TeacherAudioService extends ChangeNotifier with WidgetsBindingObserver {
  static final narrationActive = ValueNotifier<bool>(false);
  @visibleForTesting
  static AudioPlayer Function() playerFactory = AudioPlayer.new;

  TeacherAudioService({
    required this.volume,
    AudioPlayer? player,
    AssetBundle? bundle,
    // Keep a public injection parameter without exposing the mutable player.
    // ignore: prefer_initializing_formals
  }) : _player = player,
       _bundle = bundle ?? rootBundle {
    WidgetsBinding.instance.addObserver(this);
  }

  AudioPlayer get _audio {
    final player = _player ??= playerFactory();
    _completion ??= player.onPlayerComplete.listen(
      (_) {
        if (!_disposed && (speaking || paused) && _position < _clips.length) {
          final request = _request;
          _enqueue(() async {
            if (_disposed || request != _request) return;
            _position++;
            await _start(request);
          });
        }
      },
      onError: (Object error) {
        speaking = paused = false;
        unavailable = true;
        _update();
      },
    );
    return player;
  }

  AudioPlayer? _player;
  final AssetBundle _bundle;
  final double volume;
  static TeacherAudioService? _active;

  /// Finish any pending setup, then silence the guide before a completion cheer.
  static Future<void> stopActive() async {
    await _pending;
    await _active?.stop();
  }

  StreamSubscription<void>? _completion;
  // One command queue across instances also prevents overlap between screens.
  static Future<void> _pending = Future.value();
  Map<String, dynamic>? _index;
  List<String> _clips = [];
  int _position = 0, _request = 0;
  bool _disposed = false;
  bool speaking = false, paused = false, unavailable = false, muted = false;
  String spokenText = '';
  // MP3 clips have no word timings; subtitles remain fully readable.
  int get wordStart => 0;
  int get wordEnd => 0;

  void _update() {
    narrationActive.value = _active?.speaking == true;
    if (!_disposed) notifyListeners();
  }

  Future<void> _enqueue(Future<void> Function() action) {
    _pending = _pending.then((_) async {
      try {
        await action();
      } catch (_) {
        speaking = paused = false;
        unavailable = true;
        _update();
      }
    });
    return _pending;
  }

  Future<void> speak(String text) => play(text);

  Future<void> play(String text) {
    final request = ++_request;
    _clips = [];
    _position = 0;
    spokenText = text;
    speaking = paused = false;
    _update();
    return _enqueue(() async {
      await _player?.stop();
      if (_disposed || request != _request) return;
      if (_active != null && _active != this) {
        final previous = _active!;
        previous._invalidate();
        await previous._player?.stop();
      }
      _active = this;
      unavailable = false;
      if (muted || volume <= 0) return;
      _index ??= jsonDecode(
        await _bundle.loadString('assets/audio/narration_index.json'),
      ) as Map<String, dynamic>;
      for (final entry in _index!.entries.toList()) {
        _index!.putIfAbsent(
          canonicalNarrationKey(entry.key),
          () => entry.value,
        );
      }
      if (_disposed || request != _request) return;
      final full = _lookup(text);
      final segments = full is List ? <String>[text] : splitNarration(text);
      final files = <String>[];
      for (final segment in segments) {
        final entry = _lookup(segment);
        if (entry is! List || entry.isEmpty) {
          unavailable = true;
          _update();
          return;
        }
        files.addAll(entry.cast<String>());
      }
      _clips = files;
      _position = 0;
      // Validate all clips before creating a native player or reading partial instructions.
      await Future.wait(
        files.toSet().map((path) => _bundle.load('assets/$path')),
      );
      if (_disposed || request != _request) return;
      await _audio.setReleaseMode(ReleaseMode.stop);
      await _audio.setVolume(volume.clamp(0, 1));
      await _start(request);
    });
  }

  Object? _lookup(String text) =>
      _index?[normalizeNarration(text)] ?? _index?[canonicalNarrationKey(text)];

  Future<void> _start(int request) async {
    if (_disposed || request != _request || paused) return;
    if (_position >= _clips.length) {
      speaking = false;
      _update();
      return;
    }
    final path = _clips[_position];
    if (_disposed || request != _request) return;
    await _audio.play(AssetSource(path));
    if (_disposed || request != _request) return;
    speaking = true;
    _update();
  }

  Future<void> pause() => _enqueue(() async {
    if (_player == null || !speaking) return;
    await _audio.pause();
    paused = true;
    speaking = false;
    _update();
  });

  Future<void> resume() => _enqueue(() async {
    if (_disposed || !paused || muted || volume <= 0) return;
    paused = false;
    await _audio.resume();
    speaking = true;
    _update();
  });

  Future<void> replay() => play(spokenText);

  Future<void> stop() {
    _invalidate();
    return _enqueue(() async {
      await _player?.stop();
    });
  }

  void _invalidate() {
    ++_request;
    _clips = [];
    speaking = paused = false;
    _update();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (paused) unawaited(resume());
    } else if (speaking) {
      unawaited(pause());
    }
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    if (_active == this) _active = null;
    unawaited(_completion?.cancel());
    unawaited(
      stop().then((_) async {
        try {
          await _player?.dispose();
        } catch (_) {
          /* Screen is already closed. */
        }
      }),
    );
    super.dispose();
  }
}

String normalizeNarration(String text) =>
    text.replaceAll(RegExp(r'\s+'), ' ').trim();

/// Old clips remain usable after fixing mis-decoded math and quotation marks.
String canonicalNarrationKey(String text) => normalizeNarration(
  text
      .replaceAll('\u00e2\u02c6\u2019', '\u2212')
      .replaceAll('\u00e2\u2013\u00a1', '\u25a1')
      .replaceAll('\u201c', '"')
      .replaceAll('\u201d', '"')
      .replaceAll('\u2019', "'"),
);

List<String> splitNarration(String text) =>
    normalizeNarration(text)
        .split(RegExp(r'(?<=[.!?])\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
