import '../shared/stage_access.dart';

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../shared/game_progress.dart';
import '../shared/lesson_definition.dart';
import 'practice_zone_ii_audio.dart';
import 'practice_zone_ii_lesson.dart';

enum PracticeIIStage { learn, explore, simulate, play, complete }

class PracticeZoneIIController extends ChangeNotifier {
  final stageAccess = StageAccess(lessonId: 'practice_zone_ii');
  bool unlocked(PracticeIIStage value) =>
      stageAccess.allows(value.index, stage.index);
  PracticeZoneIIController({this.preferences});
  static const storageKey = 'subtraventure.session7.activity.v1';
  final SharedPreferencesAsync? preferences;
  SharedPreferencesAsync? _storage;
  SharedPreferencesAsync get storage =>
      _storage ??= preferences ?? SharedPreferencesAsync();
  Future<void> _pending = Future.value();
  bool _closed = false, ready = false, saveFailed = false;
  PracticeIIStage stage = PracticeIIStage.learn;
  int learnPage = 0, questionIndex = 0, focus = 0;
  int? selectedCard;
  bool identifiedError = false, correctionShown = false, showResult = false;
  String feedback = '';
  final digits = ['', ''];
  final attempts = <AnswerAttempt>[];
  final exploreResponses = <int>[];

  bool get assessment =>
      stage == PracticeIIStage.simulate || stage == PracticeIIStage.play;
  List<GameQuestion> get questions => stage == PracticeIIStage.simulate
      ? practiceZoneIILesson.simulate
      : practiceZoneIILesson.play;
  GameQuestion get question => questions[questionIndex];
  bool get missingNumber => assessment && question.prompt.contains('□');
  bool get errorQuestion =>
      stage == PracticeIIStage.simulate && questionIndex == 5;
  int get missingTop => stage == PracticeIIStage.simulate ? 46 : 44;
  int get missingRemainder => stage == PracticeIIStage.simulate ? 21 : 19;
  bool solvedAt(String phase, int index) =>
      attempts.any((a) => a.stage == phase && a.question == index && a.correct);
  bool get solved => assessment && solvedAt(stage.name, questionIndex);
  int get mistakes => mistakesForQuestion(attempts, stage.name, questionIndex);
  bool get extraPractice =>
      assessment && questionIndex >= questionsPerAssessment;
  bool get canReview =>
      stage != PracticeIIStage.play ||
      attempts.any((a) => a.stage == 'play' && a.question == questionIndex);
  bool get correctionAvailable => exploreResponses.isNotEmpty;
  int get score => earnedSessionStars(attempts);
  int get correctAnswers => attempts
      .where((a) => a.correct)
      .map((a) => '${a.stage}:${a.question}')
      .toSet()
      .length;
  bool get inputComplete => digits.every((d) => d.isNotEmpty);
  String get input => digits.join();
  bool get canNext => switch (stage) {
    PracticeIIStage.learn || PracticeIIStage.complete => true,
    PracticeIIStage.explore => identifiedError && correctionShown,
    _ => solved,
  };
  String get narration => switch (stage) {
    PracticeIIStage.learn => practiceZoneIILesson.learn[learnPage],
    PracticeIIStage.explore =>
      correctionShown ? practice2CorrectionNarration : practice2ExploreIntro,
    PracticeIIStage.simulate => assessmentNarration(
      practiceZoneIILesson.simulateIntro,
      missingNumber ? practice2Audio['missing_simulate']! : question.prompt,
      questionIndex,
      attempts,
      'simulate',
    ),
    PracticeIIStage.play => assessmentNarration(
      practiceZoneIILesson.playIntro,
      missingNumber ? practice2Audio['missing_play']! : question.prompt,
      questionIndex,
      attempts,
      'play',
    ),
    PracticeIIStage.complete => 'Well done, Math Explorer! You completed Practice Zone II. Keep practicing and checking your answers.',
  };

