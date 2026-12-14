import 'dart:math';

import 'package:flutter/foundation.dart';

import '../shared/game_progress.dart';
import 'build_and_regroup_ii_lesson.dart';
import 'session4_content.dart';
import 'session4_progress.dart';

class Session4Controller extends ChangeNotifier {
  Session4Controller({Session4ProgressStore? store})
    : store = store ?? Session4ProgressStore();
  final Session4ProgressStore store;
  bool ready = false, learnCompleted = false, exploreCompleted = false;
  bool counted = false, showResult = false, _disposed = false;
  BuildRegroupStage stage = BuildRegroupStage.learn;
  int learnPage = 0,
      guidedPage = 0,
      playPage = 0,
      exploreStep = 0,
      replayToken = 0;
  int? exchangedRod, removedTen;
  final removedOnes = <int>{};
  final attempts = <AnswerAttempt>[];
  String? hintText;
  bool get assessment =>
      stage == BuildRegroupStage.simulate || stage == BuildRegroupStage.play;
  int get questionIndex =>
      stage == BuildRegroupStage.simulate ? guidedPage : playPage;
  List<Session4Question> get questions =>
      stage == BuildRegroupStage.simulate ? session4Simulate : session4Play;
  Session4Question get question => questions[questionIndex];
  String get questionKey => '${stage.name}:$questionIndex';
  bool solved(String phase, int index) =>
      attempts.any((a) => a.stage == phase && a.question == index && a.correct);
  bool get correct => assessment && solved(stage.name, questionIndex);
  int get mistakes => mistakesForQuestion(attempts, stage.name, questionIndex);
  String? get selected {
    final matches = attempts.where(
      (a) => a.stage == stage.name && a.question == questionIndex,
    );
    return matches.isEmpty ? null : matches.last.answer;
  }

  int get score => earnedSessionStars(attempts);
  int get simulateStars => earnedStageStars(attempts, 'simulate');
  int get playStars => earnedStageStars(attempts, 'play');
  int get correctAnswers => attempts
      .where((a) => a.correct)
      .map((a) => '${a.stage}:${a.question}')
      .toSet()
      .length;
  bool get simulateCompleted =>
      List.generate(5, (i) => solved('simulate', i)).every((v) => v);
  bool get playCompleted =>
      List.generate(5, (i) => solved('play', i)).every((v) => v);
  bool get finalBlocksReady =>
      exchangedRod != null && removedOnes.length == 8 && removedTen != null;
  int get tens =>
      4 - (exchangedRod == null ? 0 : 1) - (removedTen == null ? 0 : 1);
  int get ones => 3 + (exchangedRod == null ? 0 : 10) - removedOnes.length;
  List<String> get choices =>
      List<String>.of(question.question.options)
        ..shuffle(Random(7919 + stage.index * 103 + questionIndex * 31));
  bool unlocked(BuildRegroupStage value) =>
      GameProgress.canReview('build_and_regroup_ii') &&
          value != BuildRegroupStage.complete ||
      switch (value) {
        BuildRegroupStage.learn => true,
        BuildRegroupStage.explore => learnCompleted,
        BuildRegroupStage.simulate => exploreCompleted,
        BuildRegroupStage.play => simulateCompleted,
        BuildRegroupStage.complete => playCompleted,
      };
  String get bubble =>
      hintText ??
      switch (stage) {
        BuildRegroupStage.learn => session4LearnPrompts[learnPage],
        BuildRegroupStage.explore => session4ExploreDirections[exploreStep],
        BuildRegroupStage.simulate =>
          !showAssessmentIntro(guidedPage, attempts, 'simulate')
              ? question.question.prompt
              : 'Keep tens and ones aligned. Compare the ones first.',
        BuildRegroupStage.play =>
          !showAssessmentIntro(playPage, attempts, 'play')
              ? question.question.prompt
              : 'Solve one problem at a time. Regroup when needed.',
        BuildRegroupStage.complete => 'Great Job! Build & Regroup II Complete',
      };
  String get narration => switch (stage) {
    BuildRegroupStage.learn => buildAndRegroupIILesson.learn[learnPage],
    BuildRegroupStage.explore => buildAndRegroupIILesson.exploreDialogue.single,
    BuildRegroupStage.simulate => assessmentNarration(
      buildAndRegroupIILesson.simulateIntro,
      question.question.prompt,
      guidedPage,
      attempts,
      'simulate',
    ),
    BuildRegroupStage.play => assessmentNarration(
      buildAndRegroupIILesson.playIntro,
      question.question.prompt,
      playPage,
      attempts,
      'play',
    ),
    BuildRegroupStage.complete => 'Wonderful work! You finished the Build and Regroup Two lesson. Keep practising, and remember: ones first, regroup when needed, then subtract the tens!',
  };

