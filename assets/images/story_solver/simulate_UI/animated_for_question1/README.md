# Ben Borrows a Book — Flutter Frame Animation

This package contains only the full landscape animation frames and this guide.

## Asset details

- 8 PNG frames
- Exact size: `1100 × 550` pixels
- Aspect ratio: `2:1`
- Full classroom-library scene; no UI panel, buttons, labels, or cropped characters
- Suggested timing: `250 ms` per frame
- Playback: play once when the question opens; use the Replay button to restart

## Copy into the Flutter project

Copy the `frames` folder to:

```text
assets/story_solver/ben_library_animation/frames/
```

Add this to `pubspec.yaml`:

```yaml
flutter:
  assets:
    - assets/story_solver/ben_library_animation/frames/
```

Then run:

```text
flutter pub get
```

## Flutter widget

```dart
import 'dart:async';
import 'package:flutter/material.dart';

class BenLibraryAnimation extends StatefulWidget {
  const BenLibraryAnimation({super.key});

  @override
  State<BenLibraryAnimation> createState() => BenLibraryAnimationState();
}

class BenLibraryAnimationState extends State<BenLibraryAnimation> {
  static const int frameCount = 8;
  static const Duration frameTime = Duration(milliseconds: 250);

  int frameIndex = 0;
  Timer? timer;

  String get currentFrame =>
      'assets/story_solver/ben_library_animation/frames/'
      'frame_${(frameIndex + 1).toString().padLeft(2, '0')}.png';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => replay());
  }

  void replay() {
    timer?.cancel();
    setState(() => frameIndex = 0);

    timer = Timer.periodic(frameTime, (activeTimer) {
      if (!mounted) {
        activeTimer.cancel();
        return;
      }

      if (frameIndex >= frameCount - 1) {
        activeTimer.cancel(); // Hold the final frame.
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
          currentFrame,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}
```

## Connect the Replay button

```dart
final benAnimationKey = GlobalKey<BenLibraryAnimationState>();

BenLibraryAnimation(key: benAnimationKey),

ElevatedButton(
  onPressed: () => benAnimationKey.currentState?.replay(),
  child: const Text('REPLAY'),
),
```

Use `BoxFit.contain` and an `AspectRatio` of `2` so the complete image remains visible on every device. Do not use `BoxFit.cover`, because it can crop the scene.
