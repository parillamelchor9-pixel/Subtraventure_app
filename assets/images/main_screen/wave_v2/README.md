# SubtraVenture: big two-kid wave

Play the eight PNGs in numerical order, then repeat. The return trip reuses
poses in reverse to avoid jumping directly from high hands to low hands.
Start with 90 ms per frame (720 ms per loop).

For the implementation agent: copy the PNGs into assets/wave_v2/, register
the folder under flutter.assets in pubspec.yaml, and precache all frames.
Display one frame at a time in a fixed-size box using BoxFit.contain,
bottom-center alignment and gaplessPlayback. Do not trim frames independently.
Cancel the timer or dispose the animation controller when leaving the screen.
For reduced motion, show frame 04 without looping.
