import '../shared/session_layout.dart';

import 'package:flutter/material.dart';

import '../regrouping/regrouping_widgets.dart';
import '../shared/fullscreen_session.dart';
import '../shared/narration_controller.dart';
import 'session4_content.dart';

const session4Ink = Color(0xff542100);
const session4Blue = Color(0xff034fa6);
const session4Yellow = Color(0xffffc72d);

class Session4Scaffold extends StatelessWidget {
  const Session4Scaffold({
    super.key,
    required this.header,
    required this.tabs,
    required this.body,
    required this.footer,
  });
  final Widget header, tabs, body, footer;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: FullscreenSession(
      background:
          'assets/images/build&regroup/background_for_build&regroup.png',
      child: SafeArea(
        child: SessionPageLayout(
          header: header,
          tabs: tabs,
          body: body,
          footer: footer,
        ),
      ),
    ),
  );
}

class Session4Header extends StatelessWidget {
  const Session4Header({super.key, required this.score, required this.onBack});
  final int score;
  final VoidCallback onBack;
  @override
  Widget build(BuildContext context) => SessionHeader(
    fitScore: true,
    onBack: onBack,
    score: score,
    logoAsset: '${session4Elements}subtraventure_header.png',
    scoreAsset: '${session4Elements}score_star.png',
    backAsset: '${session4Elements}back_button.png',
    logoKey: const ValueKey('build-regroup-ii-header'),
    scoreKey: const ValueKey('build-regroup-ii-score'),
    badgeKey: const ValueKey('build-regroup-ii-score-badge'),
  );
}

class Session4StageTabs extends StatelessWidget {
  const Session4StageTabs({
    super.key,
    required this.stage,
    required this.unlocked,
    required this.onSelect,
  });
  final BuildRegroupStage stage;
  final bool Function(BuildRegroupStage) unlocked;
  final void Function(BuildRegroupStage) onSelect;
  @override
  Widget build(BuildContext context) => SessionStageTabs(
    selected: stage.index,
    keyPrefix: 'build-regroup-ii-stage-',
    isUnlocked: (i) => unlocked(BuildRegroupStage.values[i]),
    onSelect: (i) => onSelect(BuildRegroupStage.values[i]),
  );
}

class AnimatedTeacher extends StatelessWidget {
  const AnimatedTeacher({super.key, required this.narration});
  final NarrationController narration;
  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1103 / 1426,
    child: RegroupingTeacher(
      key: const ValueKey('build-regroup-ii-teacher'),
      narration: narration,
      assetRoot: session4Assets,
    ),
  );
}

class TeacherSpeechBubble extends StatelessWidget {
  const TeacherSpeechBubble({super.key, required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('build-regroup-ii-instruction'),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xf5ffffff),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white, width: 2),
    ),
    child: Text(
      text,
      key: const ValueKey('build-regroup-ii-instruction-text'),
      style: const TextStyle(
        fontSize: 18,
        height: 1.25,
        fontWeight: FontWeight.w700,
        color: session4Ink,
      ),
    ),
  );
}

/// Keeps the complete board visible inside its original artwork.
class Session4Panel extends StatelessWidget {
  const Session4Panel({
    super.key,
    required this.stage,
    required this.title,
    required this.child,
    this.pinned,
  });
  final BuildRegroupStage stage;
  final String title;
  final Widget child;
  final Widget? pinned;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final filename = stage == BuildRegroupStage.complete
          ? 'play'
          : stage.name;
      final ratio = stage == BuildRegroupStage.simulate ? 400 / 399 : 423 / 425;
      return AspectRatio(
        aspectRatio: ratio,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                '${session4Assets}panel_for_$filename.png',
                key: const ValueKey('build-regroup-ii-board'),
                fit: BoxFit.contain,
              ),
            ),
            Positioned(
              left: width * .30,
              top: width * .018,
              width: width * .40,
              height: width * .074,
              child: SceneText(title, size: 19, singleLine: true),
            ),
            Positioned(
              left: width * .08,
              right: width * .08,
              top: width * .13,
              bottom: width * .07,
              child: FittedBox(
                key: ValueKey('session4-panel-${stage.name}'),
                fit: BoxFit.contain,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width:
                      stage == BuildRegroupStage.learn ||
                          stage == BuildRegroupStage.explore
                      ? 600
                      : width * .84,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (pinned != null) ...[
                        pinned!,
                        const SizedBox(height: 8),
                      ],
                      child,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class BaseTenRod extends StatelessWidget {
  const BaseTenRod({super.key, this.color = session4Yellow});
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 14,
    height: 80,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(
        color: color == session4Blue ? Colors.indigo : const Color(0xffb67600),
        width: 1.5,
      ),
      borderRadius: BorderRadius.circular(3),
    ),
    child: Column(
      children: [
        for (var i = 0; i < 10; i++)
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                border: i == 9
                    ? null
                    : Border(
                        bottom: BorderSide(
                          color: Colors.black.withValues(alpha: .25),
                        ),
                      ),
              ),
            ),
          ),
      ],
    ),
  );
}

class BaseTenCube extends StatelessWidget {
  const BaseTenCube({super.key, this.color = session4Yellow});
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: Colors.black38, width: 1.5),
      borderRadius: BorderRadius.circular(4),
    ),
  );
}

