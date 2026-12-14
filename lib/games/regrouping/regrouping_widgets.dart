import '../shared/session_layout.dart';

import 'package:flutter/material.dart';

import '../shared/narration_controller.dart';

const regroupingAssets = 'assets/images/regrouping/';
const regroupingButtons = '${regroupingAssets}generate_button&icons/';
const regroupingInk = Color(0xff542100);
const regroupingBlue = Color(0xff002eae);

Widget scenePosition(double x, double y, double w, double h, Widget child) =>
    Positioned(left: x, top: y, width: w, height: h, child: child);

class SceneText extends StatelessWidget {
  const SceneText(
    this.text, {
    super.key,
    this.size = 25,
    this.color = regroupingInk,
    this.align = TextAlign.center,
    this.singleLine = false,
  });
  final String text;
  final double size;
  final Color color;
  final TextAlign align;
  final bool singleLine;
  @override
  Widget build(BuildContext context) => singleLine
      ? FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            style: TextStyle(
              fontSize: size,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        )
      : LayoutBuilder(
          builder: (context, constraints) => FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: constraints.maxWidth,
              child: Text(
                text,
                textAlign: align,
                style: TextStyle(
                  fontSize: size,
                  fontWeight: FontWeight.w900,
                  color: color,
                  height: 1.2,
                ),
              ),
            ),
          ),
        );
}

class SceneButton extends StatelessWidget {
  const SceneButton({
    super.key,
    required this.label,
    required this.asset,
    required this.onPressed,
    this.useAssetArtwork = false,
  });
  final String label, asset;
  final bool useAssetArtwork;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
        child: ColorFiltered(
          colorFilter: onPressed == null
              ? const ColorFilter.matrix([
                  0.21,
                  0.72,
                  0.07,
                  0,
                  0,
                  0.21,
                  0.72,
                  0.07,
                  0,
                  0,
                  0.21,
                  0.72,
                  0.07,
                  0,
                  0,
                  0,
                  0,
                  0,
                  1,
                  0,
                ])
              : const ColorFilter.mode(Colors.transparent, BlendMode.srcOver),
          child: useAssetArtwork
              ? Image.asset(
                  asset,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                )
              : SessionActionArtwork(label: label, fallbackAsset: asset),
        ),
      ),
    ),
  );
}

class RegroupingTeacher extends StatefulWidget {
  const RegroupingTeacher({
    super.key,
    required this.narration,
    this.assetRoot = regroupingAssets,
  });
  final NarrationController narration;
  final String assetRoot;
  @override
  State<RegroupingTeacher> createState() => _RegroupingTeacherState();
}

class _RegroupingTeacherState extends State<RegroupingTeacher>
    with SingleTickerProviderStateMixin {
  static const frames = [
    '01_closed_mouth',
    '02_small_open_mouth',
    '03_wide_open_mouth',
    '02_small_open_mouth',
    '04_smile_talk_mouth',
  ];
  late final AnimationController mouth = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  @override
  void initState() {
    super.initState();
    widget.narration.addListener(sync);
    sync();
  }

  void sync() {
    if (widget.narration.speaking) {
      if (!mouth.isAnimating) mouth.repeat();
    } else {
      mouth.stop();
      mouth.value = 0;
    }
  }

  @override
  void dispose() {
    widget.narration.removeListener(sync);
    mouth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: mouth,
    builder: (context, child) {
      final index = widget.narration.speaking
          ? (mouth.value * frames.length).floor() % frames.length
          : 0;
      return Image.asset(
        'assets/images/shared/teacher_talking_frames/teacher_talk_${frames[index]}.png',
        gaplessPlayback: true,
        fit: BoxFit.contain,
        alignment: Alignment.topLeft,
        excludeFromSemantics: true,
      );
    },
  );
}

class RegroupingBlock extends StatelessWidget {
  const RegroupingBlock({super.key, required this.ten, this.glow = false});
  final bool ten, glow;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: ten
            ? [const Color(0xffffed48), const Color(0xffffad0a)]
            : [const Color(0xff1edaff), const Color(0xff0065ef)],
      ),
      borderRadius: BorderRadius.circular(4),
      border: Border.all(
        color: ten ? const Color(0xffa85500) : const Color(0xff003da1),
        width: 2,
      ),
      boxShadow: [
        BoxShadow(
          color: glow ? const Color(0xffffe000) : const Color(0x33000000),
          blurRadius: glow ? 18 : 3,
          spreadRadius: glow ? 5 : 0,
          offset: const Offset(1, 2),
        ),
      ],
    ),
    child: ten
        ? Column(
            children: List.generate(
              10,
              (index) => Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    border: index == 9
                        ? null
                        : const Border(
                            bottom: BorderSide(color: Color(0xffc57b00)),
                          ),
                  ),
                ),
              ),
            ),
          )
        : null,
  );
}

class BlockDiagram extends StatelessWidget {
  const BlockDiagram({
    super.key,
    required this.tens,
    required this.ones,
    required this.label,
  });
  final int tens, ones;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xffeefbea),
      border: Border.all(color: const Color(0xffa4e7ad), width: 2),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      children: [
        Expanded(
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: 220,
              height: 104,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  for (var i = 0; i < tens; i++) ...[
                    const SizedBox(width: 4),
                    const SizedBox(
                      width: 17,
                      height: 92,
                      child: RegroupingBlock(ten: true),
                    ),
                  ],
                  const SizedBox(width: 8),
                  Expanded(
                    child: Wrap(
                      spacing: 3,
                      runSpacing: 5,
                      children: List.generate(
                        ones,
                        (index) => const SizedBox(
                          width: 17,
                          height: 17,
                          child: RegroupingBlock(ten: false),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(
          height: 28,
          child: SceneText(
            label,
            size: 25,
            color: regroupingBlue,
            singleLine: true,
          ),
        ),
      ],
    ),
  );
}
