import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/shared/question_result_panel.dart';

void main() {
  for (final mistakes in [0, 1, 3]) {
    testWidgets(
      'Large question result shows the correct message and stars after $mistakes mistakes',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var nextPressed = false;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 340,
                  height: 400,
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: QuestionResultPanel(
                      mistakes: mistakes,
                      onNext: () => nextPressed = true,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final award = starsForMistakes(mistakes);
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey('question-result-message')),
              )
              .data,
          'You earned $award ${award == 1 ? 'star' : 'stars'}!',
        );
        final images = tester.widgetList<Image>(find.byType(Image)).toList();
        final names = images.map(
          (image) => (image.image as AssetImage).assetName,
        );
        expect(
          names.where((name) => name.contains('yellow_star_')),
          hasLength(award),
        );
        expect(
          names.where((name) => name.contains('gray_star_')),
          hasLength(3 - award),
        );
        expect(images.every((image) => image.fit == BoxFit.contain), isTrue);
        final card = tester.getRect(find.byType(QuestionResultPanel));
        final centerStar = tester.getRect(
          find.byKey(const ValueKey('question-result-star-1')),
        );
        final leftStar = tester.getRect(
          find.byKey(const ValueKey('question-result-star-0')),
        );
        expect(card.width, greaterThanOrEqualTo(330));
        expect(centerStar.width, greaterThan(leftStar.width));
        expect(centerStar.top, lessThan(leftStar.top));
        expect(
          tester
              .getRect(find.byKey(const ValueKey('question-result-next')))
              .width,
          greaterThan(card.width * .6),
        );
        expect(card.left, greaterThanOrEqualTo(0));
        expect(card.right, lessThanOrEqualTo(360));
        expect(card.bottom, lessThanOrEqualTo(640));
        await tester.tap(find.byKey(const ValueKey('question-result-next')));
        expect(nextPressed, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
