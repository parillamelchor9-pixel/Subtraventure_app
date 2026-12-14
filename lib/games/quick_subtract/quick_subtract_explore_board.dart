import 'package:flutter/material.dart';

import '../build_and_regroup_ii/session4_widgets.dart'
    show BaseTenRod, BaseTenCube;

const _ink = Color(0xff542100);
const _blue = Color(0xff0060ce);

/// The two comparison cards share fixed columns and reserve answer space.
class QuickSubtractExploreBoard extends StatelessWidget {
  const QuickSubtractExploreBoard({
    super.key,
    required this.methods,
    required this.onChoose,
  });
  final Map<int, bool> methods;
  final void Function(int card, bool regroup) onChoose;

  Widget _label(String text, {double size = 15, Color color = _ink}) =>
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          style: TextStyle(
            fontSize: size,
            color: color,
            fontWeight: FontWeight.w900,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _comparison(0),
      const SizedBox(height: 8),
      _comparison(1),
      const SizedBox(height: 6),
      Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: const Color(0xffe8ffe9),
          border: Border.all(color: const Color(0xff31b96b)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(Icons.lightbulb, color: Colors.amber, size: 24),
            const SizedBox(width: 4),
            Expanded(
              child: _label(
                'Look at ones → Choose → Watch the blocks.',
                size: 17,
                color: const Color(0xff005321),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _comparison(int card) => Container(
    key: ValueKey('quick-comparison-$card'),
    padding: const EdgeInsets.fromLTRB(5, 0, 5, 5),
    decoration: BoxDecoration(
      color: const Color(0xfffffbe6),
      border: Border.all(color: const Color(0xffffa62d), width: 1.5),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      children: [
        Container(
          width: 130,
          height: 28,
          decoration: BoxDecoration(
            color: const Color(0xfffff5cf),
            border: Border.all(color: Colors.orange, width: 1.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(child: _equation(card == 0 ? 22 : 28)),
        ),
        const SizedBox(height: 3),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 53,
              child: Column(
                children: [
                  _blocks(6, 4, height: 92),
                  if (card == 1)
                    SizedBox(
                      height: 85,
                      child: methods.containsKey(card)
                          ? _exchange()
                          : Center(
                              child: _label(
                                'Exchange 1 ten for 10 ones.',
                                size: 17,
                              ),
                            ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              flex: 47,
              child: Column(
                children: [
                  Container(
                    height: 28,
                    width: double.infinity,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: card == 0
                          ? const Color(0xffe5ffdc)
                          : const Color(0xffffdfdf),
                      border: Border.all(
                        color: card == 0
                            ? const Color(0xffa5e78c)
                            : const Color(0xffffb4b4),
                      ),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: _label(
                      card == 0 ? '4 ≥ 2' : '4 < 8',
                      size: 24,
                      color: card == 0
                          ? const Color(0xff008130)
                          : const Color(0xffda1024),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(flex: 10, child: _choice(card, true)),
                      const SizedBox(width: 3),
                      Expanded(flex: 13, child: _choice(card, false)),
                    ],
                  ),
                  if (card == 1)
                    SizedBox(
                      height: 67,
                      child: methods.containsKey(card)
                          ? _blocks(5, 14, height: 67)
                          : Center(child: _label('Choose a method.', size: 17)),
                    ),
                  Container(
                    height: 30,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xfffff9de),
                      border: Border.all(color: Colors.orange, width: 1.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: methods.containsKey(card)
                          ? _equation(
                              card == 0 ? 22 : 28,
                              answer: card == 0 ? 42 : 36,
                            )
                          : _label(
                              '64 − ${card == 0 ? 22 : 28} = ?',
                              size: 19,
                              color: _blue,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _equation(int bottom, {int? answer}) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text.rich(
      TextSpan(
        style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
        children: [
          const TextSpan(
            text: '64',
            style: TextStyle(color: _blue),
          ),
          const TextSpan(
            text: ' − ',
            style: TextStyle(color: _ink),
          ),
          TextSpan(
            text: '$bottom',
            style: const TextStyle(color: Color(0xffdf1527)),
          ),
          if (answer != null)
            TextSpan(
              text: ' = $answer',
              style: const TextStyle(color: Color(0xff00802e)),
            ),
        ],
      ),
    ),
  );

  Widget _choice(int card, bool regroup) {
    final selected = methods[card] == regroup;
    return SizedBox(
      height: 48,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: ElevatedButton(
          key: ValueKey('method-$card-$regroup'),
          onPressed: methods.containsKey(card)
              ? null
              : () => onChoose(card, regroup),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            minimumSize: const Size(0, 42),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            backgroundColor: const Color(0xff88acc2),
            foregroundColor: Colors.white,
            disabledBackgroundColor: selected
                ? const Color(0xff08a32c)
                : const Color(0xff88acc2),
            disabledForegroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(7),
              side: BorderSide(
                color: selected
                    ? const Color(0xff006b1d)
                    : const Color(0xff4c7991),
                width: 1.5,
              ),
            ),
          ),
          child: FittedBox(
            child: Row(
              children: [
                if (selected) ...[
                  const Icon(Icons.check_circle, size: 17),
                  const SizedBox(width: 2),
                ],
                Text(
                  regroup ? 'REGROUP' : 'NO\nREGROUPING',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _blocks(int tens, int ones, {required double height}) => SizedBox(
    height: height,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _column(
            'TENS',
            '$tens tens = ${tens * 10}',
            const Color(0xff0aa933),
            const Color(0xffe7ffe0),
            _rods(tens),
          ),
        ),
        const SizedBox(width: 2),
        Expanded(
          child: _column(
            'ONES',
            '$ones ones = $ones',
            const Color(0xff009bff),
            const Color(0xffdef6ff),
            _cubes(ones),
          ),
        ),
      ],
    ),
  );
  Widget _column(
    String heading,
    String caption,
    Color color,
    Color background,
    Widget model,
  ) => DecoratedBox(
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: color.withValues(alpha: .25)),
    ),
    child: Column(
      children: [
        Container(
          height: 20,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(5),
          ),
          child: _label(heading, size: 14, color: Colors.white),
        ),
        Expanded(
          child: Padding(padding: const EdgeInsets.all(3), child: model),
        ),
        SizedBox(
          height: 20,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: _label(
              caption,
              size: 14,
              color: heading == 'TENS' ? const Color(0xff00742c) : _blue,
            ),
          ),
        ),
      ],
    ),
  );
  Widget _rods(int count) => FittedBox(
    fit: BoxFit.contain,
    child: Row(
      children: [
        for (var i = 0; i < count; i++)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2),
            child: SizedBox(width: 12, height: 75, child: BaseTenRod()),
          ),
      ],
    ),
  );
  Widget _cubes(int count) {
    final columns = (count / 2).ceil();
    return FittedBox(
      fit: BoxFit.contain,
      child: Column(
        children: [
          for (var row = 0; row < 2; row++)
            Row(
              children: [
                for (var column = 0; column < columns; column++)
                  if (row * columns + column < count)
                    const Padding(
                      padding: EdgeInsets.all(2),
                      child: SizedBox(
                        width: 17,
                        height: 19,
                        child: BaseTenCube(color: Color(0xff009cff)),
                      ),
                    ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _exchange() => Column(
    children: [
      Expanded(
        child: Row(
          children: [
            const SizedBox(width: 12, height: 58, child: BaseTenRod()),
            const Icon(
              Icons.arrow_forward_rounded,
              color: Colors.amber,
              size: 32,
            ),
            Expanded(child: _cubes(10)),
          ],
        ),
      ),
      SizedBox(
        height: 21,
        child: _label('Exchange 1 ten for 10 ones.', size: 13),
      ),
    ],
  );
}
