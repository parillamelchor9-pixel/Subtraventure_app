import 'build_and_regroup_ii_lesson.dart';
import '../shared/lesson_definition.dart';

enum BuildRegroupStage { learn, explore, simulate, play, complete }

const session4Assets = 'assets/images/build_regroup2/';
const session4Elements = '${session4Assets}icons,button&elements/';

class Session4Question {
  const Session4Question(
    this.question,
    this.firstHint,
    this.correctiveExplanation,
  );
  final GameQuestion question;
  final String firstHint, correctiveExplanation;
}

final session4Simulate = List<Session4Question>.unmodifiable([
  for (var i = 0; i < 5; i++)
    Session4Question(
      buildAndRegroupIILesson.simulate[i],
      [
        'Regroup 52 as 4 tens and 12 ones.',
        'Exchange one ten. Add ten ones to the 4 ones.',
        'Subtract the ones first, then subtract the tens.',
        'One ten was exchanged from the 4 tens.',
        'After regrouping, remove 8 ones and 1 ten.',
      ][i],
      buildAndRegroupIILesson.simulate[i].explanation,
    ),
]);
final session4Play = List<Session4Question>.unmodifiable([
  for (var i = 0; i < 5; i++)
    Session4Question(
      buildAndRegroupIILesson.play[i],
      'Compare the ones. Do you need to exchange one ten?',
      [
        'Exchange one ten. Then 12 − 7 = 5 and 3 − 1 = 2.',
        'Exchange one ten. Then 13 − 6 = 7 and 4 − 2 = 2.',
        'Exchange one ten. Then 11 − 4 = 7 and 5 − 3 = 2.',
        'Exchange one ten. Then 12 − 5 = 7 and 6 − 4 = 2.',
        'Exchange one ten. Then 14 − 7 = 7 and 7 − 3 = 4.',
      ][i],
    ),
]);

const session4LearnPrompts = [
  'Tens go under tens. Ones go under ones.',
  'Compare the ones digits first.',
  'Exchange one ten when needed.',
  'Subtract ones, then subtract tens.',
];
const session4ExploreDirections = [
  'Build 43 using tens and ones.',
  'Build 18 in a different colour.',
  'Do you have enough ones to subtract?',
  'Exchange one ten, then remove 8 ones and 1 ten.',
  'Count the blocks that remain.',
];

/// Existing recordings remain untouched. Unrecorded text is still displayed.
/// Future locally generated files may use these paths; no paid API is called.
const session4PendingAudio = {
  'learn': 'assets/audio/session4/learn/',
  'explore': 'assets/audio/session4/explore/',
  'simulate': 'assets/audio/session4/simulate/',
  'play': 'assets/audio/session4/play/',
};
