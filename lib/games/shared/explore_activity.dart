import 'package:flutter/material.dart';

import 'base_ten_blocks.dart';
import 'lesson_definition.dart';

class ExploreActivity extends StatefulWidget {
  const ExploreActivity({
    super.key,
    required this.lesson,
    required this.onCompleted,
  });
  final LessonDefinition lesson;
  final VoidCallback onCompleted;
  @override
  State<ExploreActivity> createState() => _ExploreActivityState();
}

class _ExploreActivityState extends State<ExploreActivity> {
  int tens = 0, ones = 0, targetIndex = 0, removedOnes = 0, removedTens = 0;
  bool exchanged = false, done = false;
  String feedback = '';
  int? card;
  final completedCards = <int>{};
  late int start = widget.lesson.start;
  late int takeAway = widget.lesson.takeAway;
  static const targets = [63, 25, 81];

  @override
  void initState() {
    super.initState();
    if (widget.lesson.exploration != ExplorationKind.placeValue) _resetBlocks();
  }

  void _resetBlocks() {
    tens = start ~/ 10;
    ones = start % 10;
    exchanged = false;
    removedOnes = 0;
    removedTens = 0;
    feedback = '';
  }

  void _complete(String message) {
    setState(() {
      done = true;
      feedback = message;
    });
    widget.onCompleted();
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.lesson.exploration;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (kind == ExplorationKind.placeValue) ..._building(),
        if (kind == ExplorationKind.subtraction) ..._subtraction(),
        if (kind == ExplorationKind.strategy) ..._strategy(),
        if (kind == ExplorationKind.practice) ..._practice(),
        if (kind == ExplorationKind.errorCheck) ..._errors(),
        if (kind == ExplorationKind.story) ..._story(),
        if (feedback.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              feedback,
              key: const ValueKey('explore-feedback'),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xff365b23),
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _building() => [
    Text(
      'Build ${targets[targetIndex]}',
      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
    ),
    const Text(
      'Drag a block into its column, or tap Add. Tap a block in the chart to remove it.',
    ),
    const SizedBox(height: 14),
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [_supply(true), _supply(false)],
    ),
    const SizedBox(height: 14),
    BaseTenBlocks(
      tens: tens,
      ones: ones,
      onAddTen: () => _add(true),
      onAddOne: () => _add(false),
      onTenTap: () => setState(() {
        if (!done && tens > 0) tens--;
      }),
      onOneTap: () => setState(() {
        if (!done && ones > 0) ones--;
      }),
    ),
    const SizedBox(height: 12),
    Text(
      '$tens tens + $ones ones = ${tens * 10 + ones}',
      textAlign: TextAlign.center,
    ),
    FilledButton(
      onPressed: done
          ? null
          : () {
              final target = targets[targetIndex];
              if (tens != target ~/ 10 || ones != target % 10) {
                setState(
                  () => feedback =
                      'Try again: $target needs ${target ~/ 10} tens and ${target % 10} ones.',
                );
              } else if (targetIndex < targets.length - 1) {
                setState(() {
                  targetIndex++;
                  tens = 0;
                  ones = 0;
                  feedback = 'Great building! Try the next number.';
                });
              } else {
                _complete('You built 63, 25, and 81 correctly!');
              }
            },
      child: const Text('Check my blocks'),
    ),
  ];

  void _add(bool rod) => setState(() {
    if (done) return;
    if (rod && tens < 9) tens++;
    if (!rod && ones < 9) ones++;
  });

  Widget _supply(bool rod) => Column(
    children: [
      Draggable<int>(
        // Test the finger position, independent of where the block was grabbed.
        dragAnchorStrategy: pointerDragAnchorStrategy,
        data: rod ? 10 : 1,
        feedback: Material(
          color: Colors.transparent,
          child: BlockPiece(rod: rod),
        ),
        childWhenDragging: Opacity(opacity: 0.35, child: BlockPiece(rod: rod)),
        child: BlockPiece(rod: rod),
      ),
      TextButton(
        onPressed: done ? null : () => _add(rod),
        child: Text(rod ? 'Add ten' : 'Add one'),
      ),
    ],
  );

  void _ten() {
    if (done) return;
    if (ones < takeAway % 10 &&
        !exchanged &&
        removedOnes == 0 &&
        removedTens == 0) {
      setState(() {
        tens--;
        ones += 10;
        exchanged = true;
        feedback = 'One ten became ten ones. The total is still $start.';
      });
    } else if (removedOnes == takeAway % 10 && removedTens < takeAway ~/ 10) {
      setState(() {
        tens--;
        removedTens++;
        feedback = 'Removed $removedTens of ${takeAway ~/ 10} tens.';
      });
    } else {
      setState(
        () => feedback =
            'Subtract the ones first. Exchange one ten only when needed.',
      );
    }
  }

  void _one() {
    if (done || removedOnes >= takeAway % 10) return;
    if (ones < takeAway % 10 - removedOnes) {
      setState(
        () =>
            feedback = 'Not enough ones. Tap a tens rod to exchange it first.',
      );
      return;
    }
    setState(() {
      ones--;
      removedOnes++;
      feedback = 'Removed $removedOnes of ${takeAway % 10} ones.';
    });
  }

