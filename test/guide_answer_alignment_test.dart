import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/game_catalog.dart';

String normalize(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();
void main() {
  test('All session questions and answer keys match reviewed Guide12', () {
    final data = jsonDecode(
      File('test/fixtures/programmer_guide12_questions.json')
          .readAsStringSync(),
    ) as Map;
    final sessions = data['sessions'] as List;
    expect(sessions.length, lessons.length);
    for (var i = 0; i < lessons.length; i++) {
      for (final stage in ['simulate', 'play']) {
        final actual = stage == 'simulate'
            ? lessons[i].simulate
            : lessons[i].play;
        final expected = sessions[i]['questions'][stage] as List;
        expect(
          actual.length,
          expected.length,
          reason: 'Session ${i + 1} $stage',
        );
        for (var q = 0; q < actual.length; q++) {
          expect(
            normalize(actual[q].prompt),
            normalize(expected[q]['prompt']),
            reason: 'Session ${i + 1} $stage question ${q + 1}',
          );
          expect(
            normalize(actual[q].answer),
            normalize(expected[q]['answer']),
            reason: 'Session ${i + 1} $stage answer ${q + 1}',
          );
          expect(actual[q].options, contains(actual[q].answer));
        }
      }
    }
  });
}
