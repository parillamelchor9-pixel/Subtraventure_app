import 'package:flutter/material.dart';

import '../regrouping/regrouping_widgets.dart';

/// Optional hands-on working space. Only the answer choices award stars.
class BuildRegroupIIPlayBlocks extends StatefulWidget {
  const BuildRegroupIIPlayBlocks({
    super.key,
    required this.start,
    required this.takeAway,
    this.enabled = true,
  });
  final int start, takeAway;
  final bool enabled;
  @override
  State<BuildRegroupIIPlayBlocks> createState() =>
      _BuildRegroupIIPlayBlocksState();
}

class _BuildRegroupIIPlayBlocksState extends State<BuildRegroupIIPlayBlocks> {
  int? exchangedRod;
  final removed = <int>{};
  final removedTens = <int>{};
  int get onesToRemove => widget.takeAway % 10;
  int get tensToRemove => widget.takeAway ~/ 10;
  bool get finished =>
      removed.length == onesToRemove && removedTens.length == tensToRemove;
  bool needsExchange = false;
  bool get exchanged => exchangedRod != null;
  int get ones => widget.start % 10 + (exchanged ? 10 : 0);
  String get instruction => finished
      ? 'Count what remains. Choose your answer!'
      : !exchanged
      ? needsExchange
            ? 'Not enough ones yet. Tap a ten!'
            : 'Tap a ten to exchange it for 10 ones.'
      : removed.length < onesToRemove
      ? 'Tap $onesToRemove ones: ${removed.length} / $onesToRemove removed'
      : 'Tap $tensToRemove tens: ${removedTens.length} / $tensToRemove removed';

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('play-block-workspace'),
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: const Color(0xfff4fff1),
      border: Border.all(color: const Color(0xff70c864), width: 2),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      children: [
        SizedBox(
          height: 30,
          child: Row(
            children: [
              Icon(
                finished ? Icons.check_circle : Icons.touch_app,
                size: 23,
                color: const Color(0xff128632),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: SceneText(
                  instruction,
                  size: 19,
                  singleLine: true,
                  color: const Color(0xff145b26),
                ),
              ),
              IconButton(
                key: const ValueKey('play-reset-blocks'),
                tooltip: 'Reset practice blocks',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 30,
                  height: 30,
                ),
                onPressed: !widget.enabled
                    ? null
                    : () => setState(() {
                        exchangedRod = null;
                        removed.clear();
                        removedTens.clear();
                        needsExchange = false;
                      }),
                icon: const Icon(Icons.restart_alt, size: 23),
              ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: _tray(
                  'TENS',
                  const Color(0xfffff0b7),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < widget.start ~/ 10; i++)
                        AnimatedSize(
                          duration: const Duration(milliseconds: 260),
                          child: exchangedRod == i || removedTens.contains(i)
                              ? const SizedBox.shrink()
                              : Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  child: Semantics(
                                    label: exchanged
                                        ? 'Take away tens rod ${i + 1}'
                                        : 'Exchange tens rod ${i + 1}',
                                    button: true,
                                    child: InkWell(
                                      key: ValueKey('play-ten-$i'),
                                      borderRadius: BorderRadius.circular(5),
                                      onTap:
                                          !widget.enabled ||
                                              exchanged &&
                                                  (removed.length <
                                                          onesToRemove ||
                                                      removedTens.length >=
                                                          tensToRemove)
                                          ? null
                                          : () => setState(() {
                                              if (exchanged) {
                                                removedTens.add(i);
                                              } else {
                                                exchangedRod = i;
                                              }
                                              needsExchange = false;
                                            }),
                                      child: SizedBox(
                                        width: 16,
                                        height: 64,
                                        child: RegroupingBlock(
                                          ten: true,
                                          glow: !exchanged && i == 0,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 25,
                  color: Color(0xfff09a00),
                ),
              ),
              Expanded(
                child: _tray(
                  'ONES',
                  const Color(0xffdef5ff),
                  Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 4,
                      runSpacing: 5,
                      children: [
                        for (var i = 0; i < ones; i++)
                          Semantics(
                            label: removed.contains(i)
                                ? 'Removed cube'
                                : 'Take away one cube ${i + 1}',
                            button: !removed.contains(i),
                            child: InkWell(
                              key: ValueKey('play-one-$i'),
                              borderRadius: BorderRadius.circular(5),
                              onTap:
                                  !widget.enabled ||
                                      removed.contains(i) ||
                                      removed.length >= onesToRemove
                                  ? null
                                  : () => setState(() {
                                      if (!exchanged) {
                                        needsExchange = true;
                                        return;
                                      }
                                      removed.add(i);
                                    }),
                              child: SizedBox(
                                width: 20,
                                height: 22,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    AnimatedOpacity(
                                      opacity: removed.contains(i) ? .18 : 1,
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      child: const RegroupingBlock(ten: false),
                                    ),
                                    if (removed.contains(i))
                                      const Icon(
                                        Icons.close_rounded,
                                        size: 21,
                                        color: Color(0xffd54437),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _tray(String title, Color color, Widget blocks) => Container(
    padding: const EdgeInsets.fromLTRB(4, 3, 4, 5),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: Color(0xff07519b),
          ),
        ),
        const SizedBox(height: 3),
        Expanded(child: blocks),
      ],
    ),
  );
}
