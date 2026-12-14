import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/game_catalog.dart';

void main() {
  test('Sessions 1–4 contain all 40 guide questions and answer keys', () {
    const answers = [
      [
        '4 tens',
        '7 ones',
        '60',
        '3',
        '52',
        '3 tens and 4 ones',
        '5 tens',
        '74',
        '60',
        '8 tens and 2 ones',
      ],
      [
        '10',
        '4 tens and 2 ones',
        '3 tens',
        '12 ones',
        '35',
        'No regrouping',
        'Regroup',
        'No regrouping',
        'Regroup',
        'No regrouping',
      ],
      ['35', 'One ten', '13', '47', '53', '27', '35', '46', '56', '63'],
      ['25', '14', '36', '3 tens', '25', '25', '27', '27', '27', '47'],
    ];
    const operations = [
      ['32 − 5', '41 − 6', '54 − 8', '63 − 7', '72 − 9'],
      ['42 − 17', '53 − 26', '61 − 34', '72 − 45', '84 − 37'],
    ];
    for (var i = 0; i < 4; i++) {
      final lesson = lessons[i];
      expect(lesson.scoredSimulate.length, 5);
      expect(lesson.scoredPlay.length, 5);
      final questions = [...lesson.simulate, ...lesson.play];
      expect(questions.map((q) => q.answer).toList(), answers[i]);
      for (final question in questions) {
        expect(question.options.where((v) => v == question.answer).length, 1);
        expect(question.explanation, isNotEmpty);
      }
      if (i >= 2) {
        expect(lesson.play.map((q) => q.prompt).toList(), operations[i - 2]);
      }
    }
  });
}
