# SubtraVenture — Challenge 4 Mango Market Animation

## Purpose

These numbered PNG frames animate **only the mango-market picture** in the Story Solver **CHALLENGE 4 / 5** screen. The farmer raises a basket of mangoes, offers one mango to the buyer, and returns to the starting pose. The original story question, wooden panel, and answer buttons remain separate Flutter UI elements.

## Asset specifications

- Format: PNG, full rectangular scene with no UI border, buttons, or story text.
- Frame count: **10**, named `frame_001.png` through `frame_010.png` inside `frames/`.
- Frame dimensions in this ZIP: **1024 × 432 pixels** (high-resolution, about 2.37:1).
- The alternate original-display-size ZIP contains the same sequence at **256 × 108 pixels**.
- Suggested interval: **170 milliseconds per frame** (about 5.9 frames/second); repeat indefinitely.
- Loop order: `001 → 002 → ... → 010 → 001`. The final four files reverse earlier poses so the restart is gentler.
- Use **all frames at the same displayed width and height**. Do not crop any individual frame.

## Instructions for the AI coding agent

1. Extract exactly one resolution variant to `assets/animations/challenge4_mango/`. Place `frame_001.png` through `frame_010.png` together in that directory. Do not mix resolutions.
2. Register the directory in `pubspec.yaml`:

   ```yaml
   flutter:
     assets:
       - assets/animations/challenge4_mango/
   ```

3. Insert the animation **only inside the existing picture window** of the Challenge 4 Story Solver screen. Preserve the surrounding wooden frame and every original text element (including the story about 91 mangoes and 46 sold), all four choice labels, the Replay and Check controls, and the existing answer logic. The correct mathematical answer remains **45 mangoes**.
4. Preserve the picture window's aspect ratio (approximately **256:108**). Scale with `BoxFit.contain` or matching constraints so neither child nor basket is cut off. The high-resolution frames can be displayed at the original window size; do **not** enlarge the panel just because the PNGs are larger.
5. Precache the frames before or as the screen appears, enable `gaplessPlayback` to reduce flashes, and cancel the playback timer on disposal. Pause the animation when the route is inactive if the app already has a lifecycle mechanism.
6. Do not draw the wooden panel as part of these animation frames; it is a separate UI layer. Do not add any numbers or interface buttons over the picture itself.

## Example Flutter player

```dart
import 'dart:async';
import 'package:flutter/material.dart';

class MangoMarketLoop extends StatefulWidget {
  const MangoMarketLoop({super.key});

  @override
  State<MangoMarketLoop> createState() => _MangoMarketLoopState();
}

class _MangoMarketLoopState extends State<MangoMarketLoop> {
  static const String directory = 'assets/animations/challenge4_mango';
  static const int frameCount = 10;
  Timer? _timer;
  int _frame = 1;

  String framePath(int number) =>
      '$directory/frame_${number.toString().padLeft(3, '0')}.png';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (int i = 1; i <= frameCount; i++) {
        precacheImage(AssetImage(framePath(i)), context);
      }
    });
    _timer = Timer.periodic(const Duration(milliseconds: 170), (_) {
      if (!mounted) return;
      setState(() => _frame = _frame == frameCount ? 1 : _frame + 1);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 256 / 108,
      child: Image.asset(
        framePath(_frame),
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
      ),
    );
  }
}
```

## Verification checklist

- [ ] All 10 frame files load without missing-asset errors.
- [ ] The loop restarts automatically after `frame_010.png`.
- [ ] The picture remains within its original window with no clipping or stretching.
- [ ] Every original question/answer UI element and its logic are unchanged.
- [ ] Animation stops when its widget is disposed.

> Note: The frames are generated key poses, rather than a pixel-identical traditional animation. Minor background-detail variation may be visible between poses.
