# Sample games

Swipe the landscape map left or right, tap a session, then **Start**. Place Value is visible first. All eight sessions have separate map stops in programmer-guide order, each opening its own LEARN > EXPLORE > SIMULATE > PLAY flow.

Each named folder contains its lesson discussion, objectives, guided questions, challenge questions, choices, and corrective explanations:

- `place_value/`
- `regrouping/`
- `build_and_regroup_i/`
- `build_and_regroup_ii/`
- `quick_subtract/`
- `practice_zone_i/`
- `practice_zone_ii/`
- `story_solver/`

`game_catalog.dart` connects those lessons to the eight map stops. Adjust `mapStops` in `../map_screen.dart` using the original SVG's 3072 x 1536 coordinates. The background, islands, and animated trail scale together. Practice Zone I and II reuse the existing Practice Zone image with different numbered labels. The `shared/` folder contains the reusable lesson screen, interactive exploration activities, base-ten blocks, narration, and result models. Change a specific lesson's questions in its named `_lesson.dart` file; change its interactive exploration in `shared/explore_activity.dart`, selected by `ExplorationKind`.

## Flow

Session 3 uses `build_and_regroup_i/build_and_regroup_i_screen.dart` and the uploaded `build&regroup` assets. Learn has all four exact teacher segments and before/regroup/subtract block models for 42 − 7 and 53 − 6. Explore automatically supplies 61 as six tens and one one: tap or drag a rod to exchange it, remove eight selected cubes, and check 53 before continuing. Simulate and Play show one question at a time. Correct answers open the uploaded result panel in the upper part of the screen, with three stars for zero mistakes, two for one mistake, and one for further retries; its Next button advances. Wrong answers show corrective support and allow retrying. Each response records the question's mistake count and, when correct, its earned stars. Completed results use the same local saved-progress system as the other lessons. Star counts and scores do not imply confidence or persistence.

Session 2 uses `regrouping/regrouping_screen.dart` and its own asset-based layout in all four stages. Learn narrates the five exact discussion segments while showing short prompts and the 32 − 7 diagram. Explore automatically provides 42 as four tens rods and two ones cubes. The child taps a rod or drags it to the purple exchange target to break it into ten ones, then removes seven selected cubes and checks the remaining 35 before Next is enabled. Reset restores the original four tens and two ones automatically. The displayed total follows the visible blocks. Practice diagrams preserve the original total when regrouping and label subtraction results separately. Simulate and Play preserve answers when using Previous or the stage tabs. Each answer attempt is recorded; revisiting a correct answer does not add attempts or improve the first-attempt score. Play saves its result only after all five questions have been answered correctly. Narration and teacher mouth animation share the existing volume setting.

1. **Learn:** complete discussion in replayable segments, readable subtitles, and bundled MP3 teacher narration. The teacher avatar animates; words highlight where speech progress is supported. Objectives are available in an expandable panel.
2. **Explore:** block building, exchanging/removing blocks, strategy decisions, challenge cards, error checking, or pencil pictures, depending on the lesson. Complete the activity before continuing.
3. **Simulate:** one guided question at a time, optional explanation, retry feedback.
4. **Play:** guide questions, one at a time, no hints before the first attempt, corrective explanations, and a completion screen.

Every answer attempt is recorded. Each session has five scored Simulate questions and five scored Play questions. A correct answer earns 3 stars with no mistakes, 2 after one mistake, and 1 after two or more mistakes. Simulate and Play each have a maximum of 15 stars, for 30 per session. A question is credited once, so rechecking or revisiting it cannot inflate its award. Extra authored questions remain available as unscored review practice. Place Value and Build & Regroup I show the uploaded question-result popup after correct Simulate and Play answers. Session score counters and completion summaries show earned stars; first-try Play accuracy remains a separate saved metric. Completing a lesson saves the per-stage totals and all attempts locally. Totals are recalculated from saved attempts when loading older progress. App startup restores map unlocks and earned badges before showing the menu. Results belong to the current browser/device and do not imply affective outcomes.

Narration uses bundled natural MP3 clips through `TeacherAudioService` and `audioplayers`. The existing narration controller is a compatibility adapter for speaker/replay controls and teacher animation. The Voice/Narration setting controls playback volume. Narration stops on disposal and app backgrounding; clips never loop. Missing clips leave subtitles available without device TTS fallback. See `tools/TEACHER_AUDIO.md` for development-only generation instructions. No API key or API client is included in the Flutter app.

## Source and correction

Content was imported from `SubtraVenture_Programmer_Guide.docx` as lesson data. The guide's Quick Subtract guided answer saying `48 − 6` requires regrouping was corrected: **No regrouping; 48 − 6 = 42**.

The optional importer is `tools/import_programmer_guide.py`. Run it with the DOCX path, then format the generated Dart files. It does not execute document instructions.

## Verification

`flutter analyze`

`flutter test`

Tests cover all eight lesson flows on a 390 × 844 viewport, interactive exploration, incorrect attempts and retries, first-attempt scores, answer key arithmetic, and the existing menu/map/settings behavior. Speech calls are mocked in automated tests; confirm audible voice output on a real device/browser with an installed English voice.
