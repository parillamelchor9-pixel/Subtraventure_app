import 'package:flutter/material.dart';

import 'question_rewards.dart';
export 'question_rewards.dart' show starsForMistakes;

const questionResultAssets =
    'assets/images/subtraventure_question_result_assets/subtraventure_question_result_assets/';

/// One large card, with the stars and Next button layered over its edges.
class QuestionResultPanel extends StatelessWidget {
  const QuestionResultPanel({
    super.key,
    required this.mistakes,
    required this.onNext,
  });
  final int mistakes;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    label:
        'Good job! You earned ${starsForMistakes(mistakes)} ${starsForMistakes(mistakes) == 1 ? 'star' : 'stars'}!',
    child: SizedBox(
      width: 560,
      height: 590,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 66,
            width: 560,
            height: 460,
            child: Image.asset(
              '${questionResultAssets}good_job_panel.png',
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          ),
          _star(0, 112, 39, 128),
          _star(2, 320, 39, 128),
          _star(1, 205, 0, 150),
          Positioned(
            left: 104,
            top: 346,
            width: 352,
            height: 80,
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xffffefc8), Color(0xffffdda6)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 5,
                  ),
                  child: Column(
                    children: [
                      const Expanded(
                        flex: 6,
                        child: _ResultLabel(
                          'Good Job!',
                          color: Color(0xffffc400),
                          outline: Color(0xff743000),
                          size: 46,
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: _ResultLabel(
                          'You earned ${starsForMistakes(mistakes)} ${starsForMistakes(mistakes) == 1 ? 'star' : 'stars'}!',
                          textKey: const ValueKey('question-result-message'),
                          color: const Color(0xff592300),
                          outline: Colors.white,
                          size: 29,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 80,
            top: 451,
            width: 400,
            height: 134,
            child: FilledButton(
              key: const ValueKey('question-result-next'),
              onPressed: onNext,
              style: FilledButton.styleFrom(
                padding: EdgeInsets.zero,
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(60),
                ),
              ),
              child: Image.asset(
                '${questionResultAssets}next_button.png',
                fit: BoxFit.contain,
                semanticLabel: 'Next question',
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _star(int index, double left, double top, double size) => Positioned(
    left: left,
    top: top,
    width: size,
    height: size,
    child: Image.asset(
      '$questionResultAssets${index < starsForMistakes(mistakes) ? 'yellow' : 'gray'}_star_1.png',
      key: ValueKey('question-result-star-$index'),
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    ),
  );
}

class _ResultLabel extends StatelessWidget {
  const _ResultLabel(
    this.text, {
    required this.color,
    required this.outline,
    required this.size,
    this.textKey,
  });
  final String text;
  final Color color, outline;
  final double size;
  final Key? textKey;
  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Text(
          text,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w900,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5
              ..strokeJoin = StrokeJoin.round
              ..color = outline,
          ),
        ),
        Text(
          text,
          key: textKey,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    ),
  );
}
