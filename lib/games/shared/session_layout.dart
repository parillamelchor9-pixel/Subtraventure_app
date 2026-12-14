export 'stage_access.dart';

import 'package:flutter/material.dart';

/// Navigation coordinates and typography come from the Place Value session.
const sessionCanvas = Size(941, 1672);
const sessionButtonAssets = 'assets/images/place_value/buttons/';

/// Fits the complete activity into its allotted space without scrolling.
/// Width stays fixed while measuring, so wrapped text and board columns keep
/// their layout before the whole activity is scaled to the available height.
class SessionFit extends StatelessWidget {
  const SessionFit({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.alignment = Alignment.topCenter,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final AlignmentGeometry alignment;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.contain,
        alignment: alignment,
        child: SizedBox(
          width: box.maxWidth,
          child: Padding(padding: padding, child: child),
        ),
      ),
    ),
  );
}

/// Matches the teacher, bubble and board areas of the Place Value reference.
/// The activity can fit its board without reducing the teacher or navigation.
class SessionActivity extends StatelessWidget {
  const SessionActivity({
    super.key,
    required this.teacher,
    required this.message,
    required this.board,
    this.bubbleKey,
    this.bubbleTextKey,
  });
  final Widget teacher, board;
  final String message;
  final Key? bubbleKey;
  final Key? bubbleTextKey;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final unit = box.maxWidth / 941;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: -15 * unit,
            width: 365 * unit,
            height: 470 * unit,
            child: teacher,
          ),
          Positioned(
            left: 265 * unit,
            top: 0,
            width: 620 * unit,
            height: 275 * unit,
            child: SessionSpeechBubble(
              key: bubbleKey,
              textKey: bubbleTextKey,
              message: message,
            ),
          ),
          Positioned(
            left: 25 * unit,
            top: 285 * unit,
            width: 891 * unit,
            height: 900 * unit,
            child: SessionFit(
              key: const ValueKey('session-activity-board'),
              child: board,
            ),
          ),
        ],
      );
    },
  );
}

/// Reuses an existing activity's coordinates inside the shared board area.
class SessionLegacyBoard extends StatelessWidget {
  const SessionLegacyBoard({
    super.key,
    required this.bounds,
    required this.children,
  });
  final Rect bounds;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: bounds.width / bounds.height,
    child: FittedBox(
      fit: BoxFit.fill,
      child: SizedBox(
        width: bounds.width,
        height: bounds.height,
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: 634,
            maxWidth: 634,
            minHeight: 1130,
            maxHeight: 1130,
            child: Transform.translate(
              offset: Offset(-bounds.left, -bounds.top),
              child: SizedBox(
                width: 634,
                height: 1130,
                child: Stack(children: children),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A high-contrast teacher bubble with a tail pointing toward the portrait.
class TeacherSpeechSurface extends StatelessWidget {
  const TeacherSpeechSurface({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final unit = box.maxWidth / 620;
      return CustomPaint(
        painter: _TeacherBubblePainter(unit),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            34 * unit,
            20 * unit,
            30 * unit,
            20 * unit,
          ),
          child: child,
        ),
      );
    },
  );
}

class _TeacherBubblePainter extends CustomPainter {
  const _TeacherBubblePainter(this.unit);
  final double unit;
  @override
  void paint(Canvas canvas, Size size) {
    final body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(34 * unit)),
      );
    final tail = Path()
      ..moveTo(2 * unit, size.height * .55)
      ..quadraticBezierTo(
        -14 * unit,
        size.height * .69,
        -42 * unit,
        size.height * .77,
      )
      ..quadraticBezierTo(
        -11 * unit,
        size.height * .79,
        2 * unit,
        size.height * .75,
      )
      ..close();
    final shape = Path.combine(PathOperation.union, body, tail);
    canvas.drawShadow(shape, const Color(0x4532779b), 5 * unit, true);
    canvas.drawPath(
      shape,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xffeffbff)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      shape,
      Paint()
        ..color = const Color(0xffc3e8ef)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * unit,
    );
  }

