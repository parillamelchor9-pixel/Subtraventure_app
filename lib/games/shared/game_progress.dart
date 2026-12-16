import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'question_rewards.dart';
export 'question_rewards.dart';

/// Introduce an assessment at its first unanswered question only. Returning
/// to a completed first question must not repeat the stage introduction.
bool showAssessmentIntro(
  int index,
  Iterable<AnswerAttempt> attempts,
  String stage,
) =>
    index == 0 &&
    !attempts.any((attempt) => attempt.stage == stage && attempt.correct);

String assessmentNarration(
  String intro,
  String prompt,
  int index,
  Iterable<AnswerAttempt> attempts,
  String stage,
) => showAssessmentIntro(index, attempts, stage)
    ? '$intro $prompt'.trim()
    : prompt;

/// Retries after a question is solved never alter its original award.
int mistakesForQuestion(
  Iterable<AnswerAttempt> attempts,
  String stage,
  int question,
) {
  var mistakes = 0;
  for (final attempt in attempts) {
    if (attempt.stage != stage || attempt.question != question) continue;
    if (attempt.correct) break;
    mistakes++;
  }
  return mistakes;
}

/// Award once per question, only when correct, with at most 15 per stage.
int earnedStageStars(Iterable<AnswerAttempt> attempts, String stage) {
  if (stage != 'simulate' && stage != 'play') return 0;
  final credited = <int>{};
  final mistakes = <int, int>{};
  var stars = 0;
  for (final attempt in attempts) {
    final index = attempt.question;
    if (attempt.stage != stage ||
        index < 0 ||
        index >= questionsPerAssessment ||
        credited.contains(index)) {
      continue;
    }
    if (attempt.correct) {
      stars += starsForMistakes(mistakes[index] ?? 0);
      credited.add(index);
    } else {
      mistakes[index] = (mistakes[index] ?? 0) + 1;
    }
  }
  return stars;
}

int earnedSessionStars(Iterable<AnswerAttempt> attempts) =>
    earnedStageStars(attempts, 'simulate') + earnedStageStars(attempts, 'play');

int firstTryCorrectForStage(Iterable<AnswerAttempt> attempts, String stage) {
  final first = <int, AnswerAttempt>{};
  for (final attempt in attempts) {
    if (attempt.stage == stage &&
        attempt.question >= 0 &&
        attempt.question < questionsPerAssessment) {
      first.putIfAbsent(attempt.question, () => attempt);
    }
  }
  return first.values.where((attempt) => attempt.correct).length;
}

class AnswerAttempt {
  const AnswerAttempt(
    this.stage,
    this.question,
    this.answer,
    this.correct, {
    this.mistakes,
    this.earnedStars,
  });
  final String stage, answer;
  final int question;
  final bool correct;
  final int? mistakes, earnedStars;

  Map<String, Object> toJson() => {
    'stage': stage,
    'question': question,
    'answer': answer,
    'correct': correct,
    'mistakes': ?mistakes,
    'earnedStars': ?earnedStars,
  };

  factory AnswerAttempt.fromJson(Object? value) {
    if (value
        case {
          'stage': final String stage,
          'question': final int question,
          'answer': final String answer,
          'correct': final bool correct,
        }
        when (stage == 'simulate' || stage == 'play') && question >= 0) {
      final mistakes = value['mistakes'];
      final stars = value['earnedStars'];
      if (mistakes != null && (mistakes is! int || mistakes < 0) ||
          stars != null &&
              (stars is! int || stars < 1 || stars > 3 || !correct)) {
        throw const FormatException('Invalid question reward');
      }
      return AnswerAttempt(
        stage,
        question,
        answer,
        correct,
        mistakes: mistakes as int?,
        earnedStars: stars as int?,
      );
    }
    throw const FormatException('Invalid answer attempt');
  }
}

class GameResult {
  const GameResult(this.firstTryCorrect, this.total, this.attempts);
  final int firstTryCorrect, total;
  final List<AnswerAttempt> attempts;
  int get simulateStars => earnedStageStars(attempts, 'simulate');
  int get playStars => earnedStageStars(attempts, 'play');
  int get totalStars => simulateStars + playStars;