  Future<void> initialize({bool freshStart = false}) async {
    if (freshStart) GameProgress.startRetake('build_and_regroup_ii');
    var loaded = freshStart ? null : await store.load();
    if (loaded?['stage'] == 'complete' &&
        GameProgress.activeRetakes.contains('build_and_regroup_ii')) {
      loaded = null;
    }
    final data = loaded;
    if (_disposed) return;
    try {
      if (data != null) {
        learnPage = (data['learnPage'] as int? ?? 0).clamp(0, 3);
        guidedPage = (data['guidedPage'] as int? ?? 0).clamp(0, 4);
        playPage = (data['playPage'] as int? ?? 0).clamp(0, 4);
        learnCompleted = data['learnCompleted'] == true;
        exploreCompleted = data['exploreCompleted'] == true;
        exploreStep = (data['exploreStep'] as int? ?? 0).clamp(0, 4);
        exchangedRod = _index(data['exchangedRod'], 4);
        removedTen = _index(data['removedTen'], 4);
        if (removedTen == exchangedRod) removedTen = null;
        if (exchangedRod != null) {
          removedOnes.addAll(
            (data['removedOnes'] as List? ?? [])
                .whereType<int>()
                .where((v) => v >= 0 && v < 13)
                .take(8),
          );
        } else {
          removedTen = null;
        }
        if (removedOnes.length != 8) removedTen = null;
        counted = data['counted'] == true && finalBlocksReady;
        for (final value in data['attempts'] as List? ?? []) {
          final attempt = AnswerAttempt.fromJson(value);
          if (attempt.question < 5 &&
              !solved(attempt.stage, attempt.question)) {
            attempts.add(attempt);
          }
        }
        final savedStage = BuildRegroupStage.values.firstWhere(
          (s) => s.name == data['stage'],
          orElse: () => BuildRegroupStage.learn,
        );
        stage = unlocked(savedStage) ? savedStage : BuildRegroupStage.learn;
      } else if (!freshStart &&
          GameProgress.canReview('build_and_regroup_ii')) {
        final result = GameProgress.results[buildAndRegroupIILesson.id];
        if (result != null) {
          attempts.addAll(result.attempts);
          learnCompleted = exploreCompleted = true;
          stage = playCompleted
              ? BuildRegroupStage.complete
              : BuildRegroupStage.learn;
        }
      }
    } catch (_) {
      // Ignore only this draft; the global completed-lesson record is untouched.
      stage = BuildRegroupStage.learn;
    }
    if (!freshStart && GameProgress.canReview('build_and_regroup_ii')) {
      stage = BuildRegroupStage.learn;
      learnPage = 0;
      learnCompleted = exploreCompleted = true;
    }
    ready = true;
    if (freshStart) save();
    _notify();
  }

  int? _index(Object? value, int max) =>
      value is int && value >= 0 && value < max ? value : null;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _changed() {
    save();
    _notify();
  }

  void save() => store.save({
    'version': 1,
    'stage': stage.name,
    'learnPage': learnPage,
    'guidedPage': guidedPage,
    'playPage': playPage,
    'learnCompleted': learnCompleted,
    'exploreCompleted': exploreCompleted,
    'exploreStep': exploreStep,
    'exchangedRod': exchangedRod,
    'removedTen': removedTen,
    'removedOnes': removedOnes.toList(),
    'counted': counted,
    'attempts': attempts.map((a) => a.toJson()).toList(),
  });
  bool changeStage(BuildRegroupStage value) {
    if (!unlocked(value)) return false;
    stage = value;
    hintText = null;
    showResult = false;
    _changed();
    return true;
  }

  bool get canNext => switch (stage) {
    BuildRegroupStage.learn => true,
    BuildRegroupStage.explore => exploreStep < 3 || counted,
    BuildRegroupStage.simulate ||
    BuildRegroupStage.play => correct && !showResult,
    BuildRegroupStage.complete => false,
  };
  void next() {
    if (!canNext) return;
    hintText = null;
    if (stage == BuildRegroupStage.learn) {
      if (learnPage < 3) {
        learnPage++;
        if (learnPage == 3) learnCompleted = true;
      } else {
        learnCompleted = true;
        stage = BuildRegroupStage.explore;
      }
    } else if (stage == BuildRegroupStage.explore) {
      if (exploreStep < 3) {
        exploreStep++;
      } else if (counted) {
        stage = BuildRegroupStage.simulate;
      }
    } else if (assessment) {
      if (questionIndex < 4) {
        if (stage == BuildRegroupStage.simulate) {
          guidedPage++;
        } else {
          playPage++;
        }
      } else if (stage == BuildRegroupStage.simulate) {
        stage = BuildRegroupStage.play;
      } else {
        stage = BuildRegroupStage.complete;
      }
    }
    _changed();
  }

