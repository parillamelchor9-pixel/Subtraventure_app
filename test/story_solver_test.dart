import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/story_solver/story_solver_screen.dart';
import 'package:subraventure_app/games/story_solver/story_solver_lesson.dart';
import 'package:subraventure_app/games/story_solver/story_solver_art.dart';
import 'package:subraventure_app/games/shared/narration_controller.dart';
import 'package:subraventure_app/games/shared/question_result_panel.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';

import 'support/practice_zone_i_preferences.dart';

class StoryVoice extends NarrationController {
  StoryVoice() : super(volume: .5);
  final lines = <String>[];
  @override
  Future<void> speak(String text) async {
    lines.add(text);
  }
}

void main() {
  test('Approved Story Solver guide narration has bundled MP3 clips', () {
    final index = jsonDecode(
      File('assets/audio/narration_index.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (final dialogue in [
      ...storySolverLesson.learn,
      ...storySolverLesson.exploreDialogue,
      storySolverLesson.simulateIntro,
      ...storySolverLesson.simulate.map((q) => q.prompt),
    ]) {
      final paths = index[dialogue] as List<dynamic>?;
      expect(paths, isNotEmpty, reason: dialogue);
      for (final path in paths!) {
        expect(File('assets/$path').lengthSync(), greaterThan(100));
      }
    }
  });
  for (final size in [const Size(320, 568), const Size(430, 932)]) {
    testWidgets(
      'Story Solver approved scope, animation, rewards and restore at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final preferences = MemoryPracticePreferences();
        final voice = StoryVoice();
        GameProgress.results.clear();
        await tester.pumpWidget(
          MaterialApp(
            home: StorySolverScreen(preferences: preferences, narration: voice),
          ),
        );
        await tester.pump();
        Future<void> press(String key) async {
          final finder = find.byKey(ValueKey(key));
          await tester.ensureVisible(finder);
          await tester.pump();
          await tester.tap(finder);
          await tester.pump(const Duration(milliseconds: 150));
          final frames = find.byType(StoryFrames);
          if (frames.evaluate().isNotEmpty) {
            final art = tester.widget<StoryFrames>(frames).art;
            await tester.runAsync(
              () => Future.wait([
                for (var frame = 0; frame < art.count; frame++)
                  precacheImage(
                    AssetImage(art.frame(frame)),
                    tester.element(frames),
                  ),
              ]),
            );
            await tester.pump();
          }
        }

        for (var i = 0; i < 5; i++) {
          expect(voice.lines.last, storySolverLesson.learn[i]);
          await press('story-Next');
        }
        expect(voice.lines.last, storySolverLesson.exploreDialogue.single);
        expect(find.byKey(const ValueKey('story-Increase')), findsNothing);
        expect(find.byKey(const ValueKey('story-Decrease')), findsNothing);
        expect(find.byKey(const ValueKey('story-narration')), findsNothing);
        expect(find.byType(SingleChildScrollView), findsNothing);
        await press('story-answer:33');
        await press('story-Check');
        expect(
          find.text(
            'Correct! 45 minus 12 equals 33. There are 33 pencils remaining.',
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('story-speech-bubble')),
            matching: find.text(
              'Correct! 45 minus 12 equals 33. There are 33 pencils remaining.',
            ),
          ),
          findsOneWidget,
        );
        await press('story-Next');
        expect(
          voice.lines.last,
          contains(storySolverLesson.simulate.first.prompt),
        );
        await tester.pump();
        final frame1 = tester
            .widget<Image>(find.byKey(const ValueKey('story-frame-image')))
            .image;
        await tester.pump(const Duration(milliseconds: 600));
        final frame2 = tester
            .widget<Image>(find.byKey(const ValueKey('story-frame-image')))
            .image;
        expect(frame1, isNot(frame2));
        await press('story-answer:16 books');
        await press('story-Check');
        expect(find.byType(QuestionResultPanel), findsNothing);
        await press('story-answer:26 books');
        await press('story-Check');
        expect(
          tester
              .widget<QuestionResultPanel>(find.byType(QuestionResultPanel))
              .mistakes,
          1,
        );
        await press('question-result-next');
        for (var i = 1; i < 5; i++) {
          expect(voice.lines.last, storySolverLesson.simulate[i].prompt);
          expect(
            tester
                .widget<StoryQuestionArt>(find.byType(StoryQuestionArt))
                .question,
            i,
          );
          for (final answer in storyArt[i].options) {
            expect(
              find.byKey(ValueKey('story-answer:$answer')),
              findsOneWidget,
            );
          }
          final frame = find.byKey(const ValueKey('story-frame-image'));
          final imageRect = tester.getRect(frame);
          final borderRect = tester.getRect(
            find.byKey(const ValueKey('story-board-border')),
          );
          expect(borderRect.contains(imageRect.center), isTrue);
          expect(imageRect.left, greaterThan(borderRect.left));
          expect(imageRect.right, lessThan(borderRect.right));
          expect(tester.widget<Image>(frame).fit, BoxFit.contain);
          await tester.pump();
          await tester.pump(Duration(milliseconds: storyArt[i].frameTime * 2));
          final last = tester.widget<Image>(frame).image;
          await tester.pump(Duration(milliseconds: storyArt[i].frameTime));
          expect(tester.widget<Image>(frame).image, isNot(last));
          await press('story-Replay');
          expect(tester.widget<Image>(frame).image, isNot(last));
          await press('story-answer:${storySolverLesson.simulate[i].answer}');
          await press('story-Check');
          expect(
            tester
                .widget<QuestionResultPanel>(find.byType(QuestionResultPanel))
                .mistakes,
            0,
          );
          await press('question-result-next');
          expect(tester.takeException(), isNull);
        }
        expect(
          tester.widget<StoryQuestionArt>(find.byType(StoryQuestionArt)).play,
          isTrue,
        );
        await press('story-tab-2');
        expect(GameProgress.results.containsKey('story_solver'), isFalse);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        await tester.pumpWidget(
          MaterialApp(
            home: StorySolverScreen(preferences: preferences, narration: voice),
          ),
        );
        await tester.pump();
        expect(find.textContaining('You solved this story'), findsOneWidget);
        expect(find.text('14'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        voice.dispose();
      },
    );
  }
  test(
    'All supplied frames exist and reference choices contain correct answers',
    () {
      for (var i = 0; i < storyArt.length; i++) {
        expect(
          storyArt[i].options,
          contains(storySolverLesson.simulate[i].answer),
        );
        for (var frame = 0; frame < storyArt[i].count; frame++) {
          expect(File(storyArt[i].frame(frame)).existsSync(), isTrue);
        }
      }
    },
  );
  testWidgets('Preview draft retains its question-one score', (tester) async {
    final prefs = MemoryPracticePreferences();
    prefs.disk['subtraventure.session8.preview.v1'] = jsonEncode({
      'stage': 2,
      'attempts': ['16 books', '26 books'],
    });
    final voice = StoryVoice();
    await tester.pumpWidget(
      MaterialApp(
        home: StorySolverScreen(preferences: prefs, narration: voice),
      ),
    );
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('story-Next')));
    await tester.pump();
    expect(
      tester.widget<StoryQuestionArt>(find.byType(StoryQuestionArt)).question,
      1,
    );
    expect(find.text('2'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    voice.dispose();
  });
}
