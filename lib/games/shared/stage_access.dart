import 'game_progress.dart';

/// Tracks activities reached through the normal Next/completion flow.
/// Revisiting earlier activities keeps later unlocked tabs available.
class StageAccess {
  StageAccess({this.lessonId});
  final String? lessonId;
  int highest = 0;
  void observe(int stage) {
    if (stage > highest) highest = stage.clamp(0, 4);
  }

  bool allows(int target, int current) {
    if (lessonId != null && GameProgress.canReview(lessonId!)) {
      return target >= 0 && target <= 3;
    }
    observe(current);
    return target >= 0 && target <= highest;
  }
}
