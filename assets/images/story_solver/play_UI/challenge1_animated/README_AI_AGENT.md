# SubtraVenture — Story Solver Challenge 1: Sticker Sharing Animation

## What these files are

This ZIP contains an animated version of the **picture only** in the SubtraVenture Story Solver **CHALLENGE 1 / 5** screen: Ana, a girl with brown hair, pink hair clip, purple shirt and pink backpack, holds out a colorful sticker sheet to her smiling friend, who has a black ponytail, yellow shirt and blue backpack. The two girls gently exchange the sheet in a repeating loop.

The PNG frames contain **no wooden panel border, no multiple-choice buttons, and no lesson text**. Those elements must remain part of the existing Flutter UI.

## Dimensions and timing

| Item | Value |
| --- | --- |
| Files | `frames/frame_001.png` through `frames/frame_010.png` |
| Frame count | 10 |
| Size in this ZIP | **806 × 320 pixels** (high-resolution) |
| Alternate original-size ZIP | **528 × 210 pixels** |
| Display aspect ratio | Approximately **2.52:1** |
| Playback timing | **160 milliseconds per frame** |
| Playback order | `001 → 002 → ... → 010 → 001`, repeat forever |
| Transparency | The scene has an opaque illustrated background; the **separate panel's picture window** may be transparent |

The last four PNGs reverse earlier poses to make the loop easier to repeat. Always show **one complete PNG at a time**. Never crop different amounts from individual frames.

## Mandatory directions for the Flutter AI coding agent

1. Extract **only one** frame-resolution set to `assets/animations/challenge1_stickers/`. Keep the names exactly `frame_001.png` to `frame_010.png`; do not mix sizes.
2. Register that folder in `pubspec.yaml`:

   ```yaml
   flutter:
     assets:
       - assets/animations/challenge1_stickers/
   ```

3. Place the looping image **inside the existing rounded picture window** of the Challenge 1 Story Solver board. If using the separate transparent-board PNG, draw the animation behind that board so the wood border is visible above it. Do not overlay the animation on top of the border.
4. **Do not remove, replace, or restyle any text outside the picture window.** Preserve the title `CHALLENGE 1 / 5`, the story `Ana has 56 stickers and gives 18 to a friend. How many remain?`, the equation `56 − 18 = ?`, the answer buttons, and the Replay Story / Check controls. The correct answer remains **38 stickers**.
5. Keep the picture rectangle at its current screen size and aspect ratio. High-resolution PNGs are meant for sharper rendering, **not for making the layout larger**. Use `BoxFit.contain` so both girls, their hands and the sheet remain visible with no clipping.
6. Preload all frames when this challenge screen opens, use `gaplessPlayback: true`, and cancel the frame timer on `dispose()`. Reuse the app's existing route or app-lifecycle pause handling if available.
7. Do not change question logic, navigation, scoring, answer validation, or other challenge screens. Only substitute this animation into the picture area.

## Example Flutter frame player

```dart
import 'dart:async';
import 'package:flutter/material.dart';

class StickerSharingLoop extends StatefulWidget {
  const StickerSharingLoop({super.key});

  @override
  State<StickerSharingLoop> createState() => _StickerSharingLoopState();
}

class _StickerSharingLoopState extends State<StickerSharingLoop> {
  static const String folder = 'assets/animations/challenge1_stickers';
  static const int count = 10;
  int frame = 1;
  Timer? timer;

  String source(int number) =>
      '$folder/frame_${number.toString().padLeft(3, '0')}.png';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (int i = 1; i <= count; i++) {
        precacheImage(AssetImage(source(i)), context);
      }
    });
    timer = Timer.periodic(const Duration(milliseconds: 160), (_) {
      if (!mounted) return;
      setState(() => frame = frame == count ? 1 : frame + 1);
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 528 / 210,
      child: Image.asset(
        source(frame),
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
      ),
    );
  }
}
```

## Agent's completion checklist

- [ ] Ten numbered frames load and animate in order, continuously.
- [ ] Both girls and the entire sticker sheet remain visible in the original picture window.
- [ ] No border, button, or text is drawn by the animation frames.
- [ ] All original text, choices, scoring and controls are unchanged.
- [ ] The timer is disposed correctly and the animation does not flicker on frame changes.

> These are AI-generated illustration keyframes rather than pixel-identical traditional cel animation, so small changes in background or character details can occur between frames.