  @override
  bool shouldRepaint(_TeacherBubblePainter oldDelegate) =>
      oldDelegate.unit != unit;
}

class SessionSpeechBubble extends StatelessWidget {
  const SessionSpeechBubble({super.key, required this.message, this.textKey});
  final String message;
  final Key? textKey;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final unit = box.maxWidth / 620;
      return TeacherSpeechSurface(
        child: Center(
          child: SessionFit(
            alignment: Alignment.center,
            child: Text(
              message,
              key: textKey,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 36 * unit,
                height: 1.24,
                fontWeight: FontWeight.w600,
                color: const Color(0xff442713),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Keeps text and controls inside the wooden frame's header and leaf borders.
class SessionPanel extends StatelessWidget {
  const SessionPanel({
    super.key,
    required this.asset,
    required this.title,
    required this.child,
  });
  final String asset, title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: Image.asset(
          asset,
          key: const ValueKey('lesson-panel-artwork'),
          fit: BoxFit.fill,
          centerSlice: const Rect.fromLTRB(75, 80, 345, 365),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(34, 62, 34, 50),
        child: Container(
          key: const ValueKey('lesson-panel-content'),
          child: child,
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        top: 8,
        height: 28,
        child: FractionallySizedBox(
          widthFactor: .50,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title,
              key: const ValueKey('lesson-panel-title'),
              style: const TextStyle(
                fontSize: 21,
                color: Color(0xff542100),
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class SessionHeader extends StatelessWidget {
  const SessionHeader({
    super.key,
    required this.onBack,
    required this.score,
    required this.logoAsset,
    required this.scoreAsset,
    required this.backAsset,
    this.logoKey,
    this.scoreKey,
    this.badgeKey,
    this.fitScore = false,
  });
  final VoidCallback onBack;
  final int score;
  final String logoAsset, scoreAsset, backAsset;
  final Key? logoKey, scoreKey, badgeKey;
  final bool fitScore;
  Widget _scoreLabel() => Text(
    '$score',
    key: scoreKey,
    style: const TextStyle(
      fontSize: 40,
      color: Color(0xff542100),
      fontWeight: FontWeight.w900,
    ),
  );
  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.fill,
    child: SizedBox(
      width: 941,
      height: 178,
      child: Stack(
        children: [
          Positioned(
            left: 25,
            top: 35,
            width: 120,
            height: 120,
            child: Tooltip(
              message: 'Back to map',
              child: Semantics(
                button: true,
                label: 'Back to map',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onBack,
                  child: Image.asset(backAsset, fit: BoxFit.contain),
                ),
              ),
            ),
          ),
          Positioned(
            left: 170,
            top: 8,
            width: 600,
            height: 170,
            child: Image.asset(logoAsset, key: logoKey, fit: BoxFit.contain),
          ),
          Positioned(
            left: 780,
            top: 65,
            width: 140,
            height: 90,
            child: Image.asset(scoreAsset, key: badgeKey, fit: BoxFit.contain),
          ),
          Positioned(
            left: 842,
            top: 80,
            width: 65,
            height: 60,
            child: Center(
              key: const ValueKey('session-score-area'),
              child: fitScore
                  ? FittedBox(fit: BoxFit.scaleDown, child: _scoreLabel())
                  : _scoreLabel(),
            ),
          ),
        ],
      ),
    ),
  );
}

class SessionStageButton extends StatelessWidget {
  const SessionStageButton({
    super.key,
    required this.index,
    required this.selected,
    required this.onPressed,
  });
  final int index;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.fill,
    child: SizedBox(
      width: 220,
      height: 75,
      child: Tooltip(
        message: const ['learn', 'explore', 'simulate', 'play'][index],
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: selected
                ? const Color(0xff169a4a)
                : const Color(0xfffffbee),
            foregroundColor: selected ? Colors.white : const Color(0xff542100),
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    const [
                      Icons.menu_book_rounded,
                      Icons.explore_rounded,
                      Icons.settings_rounded,
                      Icons.sports_esports_rounded,
                    ][index],
                    size: 30,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    const ['LEARN', 'EXPLORE', 'SIMULATE', 'PLAY'][index],
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class SessionStageTabs extends StatelessWidget {
  const SessionStageTabs({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.keyPrefix,
    this.enabled = true,
    this.isUnlocked,
  });
  final bool Function(int)? isUnlocked;
  final int selected;
  final ValueChanged<int> onSelect;
  final String keyPrefix;
  final bool enabled;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final unit = box.maxWidth / 941;
      return SizedBox(
        height: 75 * unit,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (var i = 0; i < 4; i++)
              Positioned(
                left: (25 + i * 235) * unit,
                top: 0,
                width: 220 * unit,
                height: 75 * unit,
                child: SessionStageButton(
                  key: ValueKey('$keyPrefix$i'),
                  index: i,
                  selected: selected == i,
                  onPressed: enabled && (isUnlocked?.call(i) ?? true)
                      ? () => onSelect(i)
                      : null,
                ),
              ),
          ],
        ),
      );
    },
  );
}

/// Bottom actions always occupy the same three slots, even when labels change.
class SessionFooter extends StatelessWidget {
  const SessionFooter({
    super.key,
    required this.left,
    required this.middle,
    required this.right,
    this.secondary,
  });
  final Widget left, middle, right;
  final Widget? secondary;
  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 941 / 197,
    child: FittedBox(
      fit: BoxFit.fill,
      child: SizedBox(
        width: 941,
        height: 197,
        child: Stack(
          children: [
            Positioned(left: 25, top: 0, width: 285, height: 105, child: left),
            Positioned(
              left: 325,
              top: 0,
              width: 285,
              height: 105,
              child: middle,
            ),
            Positioned(
              left: 625,
              top: 0,
              width: 285,
              height: 105,
              child: right,
            ),
            if (secondary != null)
              Positioned(
                left: 25,
                top: 115,
                width: 885,
                height: 54,
                child: secondary!,
              ),
          ],
        ),
      ),
    ),
  );
}

class SessionActionArtwork extends StatelessWidget {
  const SessionActionArtwork({
    super.key,
    required this.label,
    required this.fallbackAsset,
  });
  final String label, fallbackAsset;
  static const labels = [
    'Hint',
    'Replay',
    'Next',
    'Previous',
    'Check',
    'Reset',
    'Clear',
    'Back',
    'Back to cards',
  ];
  @override
  Widget build(BuildContext context) {
    if (!labels.contains(label)) {
      return Image.asset(fallbackAsset, fit: BoxFit.contain);
    }
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 285,
        height: 105,
        child: ['Hint', 'Replay', 'Next'].contains(label)
            ? Image.asset(
                '$sessionButtonAssets${label.toLowerCase()}_button.png',
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              )
            : Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xff70ed37),
                      Color(0xff0baa24),
                      Color(0xff007918),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xfffffbee), width: 4),
                  boxShadow: const [
                    BoxShadow(color: Color(0x66372100), offset: Offset(0, 5)),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Lessons share a fixed activity area inside Session 1's frame.
class SessionPageLayout extends StatelessWidget {
  const SessionPageLayout({
    super.key,
    required this.header,
    required this.tabs,
    required this.body,
    required this.footer,
  });
  final Widget header, tabs, body, footer;
  static const unit = 390 / 941;
  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: FittedBox(
      fit: BoxFit.contain,
      child: MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(size: const Size(390, 1672 * unit)),
        child: SizedBox(
          width: 390,
          height: 1672 * unit,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 178 * unit,
                child: header,
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 185 * unit,
                height: 75 * unit,
                child: tabs,
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 270 * unit,
                bottom: 217 * unit,
                child: body,
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 1475 * unit,
                height: 197 * unit,
                child: footer,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