  Map<String, Object> toJson() => {
    'firstTryCorrect': firstTryCorrect,
    'total': total,
    'simulateStars': simulateStars,
    'playStars': playStars,
    'totalStars': totalStars,
    'attempts': attempts.map((attempt) => attempt.toJson()).toList(),
  };

  factory GameResult.fromJson(Object? value) {
    if (value
        case {
          'firstTryCorrect': final int score,
          'total': final int total,
          'attempts': final List<dynamic> attempts,
        }
        when total > 0 && score >= 0 && score <= total) {
      return GameResult(
        score,
        total,
        List.unmodifiable(attempts.map(AnswerAttempt.fromJson)),
      );
    }
    throw const FormatException('Invalid lesson result');
  }
}

/// Completed lessons restore map unlocks, badges, scores, and response history.
class GameProgress {
  // Temporary UI review only; never written to saved lesson results.
  static bool reviewAllSessions = false;
  static void setSessionReview(bool enabled) {
    if (reviewAllSessions == enabled) return;
    reviewAllSessions = enabled;
    changes.value++;
  }

  static bool achievementUnlocked(String lessonId) =>
      reviewAllSessions || results.containsKey(lessonId);
  static int? achievementStars(String lessonId) =>
      reviewAllSessions ? 30 : results[lessonId]?.totalStars;

  static final drafts = <String, Map<String, dynamic>>{};
  static void saveDraft(String id, Map<String, dynamic> value) {
    drafts[id] = value;
    _saveProgress();
  }

  static final results = <String, GameResult>{};
  static final changes = ValueNotifier<int>(0);
  static final activeRetakes = <String>{};
  static bool canReview(String lessonId) =>
      reviewAllSessions ||
      results.containsKey(lessonId) && !activeRetakes.contains(lessonId);

  static void startRetake(String lessonId) {
    drafts.remove(lessonId);
    if (!results.containsKey(lessonId) || !activeRetakes.add(lessonId)) return;
    _saveProgress();
  }

  static const storageKey = 'subtraventure.lesson_progress.v1';
  static SharedPreferencesAsync? _preferences;
  static Future<void> _saveQueue = Future<void>.value();

  /// Called before the first screen, so the map never renders stale locks.
  static Future<void> initialize({SharedPreferencesAsync? preferences}) async {
    await _saveQueue;
    reviewAllSessions = false;
    drafts.clear();
    results.clear();
    activeRetakes.clear();
    try {
      _preferences = preferences ?? SharedPreferencesAsync();
      final stored = await _preferences!.getString(storageKey);
      if (stored == null) return;
      final decoded = jsonDecode(stored);
      if (decoded is Map && decoded['drafts'] is Map) {
        for (final e in (decoded['drafts'] as Map).entries) {
          if (e.key is String && e.value is Map) {
            drafts[e.key as String] = Map<String, dynamic>.from(e.value as Map);
          }
        }
      }
      if (decoded case {
        'version': 1,
        'results': final Map<String, dynamic> saved,
      }) {
        for (final entry in saved.entries) {
          try {
            results[entry.key] = GameResult.fromJson(entry.value);
          } on FormatException {
            // One damaged lesson must not erase other completed lessons.
          }
        }
      }
      if (decoded is Map && decoded['activeRetakes'] is List) {
        activeRetakes.addAll(
          (decoded['activeRetakes'] as List).whereType<String>().where(
            results.containsKey,
          ),
        );
      }
    } catch (error) {
      debugPrint('Could not restore saved lesson progress: $error');
    }
  }

  /// Keep the best earned result. A retake never removes stars or map unlocks.
  static void recordCompletion(String lessonId, GameResult result) {
    final previous = results[lessonId];
    results[lessonId] =
        previous != null && previous.totalStars > result.totalStars
        ? previous
        : result;
    activeRetakes.remove(lessonId);
    changes.value++;
    _saveProgress();
  }

  static void _saveProgress() {
    final preferences = _preferences;
    if (preferences == null) return;
    final snapshot = jsonEncode({
      'version': 1,
      'drafts': drafts,
      'results': results.map((id, value) => MapEntry(id, value.toJson())),
      'activeRetakes': activeRetakes.toList(),
    });
    _saveQueue = _saveQueue
        .then((_) => preferences.setString(storageKey, snapshot))
        .catchError((Object error) {
          debugPrint('Could not save lesson progress: $error');
        });
  }

  static Future<void> flush() => _saveQueue;
}
