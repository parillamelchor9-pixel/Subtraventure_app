/// One source for the runtime clips and the development-only audio exporter.
class PracticeChallengeAudio {
  const PracticeChallengeAudio(
    this.id,
    this.selection,
    this.intro,
    this.hint,
    this.retry,
    this.correct,
  );
  final String id, selection, intro, hint, retry, correct;
  Map<String, String> get entries => {
    '${id}_selection': selection,
    '${id}_intro': intro,
    '${id}_hint': hint,
    '${id}_retry': retry,
    '${id}_correct': correct,
  };
}

const practiceChallengeAudio = [
  PracticeChallengeAudio(
    'easy',
    'You chose Easy: 57 minus 4. Tap Start Challenge when you are ready.',
    'Let us try the Easy challenge: 57 minus 4. You have five tens and seven ones. Take away four ones, then count what remains.',
    'Keep the five tens. Take away four of the seven ones. Count the ones left.',
    'Good try! Look at the seven ones again. Take away four ones, then check your tens and ones.',
    'Great job! Five tens and three ones make 53. So, 57 minus 4 equals 53.',
  ),
  PracticeChallengeAudio(
    'medium',
    'You chose Medium: 68 minus 32. Tap Start Challenge when you are ready.',
    'Let us try the Medium challenge: 68 minus 32. Line up the tens and ones. Take away two ones first, then take away three tens.',
    'Eight ones are enough to take away two ones. No regrouping is needed. Then subtract three tens from six tens.',
    'Good try! Check each place. Subtract two ones from eight ones, then subtract three tens from six tens.',
    'Well done! Three tens and six ones make 36. So, 68 minus 32 equals 36.',
  ),
  PracticeChallengeAudio(
    'challenge',
    'You chose Challenge: 42 minus 19. Tap Start Challenge when you are ready.',
    'Let us try the Challenge: 42 minus 19. Two ones are not enough to take away nine ones. Exchange one ten for ten ones first.',
    'Exchange one ten. Now you have three tens and twelve ones. Take away nine ones, then take away one ten.',
    'Keep trying! Check the exchange first. Subtract nine ones from twelve ones, then subtract one ten from three tens.',
    'Wonderful work! Two tens and three ones make 23. So, 42 minus 19 equals 23.',
  ),
];

const practiceWorkspaceAudio = {
  'exchanged': 'You exchanged one ten for ten ones. Now 42 has three tens and twelve ones. Take away nine ones.',
  'medium_tens': 'You have taken away two ones. Now take away three tens.',
  'challenge_tens': 'You have taken away nine ones. Now take away one ten.',
  'count': 'Count the tens and ones left. Enter your answer, or tap Check Answer to check your blocks.',
  'answer_needed': 'Enter one digit for tens and one digit for ones, or finish taking away the blocks first.',
  'ones_first': 'Subtract the ones first. Then subtract the tens.',
  'exchange_first':
      'Exchange one ten first. Two ones are not enough to take away nine ones.',
  'enough_ones': 'You have taken away enough ones. Now check the tens.',
  'keep_tens': 'Keep the remaining tens. Count your answer.',
  'try_first': 'Try an answer first. Then you can listen to the explanation.',
};