  void previous() {
    if (showResult) return;
    hintText = null;
    if (stage == BuildRegroupStage.learn && learnPage > 0) {
      learnPage--;
    } else if (stage == BuildRegroupStage.explore &&
        exploreStep > 0 &&
        exchangedRod == null) {
      exploreStep--;
    } else if (stage == BuildRegroupStage.simulate && guidedPage > 0) {
      guidedPage--;
    } else if (stage == BuildRegroupStage.play && playPage > 0) {
      playPage--;
    } else if (stage.index > 0) {
      stage = BuildRegroupStage.values[stage.index - 1];
    }
    _changed();
  }

  void invalid(String message) {
    hintText = message;
    _notify();
  }

  void tapTen(int index) {
    if (exploreStep < 3) {
      invalid('Look at 43 and the blue 18 first. Tap Next.');
      return;
    }
    if (exchangedRod == null) {
      exchangedRod = index;
    } else if (removedOnes.length < 8) {
      invalid('Subtract the eight ones first.');
      return;
    } else if (removedTen == null && index != exchangedRod) {
      removedTen = index;
      exploreStep = 4;
    } else {
      invalid('One ten has already been taken away. Count what remains.');
      return;
    }
    hintText = null;
    _changed();
  }

  void tapOne(int index) {
    if (exchangedRod == null) {
      invalid('Exchange one ten first. Three ones are not enough.');
      return;
    }
    if (removedOnes.contains(index) ||
        removedOnes.length >= 8 ||
        index < 0 ||
        index >= 13) {
      invalid('Take away exactly eight ones, then one ten.');
      return;
    }
    removedOnes.add(index);
    hintText = null;
    _changed();
  }

  void checkExplore() {
    if (!finalBlocksReady || tens != 2 || ones != 5) {
      invalid('Remove eight ones and one ten, then count the blocks.');
      return;
    }
    counted = exploreCompleted = true;
    hintText = 'Correct! Two tens and five ones make 25.';
    _changed();
  }

  void resetExplore() {
    exchangedRod = removedTen = null;
    removedOnes.clear();
    counted = false;
    exploreStep = 0;
    hintText = null;
    replayToken++;
    _changed();
  }

  void replay() {
    hintText = null;
    replayToken++;
    if (stage == BuildRegroupStage.explore) {
      resetExplore();
    } else {
      _notify();
    }
  }

  String get hintMessage => assessment
      ? mistakes == 0
            ? question.firstHint
            : question.correctiveExplanation
      : stage == BuildRegroupStage.learn
      ? 'Compare the ones. Exchange one ten, then subtract ones and tens.'
      : session4ExploreDirections[exploreStep];

  void hint() {
    hintText = hintMessage;
    _notify();
  }

  void answer(String value) {
    if (!assessment ||
        correct ||
        showResult ||
        !question.question.options.contains(value)) {
      return;
    }
    final right = value == question.question.answer;
    final errors = mistakes + (right ? 0 : 1);
    attempts.add(
      AnswerAttempt(
        stage.name,
        questionIndex,
        value,
        right,
        mistakes: errors,
        earnedStars: right ? starsForMistakes(errors) : null,
      ),
    );
    hintText = right
        ? 'Correct!'
        : errors == 1
        ? question.firstHint
        : question.correctiveExplanation;
    showResult = right;
    if (playCompleted) {
      GameProgress.recordCompletion(
        buildAndRegroupIILesson.id,
        GameResult(
          firstTryCorrectForStage(attempts, 'play'),
          5,
          List.unmodifiable(attempts),
        ),
      );
    }
    _changed();
  }

  void dismissResult() {
    showResult = false;
    next();
  }

  void resetSession() {
    GameProgress.startRetake('build_and_regroup_ii');
    stage = BuildRegroupStage.learn;
    learnPage = guidedPage = playPage = 0;
    learnCompleted = exploreCompleted = false;
    attempts.clear();
    showResult = false;
    resetExplore();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
