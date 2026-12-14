import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/game_catalog.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';

void main() {
  for (final lesson in lessons) {
    test(
      '${lesson.title} awards 15 Simulate + 15 Play = 30 for perfect answers',
      () {
        expect(lesson.scoredSimulate, hasLength(questionsPerAssessment));
        expect(lesson.scoredPlay, hasLength(questionsPerAssessment));
        final attempts = <AnswerAttempt>[
          for (var i = 0; i < lesson.scoredSimulate.length; i++)
            AnswerAttempt(
              'simulate',
              i,
              lesson.scoredSimulate[i].answer,
              true,
              mistakes: 0,
              earnedStars: 3,
            ),
          for (var i = 0; i < lesson.scoredPlay.length; i++)
            AnswerAttempt(
              'play',
              i,
              lesson.scoredPlay[i].answer,
              true,
              mistakes: 0,
              earnedStars: 3,
            ),
        ];
        final result = GameResult(5, 5, attempts);
        expect(result.simulateStars, 15);
        expect(result.playStars, 15);
        expect(result.totalStars, 30);
        final restored = GameResult.fromJson(result.toJson());
        expect(restored.simulateStars, 15);
        expect(restored.playStars, 15);
        expect(restored.totalStars, 30);
      },
    );
  }

  test(
    'Wrong answers award no stars and retries use 3, 2, or 1 per question',
    () {
      final attempts = <AnswerAttempt>[
        const AnswerAttempt('simulate', 0, 'wrong', false),
        const AnswerAttempt('simulate', 0, 'right', true),
        const AnswerAttempt('simulate', 1, 'right', true),
        const AnswerAttempt('simulate', 2, 'wrong', false),
        const AnswerAttempt('simulate', 2, 'wrong', false),
      ];
      expect(earnedStageStars(attempts, 'simulate'), 5);
      attempts.add(const AnswerAttempt('simulate', 2, 'right', true));
      expect(earnedStageStars(attempts, 'simulate'), 6);
      expect(mistakesForQuestion(attempts, 'simulate', 2), 2);
      expect(earnedStageStars(attempts, 'play'), 0);
    },
  );

  test('Rechecking and revisiting cannot award a question twice or inflate its stars', () {
    final attempts = <AnswerAttempt>[
      const AnswerAttempt('play', 0, 'wrong', false),
      const AnswerAttempt('play', 0, 'right', true, earnedStars: 2),
      const AnswerAttempt('play', 0, 'right', true, earnedStars: 3),
      const AnswerAttempt('play', 0, 'wrong', false),
      const AnswerAttempt('play', 0, 'right', true, earnedStars: 3),
      const AnswerAttempt('explore', 0, 'right', true),
      const AnswerAttempt('play', 99, 'right', true),
    ];
    expect(earnedSessionStars(attempts), 2);
    expect(mistakesForQuestion(attempts, 'play', 0), 1);
    expect(firstTryCorrectForStage(attempts, 'play'), 0);
  });

  test(
    'Legacy saved attempts restore stars without trusting stale cached totals',
    () {
      final restored = GameResult.fromJson({
        'firstTryCorrect': 5,
        'total': 5,
        'simulateStars': 99,
        'playStars': 99,
        'totalStars': 198,
        'attempts': [
          {
            'stage': 'simulate',
            'question': 0,
            'answer': 'wrong',
            'correct': false,
          },
          {
            'stage': 'simulate',
            'question': 0,
            'answer': 'right',
            'correct': true,
          },
          {'stage': 'play', 'question': 0, 'answer': 'right', 'correct': true},
        ],
      });
      expect(restored.simulateStars, 2);
      expect(restored.playStars, 3);
      expect(restored.totalStars, 5);
    },
  );
}
