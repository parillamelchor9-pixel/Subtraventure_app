import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/game_catalog.dart';
import 'package:subraventure_app/games/shared/teacher_audio_service.dart';

void main() {
  test(
    'All eight sessions match the reviewed DOCX dialogue and 88 answer keys',
    () {
      final reference = jsonDecode(
        File('docs/programmer_guide_narration.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final sessions = reference['sessions'] as List<dynamic>;
      expect(sessions.length, lessons.length);
      var total = 0;
      for (var i = 0; i < lessons.length; i++) {
        final lesson = lessons[i];
        final expected = sessions[i] as Map<String, dynamic>;
        List<String> clean(Iterable<dynamic> values) =>
            values.map((v) => canonicalNarrationKey(v as String)).toList();
        expect(clean(lesson.learn), clean(expected['learn']));
        expect(clean(lesson.exploreDialogue), clean(expected['explore']));
        expect(
          canonicalNarrationKey(lesson.simulateIntro),
          canonicalNarrationKey(expected['simulate'][0]),
        );
        expect(
          canonicalNarrationKey(lesson.playIntro),
          canonicalNarrationKey(expected['play'][0]),
        );
        for (final stage in ['simulate', 'play']) {
          final actual = stage == 'simulate' ? lesson.simulate : lesson.play;
          final questions = expected['questions'][stage] as List<dynamic>;
          expect(actual.length, questions.length);
          for (var n = 0; n < actual.length; n++) {
            expect(
              canonicalNarrationKey(actual[n].prompt),
              canonicalNarrationKey(questions[n]['prompt']),
            );
            expect(actual[n].answer, questions[n]['answer']);
            total++;
          }
        }
      }
      expect(total, 88);
      expect(reference['document_corrections'], hasLength(2));
    },
  );

  test('Every guide dialogue and question resolves to existing MP3 clips', () {
    final raw = jsonDecode(
      File('assets/audio/narration_index.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final index = {
      for (final entry in raw.entries)
        canonicalNarrationKey(entry.key): entry.value,
    };
    for (final lesson in lessons) {
      final texts = [
        ...lesson.learn,
        ...lesson.exploreDialogue,
        lesson.simulateIntro,
        lesson.playIntro,
        for (final q in [...lesson.simulate, ...lesson.play]) ...[
          q.prompt,
          q.explanation,
        ],
      ];
      for (final text in texts) {
        final clips = index[canonicalNarrationKey(text)] as List<dynamic>?;
        expect(clips, isNotNull, reason: '${lesson.id}: $text');
        expect(clips, isNotEmpty);
        for (final path in clips!) {
          final file = File('assets/$path');
          expect(file.existsSync(), isTrue, reason: file.path);
          expect(file.lengthSync(), greaterThan(100), reason: file.path);
        }
      }
    }
  });
}