  List<Widget> _subtraction() => [
    Text(
      '$start − $takeAway',
      style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
      textAlign: TextAlign.center,
    ),
    const Text(
      'Tap one tens rod to exchange it if needed. Tap ones cubes to take them away, then tap tens rods to subtract tens.',
    ),
    const SizedBox(height: 12),
    Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.remove_circle_outline, color: Colors.red),
        Expanded(
          child: Text(
            ' Take away ${takeAway ~/ 10} tens and ${takeAway % 10} ones',
            style: const TextStyle(fontSize: 16),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    ),
    const SizedBox(height: 12),
    AnimatedSize(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      child: BaseTenBlocks(
        tens: tens,
        ones: ones,
        onTenTap: _ten,
        onOneTap: _one,
      ),
    ),
    const SizedBox(height: 10),
    Text('$tens tens and $ones ones remain', textAlign: TextAlign.center),
    FilledButton(
      onPressed: done
          ? null
          : () {
              if (removedOnes == takeAway % 10 &&
                  removedTens == takeAway ~/ 10) {
                if (widget.lesson.exploration == ExplorationKind.practice) {
                  completedCards.add(card!);
                  if (completedCards.length == 3) {
                    _complete(
                      'All three cards solved! $start − $takeAway = ${start - takeAway}.',
                    );
                  } else {
                    setState(() {
                      feedback =
                          '$start − $takeAway = ${start - takeAway}. Try another card.';
                      card = null;
                    });
                  }
                } else {
                  _complete(
                    '$start − $takeAway = ${start - takeAway}. ${subtractionExplanation(start, takeAway)}',
                  );
                }
              } else {
                setState(
                  () => feedback =
                      'Keep going: take away ${takeAway % 10} ones and ${takeAway ~/ 10} tens in total.',
                );
              }
            },
      child: const Text('Check what remains'),
    ),
    TextButton(
      onPressed: done ? null : () => setState(_resetBlocks),
      child: const Text('Reset blocks'),
    ),
  ];

  List<Widget> _strategy() => [
    Text(
      'Choose the method: ${targetIndex == 0 ? '64 − 22' : '64 − 28'}',
      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22),
    ),
    BaseTenBlocks(tens: 6, ones: 4),
    const SizedBox(height: 12),
    for (final regroup in [false, true])
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: FilledButton.tonal(
          onPressed: done
              ? null
              : () {
                  if (regroup != (targetIndex == 1)) {
                    setState(
                      () => feedback =
                          'Compare 4 ones with the ones you need to take away.',
                    );
                    return;
                  }
                  if (targetIndex == 0) {
                    setState(() {
                      targetIndex = 1;
                      feedback =
                          'Correct! 4 − 2 is possible without regrouping.';
                    });
                  } else {
                    _complete(subtractionExplanation(64, 28));
                  }
                },
          child: Text(regroup ? 'Regroup' : 'No regrouping'),
        ),
      ),
  ];

  List<Widget> _practice() => [
    if (card == null) ...[
      const Text('Choose a challenge card and solve it with blocks.'),
      for (var i = 0; i < 3; i++)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: FilledButton.tonal(
            onPressed: done
                ? null
                : () => setState(() {
                    card = i;
                    start = [57, 68, 42][i];
                    takeAway = [4, 32, 19][i];
                    _resetBlocks();
                  }),
            child: Text(
              '${['Easy: 57 − 4', 'Medium: 68 − 32', 'Challenge: 42 − 19'][i]}${completedCards.contains(i) ? ' ✓' : ''}',
            ),
          ),
        ),
    ] else
      ..._subtraction(),
  ];

  List<Widget> _errors() => [
    const Text(
      'Which solution contains a mistake?',
      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
    ),
    for (var i = 0; i < 3; i++)
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: FilledButton.tonal(
          onPressed: done
              ? null
              : () {
                  if (i == 0) {
                    _complete(
                      'Correct! 42 − 17 is 25, not 35. ${subtractionExplanation(42, 17)} Check: 25 + 17 = 42.',
                    );
                  } else {
                    setState(
                      () => feedback = 'That solution is correct. Check each answer by adding the difference and the number subtracted.',
                    );
                  }
                },
          child: Text(['42 − 17 = 35', '64 − 28 = 36', '75 − 23 = 52'][i]),
        ),
      ),
  ];

  List<Widget> _story() => [
    const Text(
      'There are 45 pencils. Pupils use 12. How many remain?',
      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
    ),
    const SizedBox(height: 12),
    Wrap(
      spacing: 4,
      runSpacing: 4,
      children: List.generate(
        45,
        (i) => Icon(
          Icons.edit,
          size: 22,
          color: card != null && i < 12
              ? Colors.grey.shade300
              : const Color(0xffe69c00),
        ),
      ),
    ),
    const SizedBox(height: 12),
    if (card == null) ...[
      const Text('The number decreases. Choose the operation.'),
      FilledButton.tonal(
        onPressed: () => setState(
          () => feedback = 'Some pencils are used, so the number becomes smaller. Choose subtraction.',
        ),
        child: const Text('Addition'),
      ),
      FilledButton(
        onPressed: () => setState(() {
          card = 1;
          feedback = 'Subtract 12 from 45.';
        }),
        child: const Text('Subtraction'),
      ),
    ] else ...[
      for (final answer in [33, 57, 37])
        FilledButton.tonal(
          onPressed: done
              ? null
              : () {
                  if (answer == 33) {
                    _complete(
                      '45 − 12 = 33 pencils. There are 33 pencils remaining.',
                    );
                  } else {
                    setState(
                      () => feedback = 'Take away 2 ones and 1 ten from 45, then count what remains.',
                    );
                  }
                },
          child: Text('$answer pencils'),
        ),
    ],
  ];
}
