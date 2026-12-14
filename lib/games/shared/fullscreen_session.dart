import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Paint the scene to the display edges; each session protects its controls.
class FullscreenSession extends StatelessWidget {
  const FullscreenSession({
    super.key,
    required this.background,
    required this.child,
    this.tint,
  });
  final String background;
  final Widget child;
  final Color? tint;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image.asset(background, fit: BoxFit.cover, excludeFromSemantics: true),
      if (tint != null) ColoredBox(color: tint!),
      child,
    ],
  );
}

double sessionContentWidth(BuildContext context) =>
    MediaQuery.sizeOf(context).width <= 600 ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS
    ? double.infinity
    : 480;
