# Ben Canteen Animation — Full-Scene Version

This package contains only the eight animation frames and this README.

## Important correction

These frames are not center-cropped. Every frame preserves the complete 2:1 landscape canteen composition, including Ben, the vendor, counter, food trays, school background, SCHOOL CANTEEN sign, and menu board.

## Frame details

- Files: `frames/frame_01.png` to `frames/frame_08.png`
- Resolution: **1100 × 550 pixels**
- Aspect ratio: **2:1 landscape**
- Playback speed: **220–280 milliseconds per frame**
- Recommended default: **250 milliseconds per frame**

## Flutter setup

Copy the folder to:

```text
assets/story_solver/ben_canteen_full_scene/
```

Add to `pubspec.yaml`:

```yaml
flutter:
  assets:
    - assets/story_solver/ben_canteen_full_scene/frames/
```

Run `flutter pub get`.

## Flutter widget

```dart
import 'dart:async';
import 'package:flutter/material.dart';

class BenCanteenFullScene extends StatefulWidget {
  const BenCanteenFullScene({super.key});

  @override
  State<BenCanteenFullScene> createState() => BenCanteenFullSceneState();
}

class BenCanteenFullSceneState extends State<BenCanteenFullScene> {
  static const int frameCount = 8;
  Timer? _timer;
  int _frame = 0;

  @override
  void initState() {
    super.initState();
    replay();
  }

  void replay() {
    _timer?.cancel();
    setState(() => _frame = 0);
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      setState(() => _frame = (_frame + 1) % frameCount);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final number = (_frame + 1).toString().padLeft(2, '0');
    return AspectRatio(
      aspectRatio: 2,
      child: Image.asset(
        'assets/story_solver/ben_canteen_full_scene/frames/frame_$number.png',
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        filterQuality: FilterQuality.high,
      ),
    );
  }
}
```

Use `BoxFit.contain`, not `BoxFit.cover`. `BoxFit.cover` can crop the edges of the full scene. Do not add internal padding around the animation.

To connect a Replay button, create a `GlobalKey<BenCanteenFullSceneState>()` and call `key.currentState?.replay()`.
