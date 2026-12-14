import 'practice_zone_ii_lesson.dart';

/// Keep the exact guide discussion, delivering its correction after a choice.
const practice2ExploreIntro =
    'Some subtraction solutions contain mistakes. Look carefully at each example and tap the solution that is incorrect.';
String get practice2CorrectionNarration => practiceZoneIILesson
    .exploreDialogue
    .single
    .substring(practice2ExploreIntro.length)
    .trim();

const practice2Audio = {
  'missing_simulate': 'Complete 46 minus the missing number equals 21. What number goes in the box?',
  'missing_play':
      '44 minus the missing number equals 19. What number goes in the box?',
  'select_first': 'Choose one solution, then tap Check My Choice.',
  'explore_correct': 'Good thinking! The first solution contains an error. Tap Show Correction to review the steps.',
  'explore_retry': 'That solution is correct. Look at the other cards, or tap Show Correction to review the error.',
  'play_locked': 'Try the problem on your own first. You can review an explanation after answering.',
  'input_needed': 'Enter two digits before you check your answer.',
};