class BaseTenModel extends StatelessWidget {
  const BaseTenModel({
    super.key,
    required this.tens,
    required this.ones,
    this.color = session4Yellow,
    this.caption,
    this.captionSize = 15,
  });
  final int tens, ones;
  final Color color;
  final String? caption;
  final double captionSize;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$tens tens and $ones ones',
    image: true,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 90,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 150,
              height: 90,
              child: Row(
                children: [
                  for (var i = 0; i < tens; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 3),
                      child: SizedBox(
                        width: 9,
                        height: 80,
                        child: BaseTenRod(color: color),
                      ),
                    ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Wrap(
                      spacing: 3,
                      runSpacing: 3,
                      children: [
                        for (var i = 0; i < ones; i++)
                          SizedBox(
                            width: 10,
                            height: 10,
                            child: BaseTenCube(color: color),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (caption != null)
          Text(
            caption!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: captionSize,
              color: session4Ink,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    ),
  );
}

class VerticalSubtractionEquation extends StatelessWidget {
  const VerticalSubtractionEquation({
    super.key,
    required this.top,
    required this.bottom,
    this.answer,
  });
  final int top, bottom;
  final int? answer;
  Widget _numberRow(int number, String sign) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: 24,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(sign, textAlign: TextAlign.center),
        ),
      ),
      SizedBox(
        width: 28,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('${number ~/ 10}', textAlign: TextAlign.center),
        ),
      ),
      SizedBox(
        width: 28,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('${number % 10}', textAlign: TextAlign.center),
        ),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$top minus $bottom, aligned by place value',
    child: DefaultTextStyle(
      style: const TextStyle(
        fontSize: 23,
        fontWeight: FontWeight.w900,
        color: session4Blue,
        fontFamily: 'monospace',
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _numberRow(top, ''),
          _numberRow(bottom, '−'),
          Container(width: 80, height: 2, color: session4Blue),
          if (answer != null) _numberRow(answer!, ''),
        ],
      ),
    ),
  );
}

class ProgressIndicatorBar extends StatelessWidget {
  const ProgressIndicatorBar({
    super.key,
    required this.current,
    required this.solved,
  });
  final int current;
  final bool Function(int) solved;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < 5; i++)
        Expanded(
          child: Semantics(
            label:
                'Question ${i + 1}${solved(i)
                    ? ', completed'
                    : current == i
                    ? ', current'
                    : ''}',
            child: Container(
              key: ValueKey('session4-progress-$i'),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 10,
              decoration: BoxDecoration(
                color: solved(i)
                    ? const Color(0xff15ac38)
                    : current == i
                    ? const Color(0xffffc72d)
                    : const Color(0xffdddedf),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
    ],
  );
}

class AnswerChoiceButton extends StatelessWidget {
  const AnswerChoiceButton({
    super.key,
    required this.value,
    required this.selected,
    required this.correct,
    required this.enabled,
    required this.onTap,
  });
  final String value;
  final bool selected, correct, enabled;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    key: ValueKey('answer:$value'),
    onPressed: enabled ? onTap : null,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(48, 56),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      backgroundColor: selected
          ? correct
                ? const Color(0xffc7ffc2)
                : const Color(0xffffdfc4)
          : const Color(0xffe0f4ff),
      disabledBackgroundColor: selected && correct
          ? const Color(0xffc7ffc2)
          : const Color(0xffe0f4ff),
      side: BorderSide(
        color: selected
            ? correct
                  ? Colors.green
                  : Colors.orange
            : const Color(0xff1888cf),
        width: 2,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 23,
              color: session4Blue,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        if (selected && correct)
          const Icon(Icons.check_circle, color: Colors.green),
      ],
    ),
  );
}

class FeedbackPanel extends StatelessWidget {
  const FeedbackPanel({super.key, required this.text, this.correct = false});
  final String text;
  final bool correct;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      key: const ValueKey('answer-feedback'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: correct ? const Color(0xffe2ffdb) : const Color(0xffffefd4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 18,
          height: 1.25,
          color: correct ? const Color(0xff086a24) : session4Ink,
        ),
      ),
    ),
  );
}

class Session4CompletionDialog extends StatelessWidget {
  const Session4CompletionDialog({
    super.key,
    required this.stars,
    required this.correct,
    required this.attempts,
    required this.onReplay,
    required this.onMap,
    this.onContinue,
  });
  final int stars, correct, attempts;
  final VoidCallback onReplay, onMap;
  final VoidCallback? onContinue;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Text(
        'Great Job!',
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w900,
          color: Color(0xff0b812f),
        ),
      ),
      const Text(
        'Build & Regroup II Complete',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w800,
          color: session4Ink,
        ),
      ),
      const Icon(Icons.stars_rounded, size: 64, color: Color(0xffffbd00)),
      Text(
        '$stars / 30 stars\nCorrect answers: $correct / 10\nTotal attempts: $attempts',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 20, color: session4Blue, height: 1.4),
      ),
      const SizedBox(height: 12),
      for (final entry in [
        ('Replay Session', onReplay),
        ('Return to Map', onMap),
        if (onContinue != null) ('Continue to Next Session', onContinue!),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: entry.$2,
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(entry.$1),
            ),
          ),
        ),
    ],
  );
}
