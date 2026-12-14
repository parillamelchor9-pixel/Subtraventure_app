import '../shared/stage_access.dart';

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../shared/game_progress.dart';
import '../shared/lesson_definition.dart';
import 'practice_zone_i_lesson.dart';

enum PracticeStage { learn, explore, simulate, play, complete }

class PracticeWorkspace {
  PracticeWorkspace(this.start, this.takeAway);
  final int start, takeAway;
  int? exchangedRod;
  final removedOnes = <int>{}, removedTens = <int>{};
  int tries = 0;
  bool solved = false, explanation = false;
  bool get needsExchange => start % 10 < takeAway % 10;
  int get tens =>
      start ~/ 10 - (exchangedRod == null ? 0 : 1) - removedTens.length;
  int get ones =>
      start % 10 + (exchangedRod == null ? 0 : 10) - removedOnes.length;
  int get cubeCount => start % 10 + (exchangedRod == null ? 0 : 10);
  bool get blocksComplete =>
      removedOnes.length == takeAway % 10 &&
      removedTens.length == takeAway ~/ 10;
  bool get takingOnes =>
      (!needsExchange || exchangedRod != null) &&
      removedOnes.length < takeAway % 10;
  Map<String, Object?> toJson() => {
    'exchangedRod': exchangedRod,
    'ones': removedOnes.toList(),
    'tens': removedTens.toList(),
    'tries': tries,
    'solved': solved,
    'explanation': explanation,
  };
  void restore(Map<String, dynamic> data) {
    final rod = data['exchangedRod'];
    if (needsExchange && rod is int && rod >= 0 && rod < start ~/ 10) {
      exchangedRod = rod;
    }
    removedOnes.addAll(
      (data['ones'] as List? ?? [])
          .whereType<int>()
          .where((i) => i >= 0 && i < cubeCount)
          .take(takeAway % 10),
    );
    removedTens.addAll(
      (data['tens'] as List? ?? [])
          .whereType<int>()
          .where((i) => i >= 0 && i < start ~/ 10 && i != exchangedRod)
          .take(takeAway ~/ 10),
    );
    tries = data['tries'] is int && data['tries'] >= 0 ? data['tries'] : 0;
    solved = data['solved'] == true;
    explanation = data['explanation'] == true;
  }
}

class PracticeZoneIController extends ChangeNotifier {
  final stageAccess = StageAccess(lessonId: 'practice_zone_i');
  bool unlocked(PracticeStage value) =>
      stageAccess.allows(value.index, stage.index);
  PracticeZoneIController({this.preferences});
  static const storageKey = 'subtraventure.session6.activity.v1';
  final SharedPreferencesAsync? preferences;
  SharedPreferencesAsync? _storage;
  SharedPreferencesAsync get storage =>
      _storage ??= preferences ?? SharedPreferencesAsync();
  Future<void> _pending = Future.value();
  bool _closed = false, ready = false;
  PracticeStage stage = PracticeStage.learn;
  int learnPage = 0, questionIndex = 0, focus = 0;
  int? selectedCard;
  bool workspaceOpen = false, showResult = false, saveFailed = false;
  String feedback = '';
  final digits = ['', ''];
  final attempts = <AnswerAttempt>[];
  final completedCards = <int>{};
  final workspaces = [
    PracticeWorkspace(57, 4),
    PracticeWorkspace(68, 32),
    PracticeWorkspace(42, 19),
  ];
  static const names = ['Easy', 'Medium', 'Challenge'];
  PracticeWorkspace get workspace => workspaces[selectedCard ?? 0];
  bool get assessment =>
      stage == PracticeStage.simulate || stage == PracticeStage.play;
  List<GameQuestion> get questions => stage == PracticeStage.simulate
      ? practiceZoneILesson.simulate
      : practiceZoneILesson.play;
  GameQuestion get question => questions[questionIndex];
  bool get solved => attempts.any(
    (a) => a.stage == stage.name && a.question == questionIndex && a.correct,
  );
  bool get extraPractice =>
      assessment && questionIndex >= questionsPerAssessment;
  int get mistakes => mistakesForQuestion(attempts, stage.name, questionIndex);
  int get score => earnedSessionStars(attempts);
  int get correctAnswers => attempts
      .where((a) => a.correct)
      .map((a) => '${a.stage}:${a.question}')
      .toSet()
      .length;
  String get input => digits.join();
  bool get inputComplete => digits.every((d) => d.isNotEmpty);
  bool get canNext => switch (stage) {
    PracticeStage.learn || PracticeStage.complete => true,
    PracticeStage.explore =>
      workspaceOpen ? workspace.solved : completedCards.length == 3,
    _ => solved,
  };
  String get narration => switch (stage) {
    PracticeStage.learn => practiceZoneILesson.learn[learnPage],
    PracticeStage.explore => practiceZoneILesson.exploreDialogue.single,
    PracticeStage.simulate => assessmentNarration(
      practiceZoneILesson.simulateIntro,
      question.prompt,
      questionIndex,
      attempts,
      'simulate',
    ),
    PracticeStage.play => assessmentNarration(
      practiceZoneILesson.playIntro,
      question.prompt,
      questionIndex,
      attempts,
      'play',
    ),
    PracticeStage.complete => 'Well done, Math Explorer! You completed Practice Zone I. Keep practicing and checking your answers.',
  };

