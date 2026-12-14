# SubtraVenture celebration

Four transparent PNGs, each with both characters. Play 01 → 02 → 03 → 04 → 01.

- 01: eyes open, fists low — 160 ms
- 02: eyes open, fists lifting — 100 ms
- 03: eyes closed, fists raised — 160 ms
- 04: eyes reopening, fists lowering — 100 ms

## Instructions for the implementing agent

Copy the four numbered PNGs into `assets/celebration/` and add that directory to the existing `flutter.assets` list in `pubspec.yaml`. Explicitly list the files in numeric order. Precache them with `precacheImage(AssetImage(path), context)` before playing. Swap the image displayed by `Image.asset` at the intervals above, with `gaplessPlayback: true`, inside a fixed-size container using `BoxFit.contain` and bottom-center alignment. Keep the transparent padding; do not crop frames independently. Loop while the victory screen is visible and cancel the timer or dispose the controller when leaving. If reduced motion is enabled, show frame 03 without animating.
