import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/game_catalog.dart';
import 'package:subraventure_app/games/shared/lesson_screen.dart';
import 'package:subraventure_app/games/shared/session_layout.dart';

void main() {
  for (final size in [
    const Size(390, 844),
    const Size(320, 568),
    const Size(430, 932),
    const Size(844, 390),
    const Size(768, 1024),
  ]) {
    testWidgets('Every session matches Session 1 navigation at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      List<Rect>? reference;
      List<Rect>? referenceActivity;
      for (final lesson in lessons) {
        await tester.pumpWidget(
          MaterialApp(home: LessonScreen(lesson: lesson)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        final tabs = find.byType(SessionStageButton);
        expect(
          find.byType(SingleChildScrollView),
          findsNothing,
          reason: lesson.title,
        );
        expect(find.byType(Scrollbar), findsNothing, reason: lesson.title);
        expect(tabs, findsNWidgets(4), reason: lesson.title);
        if (lesson == lessons.first) {
          referenceActivity = [
            tester.getRect(find.byKey(const ValueKey('teacher-frame-0'))),
            tester.getRect(
              find.byKey(const ValueKey('place-value-speech-bubble')),
            ),
            tester.getRect(find.byKey(const ValueKey('place-value-board'))),
          ];
        } else if (find.byType(SessionActivity).evaluate().isNotEmpty) {
          final scene = tester.widget<SessionActivity>(
            find.byType(SessionActivity),
          );
          final bounds = [
            tester.getRect(find.byWidget(scene.teacher)),
            tester.getRect(find.byType(SessionSpeechBubble)),
            tester.getRect(
              find.byKey(const ValueKey('session-activity-board')),
            ),
          ];
          for (var i = 0; i < bounds.length; i++) {
            expect(
              bounds[i].left,
              closeTo(referenceActivity![i].left, .2),
              reason: '${lesson.title} activity $i left',
            );
            expect(
              bounds[i].top,
              closeTo(referenceActivity[i].top, .2),
              reason: '${lesson.title} activity $i top',
            );
            expect(
              bounds[i].width,
              closeTo(referenceActivity[i].width, .2),
              reason: '${lesson.title} activity $i width',
            );
            expect(
              bounds[i].height,
              closeTo(referenceActivity[i].height, .2),
              reason: '${lesson.title} activity $i height',
            );
          }
        }
        final rects = [
          for (var i = 0; i < 4; i++) tester.getRect(tabs.at(i)),
          tester.getRect(find.byTooltip('Replay')),
          tester.getRect(find.byTooltip('Next')),
          tester.getRect(find.byTooltip('Back to map')),
        ];
        reference ??= rects;
        for (var i = 0; i < rects.length; i++) {
          expect(
            rects[i].left,
            closeTo(reference[i].left, .2),
            reason: '${lesson.title} control $i left',
          );
          expect(
            rects[i].top,
            closeTo(reference[i].top, .2),
            reason: '${lesson.title} control $i top',
          );
          expect(
            rects[i].width,
            closeTo(reference[i].width, .2),
            reason: '${lesson.title} control $i width',
          );
          expect(
            rects[i].height,
            closeTo(reference[i].height, .2),
            reason: '${lesson.title} control $i height',
          );
        }
        for (final text in ['LEARN', 'EXPLORE', 'SIMULATE', 'PLAY']) {
          final label = find.descendant(of: tabs, matching: find.text(text));
          expect(tester.widget<Text>(label).style!.fontSize, 25);
        }
        expect(tester.takeException(), isNull, reason: lesson.title);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  }
}