  Future<void> initialize({bool freshStart = false}) async {
    if (freshStart) GameProgress.startRetake('practice_zone_i');
    try {
      final raw = freshStart ? null : await storage.getString(storageKey);
      if (_closed) return;
      if (raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        if (data['stage'] == 'complete' &&
            GameProgress.activeRetakes.contains('practice_zone_i')) {
          data.clear();
        }
        if (data['version'] == 1) {
          final value = data['stage'];
          stage = PracticeStage.values.firstWhere(
            (s) => s.name == value,
            orElse: () => PracticeStage.learn,
          );
          stageAccess.observe(
            (data['highestStage'] as int? ?? stage.index).clamp(0, 4),
          );
          learnPage = (data['learnPage'] as int? ?? 0).clamp(0, 1);
          questionIndex = (data['questionIndex'] as int? ?? 0).clamp(0, 5);
          selectedCard =
              data['selectedCard'] is int &&
                  data['selectedCard'] >= 0 &&
                  data['selectedCard'] < 3
              ? data['selectedCard']
              : null;
          workspaceOpen = data['workspaceOpen'] == true && selectedCard != null;
          for (final item in data['attempts'] as List? ?? []) {
            try {
              final a = AnswerAttempt.fromJson(item);
              if (a.question < 6) {
                attempts.add(a);
              }
            } on FormatException {
              /* Keep other valid records. */
            }
          }
          final models = data['workspaces'] as List? ?? [];
          for (var i = 0; i < models.length && i < 3; i++) {
            workspaces[i].restore(Map<String, dynamic>.from(models[i]));
          }
          completedCards.addAll(
            (data['completedCards'] as List? ?? []).whereType<int>().where(
              (i) => i >= 0 && i < 3,
            ),
          );
          for (var i = 0; i < 3; i++) {
            if (workspaces[i].solved) completedCards.add(i);
          }
          final savedDigits = data['digits'] as List? ?? [];
          for (var i = 0; i < savedDigits.length && i < 2; i++) {
            if (savedDigits[i] is String &&
                RegExp(r'^\d?$').hasMatch(savedDigits[i])) {
              digits[i] = savedDigits[i];
            }
          }
        }
      }
    } catch (_) {
      /* Missing or damaged drafts never affect earned results. */
    }
    if (_closed) return;
    if (!freshStart && GameProgress.canReview('practice_zone_i')) {
      stage = PracticeStage.learn;
      learnPage = 0;
    }
    ready = true;
    _restoreSolvedInput();
    if (freshStart) {
      _changed();
    } else {
      notifyListeners();
    }
  }