  Future<void> initialize({bool freshStart = false}) async {
    if (freshStart) GameProgress.startRetake('practice_zone_ii');
    try {
      final raw = freshStart ? null : await storage.getString(storageKey);
      if (_closed) return;
      if (raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        if (data['stage'] == 'complete' &&
            GameProgress.activeRetakes.contains('practice_zone_ii')) {
          data.clear();
        }
        if (data['version'] == 1) {
          stage = PracticeIIStage.values.firstWhere(
            (s) => s.name == data['stage'],
            orElse: () => PracticeIIStage.learn,
          );
          stageAccess.observe(
            (data['highestStage'] as int? ?? stage.index).clamp(0, 4),
          );
          learnPage = (data['learnPage'] as int? ?? 0).clamp(0, 3);
          questionIndex = (data['questionIndex'] as int? ?? 0).clamp(0, 5);
          final selected = data['selectedCard'];
          if (selected is int && selected >= 0 && selected < 3) {
            selectedCard = selected;
          }
          exploreResponses.addAll(
            (data['exploreResponses'] as List? ?? []).whereType<int>().where(
              (i) => i >= 0 && i < 3,
            ),
          );
          identifiedError =
              data['identifiedError'] == true && exploreResponses.isNotEmpty;
          correctionShown =
              data['correctionShown'] == true && exploreResponses.isNotEmpty;
          for (final entry in data['attempts'] as List? ?? []) {
            try {
              final a = AnswerAttempt.fromJson(entry);
              if (a.question < 6) attempts.add(a);
            } on FormatException {
              /* Preserve valid responses. */
            }
          }
          final saved = data['digits'] as List? ?? [];
          for (var i = 0; i < saved.length && i < 2; i++) {
            if (saved[i] is String && RegExp(r'^\d?$').hasMatch(saved[i])) {
              digits[i] = saved[i];
            }
          }
        }
      }
    } catch (_) {
      /* A missing or damaged draft must not erase earned results. */
    }
    if (_closed) return;
    if (!freshStart && GameProgress.canReview('practice_zone_ii')) {
      stage = PracticeIIStage.learn;
      learnPage = 0;
    }
    ready = true;
    _restoreAnswer();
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
    'identifiedError': identifiedError,
    'correctionShown': correctionShown,
    'exploreResponses': List.of(exploreResponses),
    'digits': List.of(digits),
    'attempts': attempts.map((a) => a.toJson()).toList(),
  };
  void _changed() {
    if (_closed) return;
    stageAccess.observe(stage.index);
    final value = jsonEncode(snapshot());
    _pending = _pending.then((_) async {
      try {
        await storage.setString(storageKey, value);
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

  void _restoreAnswer() {
    if (assessment && solved && int.tryParse(question.answer) != null) {
      final answer = question.answer.padLeft(2, '0');
      digits[0] = answer[0];
      digits[1] = answer[1];
    }
  }

  void selectStage(PracticeIIStage value) {
    if (!unlocked(value)) return;
    stage = value;
    learnPage = questionIndex = 0;
    feedback = '';
    showResult = false;
    _clearInput();
    _restoreAnswer();
    _changed();
  }

  void chooseCard(int index) {
    if (index < 0 || index > 2) return;
    selectedCard = index;
    feedback = '';
    _changed();
  }

  void checkChoice() {
    if (selectedCard == null) {
      feedback = practice2Audio['select_first']!;
      _changed();
      return;
    }
    exploreResponses.add(selectedCard!);
    identifiedError = identifiedError || selectedCard == 0;
    feedback =
        practice2Audio[selectedCard == 0
            ? 'explore_correct'
            : 'explore_retry']!;
    _changed();
  }

  void showCorrection() {
    if (!correctionAvailable) {
      feedback = practice2Audio['select_first']!;
      _changed();
      return;
    }
    correctionShown = true;
    identifiedError = true;
    selectedCard = 0;
    feedback = '42 − 17 = 25. Check: 25 + 17 = 42.';
    _changed();
  }

  void setFocus(int place) {
    focus = place.clamp(0, 1);
    notifyListeners();
  }

  void typeDigit(int digit) {
    if (!assessment || solved || showResult || digit < 0 || digit > 9) return;
    digits[focus] = '$digit';
    if (focus == 0) focus = 1;
    feedback = '';
    _changed();
  }

  void backspace() {
    if (solved) return;
    if (focus == 1 && digits[1].isEmpty) focus = 0;
    digits[focus] = '';
    feedback = '';
    _changed();
  }

  String get hintMessage => stage == PracticeIIStage.play && !canReview
      ? practice2Audio['play_locked']!
      : assessment
      ? question.explanation
      : stage == PracticeIIStage.learn
      ? 'Add the difference and the number subtracted. Does the sum match the starting number?'
      : 'Check the ones first. Regroup when the starting ones are not enough.';

  void hint() {
    feedback = hintMessage;
    _changed();
  }

  void answer(String value) {
    if (!assessment || solved) return;
    final right = value == question.answer, count = mistakes;
    attempts.add(
      AnswerAttempt(
        stage.name,
        questionIndex,
        value,
        right,
        mistakes: right ? count : count + 1,
        earnedStars: right && !extraPractice ? starsForMistakes(count) : null,
      ),
    );
    feedback = right
        ? 'Correct! ${question.explanation}'
        : count == 0
        ? 'Try again. Check your tens and ones.'
        : 'Review this step. ${question.explanation}';
    showResult = right;
    _changed();
  }

  void submit() {
    if (!assessment || errorQuestion) return;
    if (!inputComplete) {
      feedback = practice2Audio['input_needed']!;
      _changed();
      return;
    }
    answer(int.parse(input).toString());
  }

  void next() {
    if (!canNext) return;
    feedback = '';
    showResult = false;
    _clearInput();
    switch (stage) {
      case PracticeIIStage.learn:
        if (learnPage < 3) {
          learnPage++;
        } else {
          stage = PracticeIIStage.explore;
        }
      case PracticeIIStage.explore:
        stage = PracticeIIStage.simulate;
        questionIndex = 0;
      case PracticeIIStage.simulate:
        if (questionIndex < 5) {
          questionIndex++;
        } else {
          stage = PracticeIIStage.play;
          questionIndex = 0;
        }
      case PracticeIIStage.play:
        if (questionIndex < 5) {
          questionIndex++;
        } else {
          stage = PracticeIIStage.complete;
          GameProgress.recordCompletion(
            practiceZoneIILesson.id,
            GameResult(
              firstTryCorrectForStage(attempts, 'play'),
              questionsPerAssessment,
              List.unmodifiable(attempts),
            ),
          );
        }
      case PracticeIIStage.complete:
        break;
    }
    _restoreAnswer();
    _changed();
  }

  void previous() {
    feedback = '';
    showResult = false;
    _clearInput();
    if (stage == PracticeIIStage.learn) {
      learnPage = (learnPage - 1).clamp(0, 3);
    } else if (assessment && questionIndex > 0) {
      questionIndex--;
    } else {
      stage = PracticeIIStage.values[stage.index - 1];
      questionIndex = 0;
    }
    _restoreAnswer();
    _changed();
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
