// Development only: export authored dialogue without importing Flutter.
import 'dart:convert';
import 'dart:io';

import 'package:subraventure_app/games/game_catalog.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_audio.dart';
import 'package:subraventure_app/games/practice_zone_ii/practice_zone_ii_audio.dart';
import 'package:subraventure_app/games/story_solver/story_solver_audio.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/session4_content.dart';

void main() {
  final entries = <Map<String, String>>[];
  void add(int session, String name, String text) {
    entries.add({
      'session': 'session$session',
      'name': session == 4 ? 'authored_$name' : name,
      'text': text,
    });
  }

  for (var i = 0; i < lessons.length; i++) {
    final lesson = lessons[i];
    final session = i + 1;
    for (var n = 0; n < lesson.learn.length; n++) {
      add(session, 'learn_${n + 1}', lesson.learn[n]);
    }
    for (var n = 0; n < lesson.exploreDialogue.length; n++) {
      add(session, 'explore_${n + 1}', lesson.exploreDialogue[n]);
    }
    add(session, 'simulate_instruction', lesson.simulateIntro);
    add(session, 'play_instruction', lesson.playIntro);
    for (final stage in ['simulate', 'play']) {
      final questions = stage == 'simulate' ? lesson.simulate : lesson.play;
      for (var n = 0; n < questions.length; n++) {
        add(session, '${stage}_${n + 1}', questions[n].prompt);
        add(session, '${stage}_${n + 1}_explanation', questions[n].explanation);
      }
    }
    add(
      session,
      'completion',
      'Well done, Math Explorer! You completed ${lesson.title}. Keep practicing and checking your answers.',
    );
  }
  final extras = <String>[
    'Correct!',
    'Good job!',
    'Try again.',
    'Choose an answer, then tap Check.',
    'The left digit counts tens. The right digit counts ones. Ten ones make one ten.',
    'Try building the number on your own first. You can review a hint after your first attempt.',
    'Tap a placed block to remove it.',
    'Mission complete!',
    'Tap Next to return to the map.',
    'One ten has the same value as ten ones. Exchange one ten, then subtract the ones.',
    'Compare the ones digits. Do you have enough ones to subtract?',
    'Try another session from the map.',
    'Tap a tens rod to break it into 10 ones.',
    'Now you have 3 tens and 12 ones. Take away 7 ones.',
    'Count what remains: 3 tens and 5 ones, which makes 35.',
    'Count the blocks left. How many tens and ones remain?',
    '3 tens and 5 ones remain. 42 − 7 = 35. Well done!',
    'Look at the ones. Exchange one ten for ten ones, subtract the ones, then count the tens.',
    'Look at the ones. Exchange one ten if you need more ones, then subtract.',
    'Review the lesson or return to the map.',
    'Now there are five tens and eleven ones. Take away eight ones.',
    'Three ones remain with five tens, so the answer is 53. Count the blocks that remain.',
    'Correct! Five tens and three ones make 53.',
    '61 is ready: 6 tens and 1 one. Tap a rod or drag it to the break box.',
    'Count the remaining blocks. 5 tens and 3 ones make 53.',
    '5 tens and 3 ones remain. 61 − 8 = 53.',
    'Correct! Three tens and five ones make thirty five.',
  ];
  for (var n = 0; n < extras.length; n++) {
    add(1, 'shared_$n', extras[n]);
  }
  final session4Support = [
    ...session4LearnPrompts,
    ...session4ExploreDirections,
    for (final q in [...session4Simulate, ...session4Play]) ...[
      q.firstHint,
      q.correctiveExplanation,
    ],
    'Look at 43 and the blue 18 first. Tap Next.',
    'Subtract the eight ones first.',
    'One ten has already been taken away. Count what remains.',
    'Exchange one ten first. Three ones are not enough.',
    'Take away exactly eight ones, then one ten.',
    'Remove eight ones and one ten, then count the blocks.',
    'Correct! Two tens and five ones make 25.',
  ];
  for (var n = 0; n < session4Support.length; n++) {
    add(4, 'support_$n', session4Support[n]);
  }
  for (final target in [63, 25, 81, 34, 58, 74, 69, 82]) {
    add(
      1,
      'build_$target',
      'Drag ${target ~/ 10} tens rods into Tens and ${target % 10} ones cubes into Ones. Build $target.',
    );
    add(1, 'play_build_$target', 'Build $target using tens and ones.');
    add(
      1,
      'hint_$target',
      '$target needs ${target ~/ 10} tens and ${target % 10} ones.',
    );
    add(
      1,
      'correct_$target',
      '$target is ${target ~/ 10} tens and ${target % 10} ones.',
    );
    add(1, 'retry_$target', 'Build $target, then tap Check.');
  }
  for (var n = 0; n <= 99; n++) {
    add(1, 'blocks_$n', 'Your blocks show $n.');
  }
  for (var n = 0; n <= 8; n++) {
    add(
      2,
      'remove_$n',
      'Now take away 7 ones. Tap the blue cubes: $n of 7 removed.',
    );
    add(
      3,
      'remove_$n',
      'Take away 8 ones. Tap the blue cubes: $n / 8 removed.',
    );
  }
  for (var n = 0; n <= 30; n++) {
    add(1, 'total_$n', '$n / 30 stars.');
    add(2, 'total_$n', 'You completed Regrouping with $n out of 30 stars.');
    add(
      3,
      'total_$n',
      'You completed Build and Regroup One with $n out of 30 stars.',
    );
  }
  for (var n = 0; n <= 15; n++) {
    add(1, 'simulate_total_$n', 'Simulate: $n / 15.');
    add(1, 'play_total_$n', 'Play: $n / 15.');
    add(2, 'simulate_total_$n', 'Simulate: $n out of 15.');
    add(2, 'play_total_$n', 'Play: $n out of 15.');
  }
  add(2, 'well_done', 'Well done, Math Explorer!');
  add(3, 'well_done', 'Well done!');
  for (final challenge in practiceChallengeAudio) {
    for (final entry in challenge.entries.entries) {
      add(6, 'explore_${entry.key}', entry.value);
    }
  }
  for (final entry in practiceWorkspaceAudio.entries) {
    add(6, 'explore_${entry.key}', entry.value);
  }
  for (final entry in practice2Audio.entries) {
    add(7, 'practice2_${entry.key}', entry.value);
  }
  for (var i = 0; i < 5; i++) {
    add(8, 'guided_worked_${i + 1}', storySimulateExplanations[i]);
    add(8, 'challenge_worked_${i + 1}', storyPlayExplanations[i]);
  }
  File('tools/teacher_dialogues.json').writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(entries)}\n',
  );
  Directory('build/guide_review').createSync(recursive: true);
  File('build/guide_review/app_lessons.json').writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert([
      for (final lesson in lessons)
        {
          'id': lesson.id,
          'learn': lesson.learn,
          'explore': lesson.exploreDialogue,
          'simulate': lesson.simulateIntro,
          'play': lesson.playIntro,
          'questions': {
            'simulate': [
              for (final q in lesson.simulate)
                {'prompt': q.prompt, 'answer': q.answer},
            ],
            'play': [
              for (final q in lesson.play)
                {'prompt': q.prompt, 'answer': q.answer},
            ],
          },
        },
    ]),
  );
  stdout.writeln('Exported ${entries.length} dialogue entries.');
}