  Map<String, Object?> snapshot() => {
    'version': 1,
    'stage': stage.name,
    'highestStage': stageAccess.highest,
    'learnPage': learnPage,
    'questionIndex': questionIndex,
    'selectedCard': selectedCard,
    'workspaceOpen': workspaceOpen,
    'digits': List.of(digits),
    'attempts': attempts.map((a) => a.toJson()).toList(),
    'workspaces': workspaces.map((w) => w.toJson()).toList(),
    'completedCards': completedCards.toList(),
  };
  void _changed() {
    if (_closed) return;
    stageAccess.observe(stage.index);
    final json = jsonEncode(snapshot());
    _pending = _pending.then((_) async {
      try {
        await storage.setString(storageKey, json);
        saveFailed = false;
      } catch (_) {
        saveFailed = true;
      }
    });
    notifyListeners();
  }

  Future<bool> flush() async {
    await _pending;
    return !saveFailed;
  }

  void _clearInput() {
    digits[0] = digits[1] = '';
    focus = 0;
  }

  void _restoreSolvedInput() {
    if (!assessment || !solved) return;
    final value = question.answer.padLeft(2, '0');
    digits[0] = value[0];
    digits[1] = value[1];
  }

  void selectStage(PracticeStage value) {
    if (!unlocked(value)) return;
    stage = value;
    learnPage = questionIndex = 0;
    showResult = false;
    workspaceOpen = false;
    feedback = '';
    _clearInput();
    _restoreSolvedInput();
    _changed();
  }

  void selectChallenge(int card) {
    if (card < 0 || card > 2) return;
    selectedCard = card;
    feedback = '';
    _changed();
  }

  void startChallenge() {
    if (selectedCard == null) return;
    workspaceOpen = true;
    feedback = '';
    _clearInput();
    _changed();
  }

  void backToCards() {
    workspaceOpen = false;
    feedback = '';
    _clearInput();
    _changed();
  }

  void setFocus(int place) {
    focus = place.clamp(0, 1);
    notifyListeners();
  }

  void typeDigit(int digit) {
    if (digit < 0 ||
        digit > 9 ||
        showResult ||
        assessment && solved ||
        workspaceOpen && workspace.solved) {
      return;
    }
    digits[focus] = '$digit';
    if (focus == 0) focus = 1;
    feedback = '';
    _changed();
  }

  void backspace() {
    if (focus == 1 && digits[1].isEmpty) focus = 0;
    digits[focus] = '';
    feedback = '';
    _changed();
  }

  void clearInput() {
    _clearInput();
    feedback = '';
    _changed();
  }

  String get hintMessage => assessment
      ? question.explanation
      : workspaceOpen
      ? 'Check the ones first. ${workspace.needsExchange ? 'Exchange one ten for ten ones.' : 'You have enough ones to subtract.'}'
      : 'Choose Easy, Medium, or Challenge. Try each problem first.';

  void hint() {
    feedback = hintMessage;
    _changed();
  }

  void invalid(String message) {
    feedback = message;
    _changed();
  }

  void tapTen(int index) {
    final w = workspace;
    if (!workspaceOpen ||
        w.solved ||
        index < 0 ||
        index >= w.start ~/ 10 ||
        index == w.exchangedRod ||
        w.removedTens.contains(index)) {
      return;
    }
    if (w.needsExchange && w.exchangedRod == null) {
      w.exchangedRod = index;
      feedback = 'One ten became ten ones. The total is still ${w.start}.';
    } else if (w.removedOnes.length < w.takeAway % 10) {
      feedback = 'Subtract the ones first.';
    } else if (w.removedTens.length < w.takeAway ~/ 10) {
      w.removedTens.add(index);
      feedback = '';
    } else {
      feedback = 'Keep the remaining tens. Count your answer.';
    }
    _changed();
  }

