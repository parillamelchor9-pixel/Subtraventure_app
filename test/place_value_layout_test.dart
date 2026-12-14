import 'support/completed_activity_fixture.dart';
import 'support/place_value_drag.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/place_value/place_value_screen.dart';
import 'package:subraventure_app/games/place_value/place_value_lesson.dart';
import 'package:subraventure_app/games/shared/question_result_panel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final size in [
    const Size(360, 640),
    const Size(390, 844),
    const Size(844, 390),
  ]) {
    testWidgets(
      'Place Value stages keep one background and separate controls at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(const MaterialApp(home: PlaceValueScreen()));
        await completedActivityFixture(tester);
        await tester.pump();
        for (final stage in PlaceValueStage.values) {
          await tester.tap(find.byTooltip(stage.name));
          await tester.pump(const Duration(milliseconds: 200));
          final images = tester.widgetList<Image>(find.byType(Image));
          final paths = images
              .map((image) => image.image)
              .whereType<AssetImage>()
              .map((image) => image.assetName)
              .toList();
          expect(
            paths
                .where((path) => path.endsWith('/place_value_background.png'))
                .length,
            1,
          );
          expect(paths.any((path) => path.contains('expected_ouput')), isFalse);
          final hint = tester.getRect(find.byTooltip('Hint'));
          final action = tester.getRect(
            find.byTooltip(stage == PlaceValueStage.learn ? 'Next' : 'Check'),
          );
          expect(hint.overlaps(action), isFalse);
          expect(action.bottom, lessThanOrEqualTo(size.height));
          for (final tab in PlaceValueStage.values) {
            expect(
              tester.getRect(find.byTooltip(tab.name)).bottom,
              lessThan(hint.top),
            );
          }
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox());
        await completedActivityFixture(tester);
      },
    );
  }

  for (final (size, errors) in [
    (const Size(360, 640), 0),
    (const Size(390, 844), 1),
    (const Size(844, 390), 2),
  ]) {
    testWidgets(
      'Place Value popup fits at $size and awards stars after $errors mistakes',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(const MaterialApp(home: PlaceValueScreen()));
        await completedActivityFixture(tester);
        await tester.pump();
        Future<void> press(Finder finder) async {
          await tester.tap(finder);
          await tester.pump(const Duration(milliseconds: 200));
        }

        void badge(int stars) => expect(
          find.descendant(
            of: find.byKey(const ValueKey('place-value-stars')),
            matching: find.text('$stars'),
          ),
          findsOneWidget,
        );
        expect(find.byType(QuestionResultPanel), findsNothing);
        await press(find.byTooltip('explore'));
        expect(find.byType(QuestionResultPanel), findsNothing);
        badge(0);
        await press(find.byTooltip('simulate'));
        final first = placeValueLesson.simulate.first;
        final wrong = first.options.firstWhere(
          (answer) => answer != first.answer,
        );
        for (var i = 0; i < errors; i++) {
          await press(find.byKey(ValueKey('answer:$wrong')));
          await press(find.byTooltip('Check'));
          expect(find.byType(QuestionResultPanel), findsNothing);
          badge(0);
        }
        await press(find.byKey(ValueKey('answer:${first.answer}')));
        await press(find.byTooltip('Check'));
        final award = starsForMistakes(errors);
        expect(
          tester
              .widget<QuestionResultPanel>(find.byType(QuestionResultPanel))
              .mistakes,
          errors,
        );
        badge(award);
        final popup = tester.getRect(find.byType(QuestionResultPanel));
        expect(popup.left, greaterThanOrEqualTo(0));
        expect(popup.top, greaterThanOrEqualTo(0));
        expect(popup.right, lessThanOrEqualTo(size.width));
        expect(popup.bottom, lessThanOrEqualTo(size.height));
        final paths = tester
            .widgetList<Image>(
              find.descendant(
                of: find.byType(QuestionResultPanel),
                matching: find.byType(Image),
              ),
            )
            .map((image) => (image.image as AssetImage).assetName)
            .toList();
        expect(
          paths.where((path) => path.contains('yellow_star_')),
          hasLength(award),
        );
        expect(
          paths.where((path) => path.contains('gray_star_')),
          hasLength(3 - award),
        );
        await press(find.byKey(const ValueKey('question-result-next')));
        expect(find.byType(QuestionResultPanel), findsNothing);
        badge(award);
        await press(
          find.byKey(ValueKey('answer:${placeValueLesson.simulate[1].answer}')),
        );
        await press(find.byTooltip('Check'));
        expect(
          tester
              .widget<QuestionResultPanel>(find.byType(QuestionResultPanel))
              .mistakes,
          0,
        );
        badge(award + 3);
        await press(find.byKey(const ValueKey('question-result-next')));
        await press(find.byTooltip('play'));
        await press(find.byTooltip('Check'));
        expect(find.byType(QuestionResultPanel), findsNothing);
        badge(award + 3);
        // Clearing the blocks must not erase the failed answer or restore 3 stars.
        await press(find.byTooltip('Clear'));
        for (var i = 0; i < 3; i++) {
          await dragPlaceValueBlock(tester, ten: true);
        }
        for (var i = 0; i < 4; i++) {
          await dragPlaceValueBlock(tester, ten: false);
        }
        await press(find.byTooltip('Check'));
        expect(
          tester
              .widget<QuestionResultPanel>(find.byType(QuestionResultPanel))
              .mistakes,
          1,
        );
        badge(award + 5);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await completedActivityFixture(tester);
      },
    );
  }
}
