import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_controller.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_lesson.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';

import 'support/practice_zone_i_preferences.dart';

void main() {
  late PracticeZoneIController c;
  late MemoryPracticePreferences prefs;
  setUp(() async {
    GameProgress.results.clear();
    prefs = MemoryPracticePreferences();
    c = PracticeZoneIController(preferences: prefs);
    await c.initialize();
  });
  tearDown(() async {
    await c.flush();
    c.dispose();
  });
  void open(int card) {
    // This fixture tests the activity after its prerequisites.

    c.stageAccess.observe(PracticeStage.explore.index);
    c.selectStage(PracticeStage.explore);
    c.selectChallenge(card);
    c.startChallenge();
  }

  test(
    'All supplied guide questions and exact teacher dialogue are retained',
    () {
      expect(practiceZoneILesson.simulate.map((q) => q.answer), [
        '53',
        '36',
        '23',
        '48',
        '43',
        '55',
      ]);
      expect(practiceZoneILesson.play.map((q) => q.answer), [
        '53',
        '36',
        '23',
        '48',
        '43',
        '55',
      ]);
      expect(c.narration, practiceZoneILesson.learn[0]);
      c.next();
      expect(c.narration, practiceZoneILesson.learn[1]);
      c.next();
      expect(c.narration, practiceZoneILesson.exploreDialogue.single);
    },
  );
  test('Easy starts with exactly 57 and removes four ones to make 53', () {
    open(0);
    expect(c.workspace.tens, 5);
    expect(c.workspace.ones, 7);
    c.tapTen(0);
    expect(c.workspace.tens, 5);
    for (var i = 0; i < 4; i++) {
      c.tapOne(i);
    }
    c.tapOne(0);
    expect(c.workspace.ones, 3);
    c.submitExplore();
    expect(c.workspace.solved, isTrue);
    expect(c.attempts, isEmpty);
    expect(c.score, 0);
  });
  test('Medium subtracts two ones and three tens leaving 36', () {
    open(1);
    c.tapTen(0);
    expect(c.workspace.tens, 6);
    c.tapOne(0);
    c.tapOne(1);
    for (var i = 0; i < 3; i++) {
      c.tapTen(i);
    }
    expect(c.workspace.tens, 3);
    expect(c.workspace.ones, 6);
    c.submitExplore();
    expect(c.workspace.solved, isTrue);
  });
  test(
    'Challenge exchanges the selected rod and removes nine ones and one ten',
    () {
      open(2);
      c.tapOne(0);
      expect(c.workspace.ones, 2);
      c.tapTen(3);
      expect(c.workspace.exchangedRod, 3);
      expect(c.workspace.tens, 3);
      expect(c.workspace.ones, 12);
      c.tapTen(0);
      expect(c.workspace.tens, 3);
      for (var i = 0; i < 9; i++) {
        c.tapOne(i);
      }
      c.tapTen(0);
      expect(c.workspace.tens, 2);
      expect(c.workspace.ones, 3);
      c.submitExplore();
      expect(c.workspace.solved, isTrue);
      expect(c.completedCards, {2});
    },
  );
  test(
    'No solution reveal before an attempt and reset preserves completion',
    () {
      open(0);
      c.showExplanation();
      expect(c.workspace.explanation, isFalse);
      c.submitExplore();
      expect(c.workspace.tries, 0);
      c.typeDigit(2);
      c.typeDigit(2);
      c.submitExplore();
      expect(c.workspace.tries, 1);
      expect(c.workspace.solved, isFalse);
      c.showExplanation();
      expect(c.workspace.explanation, isTrue);
      c.clearInput();
      c.typeDigit(5);
      c.typeDigit(3);
      c.submitExplore();
      c.resetBlocks();
      expect(c.workspace.ones, 7);
      expect(c.workspace.solved, isFalse);
      expect(c.completedCards, {0});
    },
  );
  test('All six questions are recorded per stage with a thirty-star cap', () {
    // This fixture tests the activity after its prerequisites.

    c.stageAccess.observe(PracticeStage.simulate.index);
    c.selectStage(PracticeStage.simulate);
    for (var stage = 0; stage < 2; stage++) {
      for (var i = 0; i < 6; i++) {
        expect(c.questionIndex, i);
        c.answer(c.question.answer);
        final count = c.attempts.length;
        c.answer(c.question.answer);
        expect(c.attempts.length, count);
        if (i == 5) {
          expect(c.extraPractice, isTrue);
          expect(c.attempts.last.earnedStars, isNull);
        }
        c.next();
      }
    }
    expect(c.stage, PracticeStage.complete);
    expect(c.correctAnswers, 12);
    expect(c.score, 30);
    expect(GameProgress.results['practice_zone_i']!.totalStars, 30);
    expect(GameProgress.results['practice_zone_i']!.firstTryCorrect, 5);
  });
  test('Retries reduce only the current question award and reload preserves blocks', () async {
    // This fixture tests the activity after its prerequisites.

    c.stageAccess.observe(PracticeStage.simulate.index);
    c.selectStage(PracticeStage.simulate);
    c.answer('00');
    c.answer('00');
    c.answer('53');
    expect(c.score, 1);
    open(2);
    c.tapTen(2);
    c.tapOne(0);
    await c.flush();
    final restored = PracticeZoneIController(preferences: prefs);
    await restored.initialize();
    expect(restored.workspace.exchangedRod, 2);
    expect(restored.workspace.ones, 11);
    expect(restored.score, 1);
    expect(restored.attempts, hasLength(3));
    restored.dispose();
  });
  test('A damaged draft does not erase completed lessons', () async {
    prefs.disk[PracticeZoneIController.storageKey] = 'bad json';
    GameProgress.results['regrouping'] = const GameResult(5, 5, []);
    final restored = PracticeZoneIController(preferences: prefs);
    await restored.initialize();
    expect(restored.ready, isTrue);
    expect(restored.stage, PracticeStage.learn);
    expect(GameProgress.results, contains('regrouping'));
    restored.dispose();
  });
}
