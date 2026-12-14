import 'place_value/place_value_lesson.dart';
import 'regrouping/regrouping_lesson.dart';
import 'build_and_regroup_i/build_and_regroup_i_lesson.dart';
import 'build_and_regroup_ii/build_and_regroup_ii_lesson.dart';
import 'quick_subtract/quick_subtract_lesson.dart';
import 'practice_zone_i/practice_zone_i_lesson.dart';
import 'practice_zone_ii/practice_zone_ii_lesson.dart';
import 'story_solver/story_solver_lesson.dart';
import 'shared/lesson_definition.dart';

const lessons = <LessonDefinition>[
  placeValueLesson,
  regroupingLesson,
  buildAndRegroupILesson,
  buildAndRegroupIILesson,
  quickSubtractLesson,
  practiceZoneILesson,
  practiceZoneIILesson,
  storySolverLesson,
];

List<LessonDefinition> lessonsForSession(String name) => switch (name) {
  'Build & Regroup' => [buildAndRegroupILesson, buildAndRegroupIILesson],
  'Practice Zone' => [practiceZoneILesson, practiceZoneIILesson],
  _ =>
    lessons
        .where((lesson) => lesson.title.toLowerCase() == name.toLowerCase())
        .toList(),
};
