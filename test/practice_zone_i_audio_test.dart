import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_audio.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_controller.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_lesson.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_screen.dart';
import 'package:subraventure_app/games/shared/narration_controller.dart';

import 'support/practice_zone_i_preferences.dart';

class RecordingPracticeVoice extends NarrationController {
  RecordingPracticeVoice() : super(volume: .58);
  final lines = <String>[];
  @override
  Future<void> speak(String text) async {
    lines.add(text);
  }
}

void main() {
  test('Every challenge-specific narration resolves to real bundled MP3s', () {
    final index = jsonDecode(
      File('assets/audio/narration_index.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final entries = {
      for (final voice in practiceChallengeAudio) ...voice.entries,
      ...practiceWorkspaceAudio,
    };
    expect(entries.length, 25);
    for (final entry in entries.entries) {
      final paths = index[entry.value] as List<dynamic>?;
      expect(paths, isNotNull, reason: entry.key);
      expect(paths, isNotEmpty);
      for (final path in paths!) {
        final file = File('assets/$path');
        expect(file.existsSync(), isTrue, reason: file.path);
        expect(file.lengthSync(), greaterThan(100));
      }
    }
  });

  testWidgets(
    'Challenge selection, exchange, hints, retries, and replay play the matching clip',
    (tester) async {
      final c = PracticeZoneIController(
        preferences: MemoryPracticePreferences(),
      );
      await c.initialize();
      // This fixture tests the activity after its prerequisites.

      c.stageAccess.observe(PracticeStage.explore.index);
      c.selectStage(PracticeStage.explore);
      final voice = RecordingPracticeVoice();
      await tester.pumpWidget(
        MaterialApp(
          home: PracticeZoneIScreen(controller: c, narration: voice),
        ),
      );
      Future<void> press(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pump();
        await tester.tap(finder);
        await tester.pump();
      }

      await press(find.byKey(const ValueKey('practice-card-2')));
      expect(voice.lines.last, practiceChallengeAudio[2].selection);
      await press(find.byKey(const ValueKey('practice-start')));
      expect(voice.lines.last, practiceChallengeAudio[2].intro);
      await press(find.byKey(const ValueKey('practice-one-0')));
      expect(voice.lines.last, practiceWorkspaceAudio['exchange_first']);
      await press(find.byKey(const ValueKey('practice-ten-3')));
      expect(voice.lines.last, practiceWorkspaceAudio['exchanged']);
      final count = voice.lines.length;
      for (var i = 0; i < 8; i++) {
        await press(find.byKey(ValueKey('practice-one-$i')));
      }
      expect(
        voice.lines.length,
        count,
        reason: 'Do not interrupt the teacher for every cube.',
      );
      await press(find.byKey(const ValueKey('practice-one-8')));
      expect(voice.lines.last, practiceWorkspaceAudio['challenge_tens']);
      await press(find.byKey(const ValueKey('practice-ten-0')));
      expect(voice.lines.last, practiceWorkspaceAudio['count']);
      await press(find.text('HINT'));
      expect(voice.lines.last, practiceChallengeAudio[2].hint);
      await press(find.byTooltip('Replay hint'));
      expect(voice.lines.last, practiceChallengeAudio[2].hint);
      await press(find.byKey(const ValueKey('close-session-hint')));
      c.typeDigit(2);
      c.typeDigit(2);
      await tester.pump();
      await press(find.byKey(const ValueKey('practice-check')));
      expect(voice.lines.last, practiceChallengeAudio[2].retry);
      await press(find.byKey(const ValueKey('practice-explanation')));
      expect(voice.lines.last, practiceZoneILesson.simulate[2].explanation);
      c.clearInput();
      c.typeDigit(2);
      c.typeDigit(3);
      await tester.pump();
      await press(find.byKey(const ValueKey('practice-check')));
      expect(voice.lines.last, practiceChallengeAudio[2].correct);
      await tester.pumpWidget(const SizedBox());
      await c.flush();
      c.dispose();
      voice.dispose();
    },
  );

  for (final card in [0, 1]) {
    testWidgets(
      '${card == 0 ? 'Easy' : 'Medium'} uses its own intro and success voice',
      (tester) async {
        final c = PracticeZoneIController(
          preferences: MemoryPracticePreferences(),
        );
        await c.initialize();
        // This fixture tests the activity after its prerequisites.

        c.stageAccess.observe(PracticeStage.explore.index);
        c.selectStage(PracticeStage.explore);
        final voice = RecordingPracticeVoice();
        await tester.pumpWidget(
          MaterialApp(
            home: PracticeZoneIScreen(controller: c, narration: voice),
          ),
        );
        await tester.ensureVisible(find.byKey(ValueKey('practice-card-$card')));
        await tester.pump();
        await tester.tap(find.byKey(ValueKey('practice-card-$card')));
        await tester.pump();
        await tester.ensureVisible(
          find.byKey(const ValueKey('practice-start')),
        );
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('practice-start')));
        await tester.pump();
        expect(voice.lines.last, practiceChallengeAudio[card].intro);
        final answer = card == 0 ? '53' : '36';
        c.typeDigit(int.parse(answer[0]));
        c.typeDigit(int.parse(answer[1]));
        await tester.pump();
        final check = find.byKey(const ValueKey('practice-check'));
        await tester.ensureVisible(check);
        await tester.pump();
        await tester.tap(check);
        await tester.pump();
        expect(voice.lines.last, practiceChallengeAudio[card].correct);
        await tester.pumpWidget(const SizedBox());
        await c.flush();
        c.dispose();
        voice.dispose();
      },
    );
  }
}
