import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/session4_content.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/session4_controller.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/session4_progress.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';

import 'support/session4_preferences.dart';

void completeSession4Explore(Session4Controller c) {
  for (var i = 0; i < 4; i++) {
    c.next();
  }
  for (var i = 0; i < 3; i++) {
    c.next();
  }
  c.tapTen(2);
  for (var i = 0; i < 8; i++) {
    c.tapOne(i);
  }
  c.tapTen(3);
  c.checkExplore();
  c.next();
}

void main() {
  late Session4Controller c;
  late MemorySession4Preferences preferences;
  setUp(() async {
    GameProgress.results.clear();
    preferences = MemorySession4Preferences();
    c = Session4Controller(
      store: Session4ProgressStore(preferences: preferences),
    );
    await c.initialize();
  });
  tearDown(() async {
    await c.store.flush();
    c.dispose();
  });

  test('Question data has the required answers and four unique choices', () {
    expect(session4Simulate.map((q) => q.question.answer), [
      '25',
      '14',
      '36',
      '3 tens',
      '25',
    ]);
    expect(session4Play.map((q) => q.question.answer), [
      '25',
      '27',
      '27',
      '27',
      '47',
    ]);
    for (final q in [...session4Simulate, ...session4Play]) {
      expect(q.question.options.toSet(), hasLength(4));
      expect(
        q.question.options.where((v) => v == q.question.answer),
        hasLength(1),
      );
    }
  });
  test(
    'Stages unlock in order and viewing the final Learn page completes Learn',
    () {
      expect(c.changeStage(BuildRegroupStage.play), isFalse);
      expect(c.changeStage(BuildRegroupStage.explore), isFalse);
      for (var i = 0; i < 3; i++) {
        c.next();
      }
      expect(c.learnCompleted, isTrue);
      expect(c.unlocked(BuildRegroupStage.explore), isTrue);
      expect(c.unlocked(BuildRegroupStage.simulate), isFalse);
      c.next();
      expect(c.stage, BuildRegroupStage.explore);
    },
  );
  test('43 minus 18 enforces exchange, eight ones, one selected ten, and checking 25', () {
    for (var i = 0; i < 4; i++) {
      c.next();
    }
    c.tapTen(0);
    expect(c.exchangedRod, isNull);
    for (var i = 0; i < 3; i++) {
      c.next();
    }
    c.tapOne(0);
    expect(c.removedOnes, isEmpty);
    c.tapTen(2);
    expect((c.tens, c.ones), (3, 13));
    c.tapTen(3);
    expect(c.removedTen, isNull);
    for (var i = 0; i < 8; i++) {
      c.tapOne(i);
    }
    c.tapOne(8);
    expect(c.removedOnes, hasLength(8));
    expect((c.tens, c.ones), (3, 5));
    c.tapTen(3);
    expect(c.removedTen, 3);
    expect((c.tens, c.ones), (2, 5));
    expect(c.canNext, isFalse);
    c.checkExplore();
    expect(c.exploreCompleted, isTrue);
    expect(c.unlocked(BuildRegroupStage.simulate), isTrue);
    expect(c.attempts, isEmpty);
    c.resetExplore();
    expect((c.tens, c.ones), (4, 3));
    expect(c.exploreCompleted, isTrue);
  });
  test(
    'Retries, hints, and replay preserve answer history and the 3/2/1 rule',
    () {
      completeSession4Explore(c);
      final choices = c.choices;
      final wrong = choices.firstWhere((v) => v != c.question.question.answer);
      c.answer(wrong);
      expect(c.hintText, c.question.firstHint);
      c.hint();
      c.replay();
      expect(c.attempts, hasLength(1));
      expect(c.selected, wrong);
      expect(c.choices, choices);
      c.answer(wrong);
      expect(c.hintText, c.question.correctiveExplanation);
      c.answer(c.question.question.answer);
      expect(c.score, 1);
      final count = c.attempts.length;
      c.answer(c.question.question.answer);
      expect(c.attempts.length, count);
      c.dismissResult();
      expect(c.mistakes, 0);
      c.answer(c.question.question.answer);
      expect(c.score, 4);
    },
  );
  test('Reload preserves stage, blocks, completed stages, and unfinished responses', () async {
    completeSession4Explore(c);
    final wrong = c.choices.firstWhere((v) => v != c.question.question.answer);
    c.answer(wrong);
    await c.store.flush();
    final restored = Session4Controller(
      store: Session4ProgressStore(
        preferences: MemorySession4Preferences(preferences.disk),
      ),
    );
    await restored.initialize();
    expect(restored.stage, BuildRegroupStage.simulate);
    expect(restored.selected, wrong);
    expect(restored.mistakes, 1);
    expect(restored.exploreCompleted, isTrue);
    expect((restored.tens, restored.ones), (2, 5));
    restored.dispose();
  });
  test(
    'Completion saves 30 stars and reset preserves the completed map record',
    () async {
      completeSession4Explore(c);
      for (var stage = 0; stage < 2; stage++) {
        for (var i = 0; i < 5; i++) {
          c.answer(c.question.question.answer);
          c.dismissResult();
        }
      }
      expect(c.stage, BuildRegroupStage.complete);
      expect(c.correctAnswers, 10);
      expect(c.attempts, hasLength(10));
      expect(c.score, 30);
      for (final stage in BuildRegroupStage.values) {
        expect(c.changeStage(stage), isTrue);
        expect(c.score, 30);
      }
      final saved = GameProgress.results['build_and_regroup_ii']!;
      expect(saved.simulateStars, 15);
      expect(saved.playStars, 15);
      await c.store.flush();
      final restored = Session4Controller(
        store: Session4ProgressStore(
          preferences: MemorySession4Preferences(preferences.disk),
        ),
      );
      await restored.initialize();
      expect(restored.stage, BuildRegroupStage.learn);
      expect(restored.score, 30);
      restored.dispose();
      c.resetSession();
      expect(c.attempts, isEmpty);
      expect(GameProgress.results['build_and_regroup_ii']!.totalStars, 30);
    },
  );
  test('A failed save is reported without clearing another session', () async {
    GameProgress.results['place_value'] = const GameResult(0, 5, []);
    preferences.failWrites = true;
    c.next();
    expect(await c.store.flush(), isFalse);
    expect(GameProgress.results.containsKey('place_value'), isTrue);
    preferences.failWrites = false;
    c.save();
    expect(await c.store.flush(), isTrue);
  });
}
