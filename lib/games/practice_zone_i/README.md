# Practice Zone I

The existing `practice_zone_i` lesson route now opens the dedicated asset-based screen. The UI uses the supplied background, teacher frames, header, blank panels, challenge cards, and navigation buttons from `assets/images/practice_zone1/`.

- Learn displays the supplied 73 − 28 worked example and replays both exact teacher discussions.
- Explore automatically builds 57, 68, and 42. Tapping or dragging removes blocks in place-value order. Challenge exchanges a selected ten before removing nine ones and one ten, leaving 23. Numeric answers are also supported; tapping a tens/ones field opens the keypad. An explanation is available after an attempted answer.
- Simulate displays six guided questions with hints and corrective explanations.
- Play displays six questions using the aligned tens/ones answer fields and number keypad.
- To preserve the previously requested 30-star cap, the first five questions per stage earn 3/2/1 stars; the sixth is labelled extra practice and does not award stars. All twelve questions and their attempts are recorded.
- Completion reports stars, completed questions, and attempts without drawing conclusions about affective objectives.

Activity drafts use `subtraventure.session6.activity.v1` in the existing shared-preferences backend. Global lesson completion and other sessions' data are preserved. Resetting blocks retains completed challenge credit. The hand hint uses the shared five-second idle behavior and disappears on touch.

The header and footer remain within SafeArea. Longer workspaces scroll between them. The teacher can extend behind the lesson panel without being cropped. The existing MP3 playback service handles replay, volume, and stopping audio when leaving.

`practice_zone_i_audio.dart` contains the supplemental Easy, Medium, and Challenge teacher scripts. The same definitions are exported by `tools/export_teacher_dialogues.dart`, avoiding separate runtime and generation wording. Selection, Start, Hint, retry, success, the exchange, and transitions from ones to tens have matching recordings. Replay repeats the latest workspace narration. Individual cube removals do not restart speech; narration changes only at the next teaching step. The full guide introduction remains available when viewing the challenge cards.

The clips are generated locally into `assets/audio/session6/` with Kokoro `af_heart`. Existing recordings are retained. No API key or paid speech service is used.
