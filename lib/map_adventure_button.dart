import 'dart:math' as math;

import 'package:flutter/material.dart';

double mapAdventureButtonWidth(Size viewport) => math.min(
  viewport.height < 500 ? 208.0 : 300.0,
  math.max(176, viewport.width * .72),
);

int mapAdventureImageCacheWidth(Size viewport, double pixelRatio) =>
    (mapAdventureButtonWidth(viewport) * 2172 / 2108 * pixelRatio).ceil();

/// The supplied artwork, with its transparent outer margins kept out of layout.
class MapAdventureButton extends StatefulWidget {
  const MapAdventureButton({
    super.key,
    required this.continueAdventure,
    required this.sessionNumber,
    required this.sessionTitle,
    required this.onPressed,
    this.complete = false,
    this.enabled = true,
  });

  final bool continueAdventure, complete, enabled;
  final int sessionNumber;
  final String sessionTitle;
  final VoidCallback onPressed;

  @override
  State<MapAdventureButton> createState() => _MapAdventureButtonState();
}

class _MapAdventureButtonState extends State<MapAdventureButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final action = widget.continueAdventure
        ? 'Continue Adventure'
        : 'Start Adventure';
    final asset =
        'assets/images/map_screen/'
        '${widget.continueAdventure ? 'continue_button.png' : 'start_adventure.png'}';
    final subtitle = widget.complete
        ? 'Adventure complete · Review ${widget.sessionTitle}'
        : 'Session ${widget.sessionNumber} of 8 · ${widget.sessionTitle}';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          container: true,
          button: true,
          enabled: widget.enabled,
          label: '$action. $subtitle',
          onTap: widget.enabled ? widget.onPressed : null,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: const ValueKey('map-adventure-button'),
              customBorder: const StadiumBorder(),
              excludeFromSemantics: true,
              onTap: widget.enabled ? widget.onPressed : null,
              onHighlightChanged: (pressed) =>
                  setState(() => _pressed = pressed),
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              child: AnimatedScale(
                scale: _pressed ? .965 : 1,
                duration: const Duration(milliseconds: 100),
                curve: Curves.easeOut,
                child: AnimatedOpacity(
                  opacity: widget.enabled ? 1 : .7,
                  duration: const Duration(milliseconds: 100),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(100)),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x26003522),
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: AspectRatio(
                      aspectRatio: 2108 / 600,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final cacheWidth =
                              (constraints.maxWidth *
                                      2172 /
                                      2108 *
                                      MediaQuery.devicePixelRatioOf(context))
                                  .ceil();
                          return FittedBox(
                            fit: BoxFit.fill,
                            child: SizedBox(
                              width: 2108,
                              height: 600,
                              child: ClipRect(
                                child: OverflowBox(
                                  alignment: Alignment.topLeft,
                                  minWidth: 2172,
                                  maxWidth: 2172,
                                  minHeight: 724,
                                  maxHeight: 724,
                                  child: Transform.translate(
                                    offset: const Offset(-32, -100),
                                    child: Image.asset(
                                      asset,
                                      key: const ValueKey(
                                        'map-adventure-artwork',
                                      ),
                                      width: 2172,
                                      height: 724,
                                      cacheWidth: cacheWidth,
                                      fit: BoxFit.fill,
                                      gaplessPlayback: true,
                                      excludeFromSemantics: true,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