  void tapOne(int index) {
    final w = workspace;
    if (!workspaceOpen ||
        w.solved ||
        index < 0 ||
        index >= w.cubeCount ||
        w.removedOnes.contains(index)) {
      return;
    }
    if (w.needsExchange && w.exchangedRod == null) {
      feedback = 'Not enough ones. Exchange one ten first.';
    } else if (w.removedOnes.length < w.takeAway % 10) {
      w.removedOnes.add(index);
      feedback = '';
    } else {
      feedback = 'You have removed enough ones. Now check the tens.';
    }
    _changed();
  }

  void resetBlocks() {
    final w = workspace;
    // Completion stays earned even when the child reopens a model.
    w.exchangedRod = null;
    w.removedOnes.clear();
    w.removedTens.clear();
    w.explanation = false;
    w.solved = false;
    feedback = '';
    _clearInput();
    _changed();
  }

  void showExplanation() {
    if (workspace.tries == 0) {
      invalid('Try an answer first, then view the explanation.');
      return;
    }
    workspace.explanation = true;
    feedback = subtractionExplanation(workspace.start, workspace.takeAway);
    _changed();
  }

  void submitExplore() {
    final w = workspace;
    if (w.solved) return;
    if (!inputComplete && !w.blocksComplete) {
      invalid('Enter the tens and ones, or finish taking away the blocks.');
      return;
    }
    final answer = inputComplete ? int.parse(input) : w.tens * 10 + w.ones;
    w.tries++;
    w.solved = answer == w.start - w.takeAway;
    if (w.solved) completedCards.add(selectedCard!);
    feedback = w.solved ? 'Correct! ${w.start} − ${w.takeAway} = $answer.' : 'Try again. Check the ones, then the tens. You can view the explanation.';
    _changed();
  }

  void answer(String answer) {
    if (!assessment || solved) return;
    final count = mistakes, correct = answer == question.answer;
    attempts.add(
      AnswerAttempt(
        stage.name,
        questionIndex,
        answer,
        correct,
        mistakes: correct ? count : count + 1,
        earnedStars: correct && !extraPractice ? starsForMistakes(count) : null,
      ),
    );
    feedback = correct
        ? 'Correct! ${question.explanation}'
        : count == 0
        ? 'Try again. Check the ones place first.'
        : 'Let us work together. ${question.explanation}';
    showResult = correct;
    _changed();
  }

  void submitPlay() {
    if (!inputComplete) {
      invalid('Enter one digit for tens and one digit for ones.');
      return;
    }
    answer(int.parse(input).toString());
  }

  void next() {
    if (!canNext) return;
    showResult = false;
    feedback = '';
    _clearInput();
    switch (stage) {
      case PracticeStage.learn:
        if (learnPage == 0) {
          learnPage = 1;
        } else {
          stage = PracticeStage.explore;
        }
      case PracticeStage.explore:
        if (workspaceOpen) {
          workspaceOpen = false;
        } else {
          stage = PracticeStage.simulate;
          questionIndex = 0;
        }
      case PracticeStage.simulate:
        if (questionIndex < 5) {
          questionIndex++;
        } else {
          stage = PracticeStage.play;
          questionIndex = 0;
        }
      case PracticeStage.play:
        if (questionIndex < 5) {
          questionIndex++;
        } else {
          stage = PracticeStage.complete;
          GameProgress.recordCompletion(
            practiceZoneILesson.id,
            GameResult(
              firstTryCorrectForStage(attempts, 'play'),
              questionsPerAssessment,
              List.unmodifiable(attempts),
            ),
          );
        }
      case PracticeStage.complete:
        break;
    }
    _restoreSolvedInput();
    _changed();
  }

  void previous() {
    showResult = false;
    feedback = '';
    _clearInput();
    if (stage == PracticeStage.learn) {
      learnPage = 0;
    } else if (stage == PracticeStage.explore && workspaceOpen) {
      workspaceOpen = false;
    } else if (assessment && questionIndex > 0) {
      questionIndex--;
    } else {
      stage = PracticeStage.values[stage.index - 1];
      questionIndex = 0;
    }
    _restoreSolvedInput();
    _changed();
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
