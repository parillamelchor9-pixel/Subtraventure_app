# Session 4: Build & Regroup II

This feature uses the supplied `assets/images/build&regroup2.zip` PNGs directly. They are copied byte-for-byte into `assets/images/build_regroup2/`; original archives, Session 3 artwork, audio, routes, global theme, and other session screens are retained. Backgrounds use cover, the teacher uses its original aspect ratio, and each panel keeps its original image ratio. Content scrolls within the board rather than stretching the image or shrinking its touch targets below 48 logical pixels.

## Files and responsibilities

- `build_and_regroup_ii_lesson.dart`: existing exact lesson narration and question/answer data.
- `session4_content.dart`: stage enum, short prompts, first hints, corrective explanations, and pending audio locations.
- `session4_controller.dart`: stage locks, Learn pages, Explore state, choice order, attempts, rewards, completion, and replay behavior.
- `session4_progress.dart`: autosaves this session's unfinished activity using `SharedPreferencesAsync`, the same storage mechanism used by `GameProgress`. Its separate key is `subtraventure.session4.activity.v1`. Completed lessons, map unlocks, and badges continue to use the existing `GameProgress` service.
- `session4_widgets.dart`: responsive scaffold/header/tabs, animated teacher adapter, speech bubble, original-ratio image panel, rods/cubes/models, aligned vertical equation, progress bar, answer buttons, feedback, and completion content.
- `build_and_regroup_ii_screen.dart`: connects the above with the existing route, MP3 narration and result popup; handles safe departure, current-activity replay, confirmed whole-session reset, and continuing to the next existing lesson.
- `build_regroup_ii_play_blocks.dart`: the previously integrated optional workspace is retained without changes; grading in this UI uses the structured assessment choices.

Learn unlocks Explore when the last explanation page is reached. Explore walks through the five directions and automatically provides the initial blocks. The pupil exchanges one selected ten, removes exactly eight ones, removes one selected ten, and checks two tens plus five ones. Checking 25 unlocks Simulate. All five correct guided responses unlock Play. All five correct Play responses save completion and unlock the next lesson through the existing map progression.

The per-question 3/2/1 star rule is reused: first correct attempt earns 3, one prior mistake earns 2, and two or more mistakes earns 1. Hints and replay never erase attempts. Awards are deduplicated by the shared reward functions. Completion shows stars, correct answers, and total attempts; no affective judgments are inferred from scores.

Drafts autosave after state changes and flush before leaving. A departure prompt appears only if a save failed. A confirmed whole-session replay resets only the Session 4 draft; previously completed map unlocks remain available. Unsupported/missing storage does not crash the activities.

## Audio

The feature reuses `NarrationController` / `TeacherAudioService` and the existing bundled MP3 index. Legacy minus-sign keys remain compatible without modifying recordings. The shared teacher animation cycles its five talking states over 500 ms (approximately 100 ms each) only while audio is playing; it returns to the closed frame when playback stops. Assets are precached once per screen.

The speaker in the footer replays narration and keeps the text bubble clear. Missing recordings safely leave readable text available. No device TTS, paid API, or runtime speech-generation call is used. `session4PendingAudio` in the content file documents future local MP3 locations under `assets/audio/session4/learn/`, `explore/`, `simulate/`, and `play/`. Add locally created clips to the existing narration index and register those subfolders if populated; existing recordings are not overwritten by this UI update.

## Verification

Run `flutter pub get`, `dart format lib/games/build_and_regroup_ii`, `flutter analyze`, and `flutter test`. Controller and UI tests cover required answer keys, attempts, 3/2/1 rewards, stage locks, storage restoration, exact Explore arithmetic, invalid actions, current replay, confirmed reset, completion, and narrow/tall phone layouts. Source assets can be compared directly with the ZIP; no bitmap regeneration is needed.
