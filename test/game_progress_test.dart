import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subraventure_app/achievement_screen.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/map_screen.dart';

class _Preferences extends Fake implements SharedPreferencesAsync {
  _Preferences(this.disk);
  final Map<String, String> disk;
  final beforeWrite = ValueNotifier<Future<void> Function()?>(null);

  @override
  Future<String?> getString(String key) async => disk[key];

  @override
  Future<void> setString(String key, String value) async {
    await beforeWrite.value?.call();
    disk[key] = value;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<String, String> disk;
  late _Preferences preferences;
  const result = GameResult(4, 5, [
    AnswerAttempt('simulate', 0, 'wrong choice', false),
    AnswerAttempt('simulate', 0, '10', true),
    AnswerAttempt('play', 0, 'No regrouping', false, mistakes: 1),
    AnswerAttempt('play', 0, 'Regroup', true, mistakes: 1, earnedStars: 2),
  ]);

  setUp(() async {
    disk = {};
    preferences = _Preferences(disk);
    await GameProgress.initialize(preferences: preferences);
  });

  testWidgets(
    'Reload restores map unlocks, earned badges, scores, and attempts',
    (tester) async {
      await tester.runAsync(() async {
        GameProgress.recordCompletion('place_value', result);
        await GameProgress.flush();
        GameProgress.results.clear();
        await GameProgress.initialize(preferences: _Preferences(disk));
      });

      final restored = GameProgress.results['place_value']!;
      expect(restored.firstTryCorrect, 4);
      expect(restored.total, 5);
      expect(restored.simulateStars, 2);
      expect(restored.playStars, 2);
      expect(restored.totalStars, 4);
      expect(
        restored.attempts.map((attempt) => attempt.toJson()).toList(),
        result.attempts.map((attempt) => attempt.toJson()).toList(),
      );
      await tester.pumpWidget(
        const MaterialApp(home: MapScreen(unlockAllSessions: false)),
      );
      expect(find.byKey(const ValueKey('session-lock-2')), findsNothing);
      expect(find.byKey(const ValueKey('session-lock-3')), findsOneWidget);
      expect(
        tester
            .widget<GestureDetector>(
              find.byKey(const ValueKey('map-session-2')),
            )
            .onTap,
        isNotNull,
      );

      await tester.runAsync(() async {
        GameProgress.recordCompletion('regrouping', result);
        await GameProgress.flush();
        GameProgress.results.clear();
        await GameProgress.initialize(preferences: _Preferences(disk));
      });
      await tester.pumpWidget(
        const MaterialApp(
          home: MapScreen(key: ValueKey('reloaded'), unlockAllSessions: false),
        ),
      );
      expect(find.byKey(const ValueKey('session-lock-2')), findsNothing);
      expect(find.byKey(const ValueKey('session-lock-3')), findsNothing);
      expect(find.byKey(const ValueKey('session-lock-4')), findsOneWidget);
      await tester.pumpWidget(const MaterialApp(home: AchievementScreen()));
      expect(
        find.bySemanticsLabel('Place Value achievement earned'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Regrouping achievement earned'),
        findsOneWidget,
      );
      expect(find.text('2 of 8 badges earned'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  test(
    'First-time startup stays empty and completed zero scores survive reload',
    () async {
      expect(GameProgress.results, isEmpty);
      GameProgress.recordCompletion('place_value', const GameResult(0, 5, []));
      await GameProgress.flush();
      await GameProgress.initialize(preferences: _Preferences(disk));
      expect(GameProgress.results['place_value']!.firstTryCorrect, 0);
    },
  );

  test(
    'An invalid saved lesson does not erase other completed lessons',
    () async {
      disk[GameProgress.storageKey] = jsonEncode({
        'version': 1,
        'results': {
          'place_value': result.toJson(),
          'regrouping': {'firstTryCorrect': 99, 'total': 5, 'attempts': []},
          'broken_attempts': {
            'firstTryCorrect': 1,
            'total': 5,
            'attempts': ['invalid'],
          },
        },
      });
      await GameProgress.initialize(preferences: _Preferences(disk));
      expect(GameProgress.results.keys, ['place_value']);
    },
  );

  test('Corrupt saved data does not stop startup or later saving', () async {
    disk[GameProgress.storageKey] = 'broken json';
    await GameProgress.initialize(preferences: _Preferences(disk));
    expect(GameProgress.results, isEmpty);
    GameProgress.recordCompletion('place_value', result);
    await GameProgress.flush();
    await GameProgress.initialize(preferences: _Preferences(disk));
    expect(GameProgress.results.keys, ['place_value']);
  });

  test('Rapid completions save in order and preserve both lessons', () async {
    final firstWrite = Completer<void>();
    var writes = 0;
    preferences.beforeWrite.value = () async {
      if (writes++ == 0) await firstWrite.future;
    };
    GameProgress.recordCompletion('place_value', result);
    GameProgress.recordCompletion('regrouping', result);
    await Future<void>.value();
    expect(writes, 1);
    firstWrite.complete();
    await GameProgress.flush();
    expect(writes, 2);
    await GameProgress.initialize(preferences: _Preferences(disk));
    expect(GameProgress.results.keys, ['place_value', 'regrouping']);
  });

  test('One failed write does not stop subsequent progress saves', () async {
    preferences.beforeWrite.value = () async =>
        throw StateError('Storage temporarily unavailable');
    GameProgress.recordCompletion('place_value', result);
    await GameProgress.flush();
    preferences.beforeWrite.value = null;
    GameProgress.recordCompletion('regrouping', result);
    await GameProgress.flush();
    await GameProgress.initialize(preferences: _Preferences(disk));
    expect(GameProgress.results.keys, ['place_value', 'regrouping']);
  });
}
