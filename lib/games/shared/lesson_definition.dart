import 'question_rewards.dart';

enum ExplorationKind {
  placeValue,
  subtraction,
  strategy,
  practice,
  errorCheck,
  story,
}

class LessonDefinition {
  const LessonDefinition({
    required this.id,
    required this.title,
    required this.asset,
    required this.learn,
    required this.exploreDialogue,
    required this.simulateIntro,
    required this.playIntro,
    required this.simulate,
    required this.play,
    required this.exploration,
    required this.start,
    required this.takeAway,
    required this.objectives,
  });
  final String id, title, asset, simulateIntro, playIntro;
  final List<String> learn, exploreDialogue, objectives;
  final List<GameQuestion> simulate, play;
  List<GameQuestion> get scoredSimulate =>
      List.unmodifiable(simulate.take(questionsPerAssessment));
  List<GameQuestion> get scoredPlay =>
      List.unmodifiable(play.take(questionsPerAssessment));
  List<GameQuestion> get reviewQuestions => [
    ...simulate.skip(questionsPerAssessment),
    ...play.skip(questionsPerAssessment),
  ];
  final ExplorationKind exploration;
  final int start, takeAway;
}

class GameQuestion {
  const GameQuestion({
    required this.prompt,
    required this.answer,
    required this.options,
    required this.explanation,
    this.start,
    this.takeAway,
    this.unit,
  });
  final String prompt, answer, explanation;
  final List<String> options;
  final int? start, takeAway;
  final String? unit;
}

String subtractionExplanation(int start, int takeAway) {
  final tens = start ~/ 10;
  final ones = start % 10;
  final removeTens = takeAway ~/ 10;
  final removeOnes = takeAway % 10;
  final regroup = ones < removeOnes;
  final newTens = tens - (regroup ? 1 : 0);
  final newOnes = ones + (regroup ? 10 : 0);
  return '${regroup ? 'Exchange 1 ten: $start becomes $newTens tens and $newOnes ones. ' : 'No regrouping is needed. '}'
      '$newOnes − $removeOnes = ${newOnes - removeOnes} ones. '
      '$newTens − $removeTens = ${newTens - removeTens} tens. '
      '$start − $takeAway = ${start - takeAway}.';
}
