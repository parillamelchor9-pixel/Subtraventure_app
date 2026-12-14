# Story Solver — Paper Activity Assets

## Included files

- `guided_question_3_blank_board.png` — high-resolution board asset with:
  - original guided-question header, equation, decorations, and panel design
  - transparent picture opening for the animation
  - blank answer area with the four answer buttons removed
- `animation_frames/frame_01.png` to `frame_06.png`
  - exact size: `1100 × 550`
  - exact aspect ratio: `2:1`
  - full classroom scene with no cropping
  - pupils take paper, cut it, place it down, and show the completed activity

## Flutter asset setup

Copy the package into your Flutter project, for example:

```text
assets/story_solver/paper_question/
```

Add this to `pubspec.yaml`:

```yaml
flutter:
  assets:
    - assets/story_solver/paper_question/
    - assets/story_solver/paper_question/animation_frames/
```

Run:

```text
flutter pub get
```

## Frame animation widget

```dart
import 'dart:async';
import 'package:flutter/material.dart';

class PaperCuttingAnimation extends StatefulWidget {
  const PaperCuttingAnimation({super.key});

  @override
  State<PaperCuttingAnimation> createState() =>
      PaperCuttingAnimationState();
}

class PaperCuttingAnimationState extends State<PaperCuttingAnimation> {
  static const frameCount = 6;
  static const frameDuration = Duration(milliseconds: 300);

  int frameIndex = 0;
  Timer? timer;

  String get framePath =>
      'assets/story_solver/paper_question/animation_frames/'
      'frame_${(frameIndex + 1).toString().padLeft(2, '0')}.png';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => replay());
  }

  void replay() {
    timer?.cancel();
    setState(() => frameIndex = 0);

    timer = Timer.periodic(frameDuration, (currentTimer) {
      if (!mounted || frameIndex >= frameCount - 1) {
        currentTimer.cancel();
        return;
      }
      setState(() => frameIndex++);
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
      aspectRatio: 2,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.asset(
          framePath,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}
```

## Replay button

```dart
final paperAnimationKey = GlobalKey<PaperCuttingAnimationState>();

PaperCuttingAnimation(key: paperAnimationKey),

ElevatedButton(
  onPressed: () => paperAnimationKey.currentState?.replay(),
  child: const Text('REPLAY'),
),
```

Keep `AspectRatio(aspectRatio: 2)` and `BoxFit.contain` so the full landscape scene remains visible and is never cropped.
