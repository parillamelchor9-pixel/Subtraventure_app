# SubtraVenture

GitHub repository: https://github.com/parillamelchor9-pixel/Subtraventure_app

SubtraVenture is a complete Flutter project for evaluation. This repository contains the application source, platform projects, runtime assets, tests, documentation, and CI configuration needed to clone, inspect, test, and run the app.

A Flutter learning app for children practising place value and subtraction with regrouping through an animated teacher, bundled narration, base-ten blocks, guided questions, and independent practice.

## Features

- Twelve explorer avatars, age selection, and editable local profiles.
- Eight sessions: Place Value, Regrouping, Build & Regroup I and II, Quick Subtract, Practice Zone I and II, and Story Solver.
- Learn → Explore → Simulate → Play progression, interactive blocks, hints, and feedback.
- Map progression, achievements, scores out of 30, completed-session review, and retakes preserving best scores.
- Local settings and progress through SharedPreferences. Activity draft restoration is implemented in Sessions 4, 6, 7, and 8; other activities start anew when reopened.
- Bundled audio and animations; music stops during lesson activities.

## Technology and structure

Flutter/Dart with `shared_preferences`, `audioplayers`, `flutter_svg`, and `vector_graphics`. `pubspec.yaml` declares dependencies and assets; `pubspec.lock` records resolved versions. Optional Python audio tooling uses `requirements.txt`.

| Path | Purpose |
| --- | --- |
| `lib/` | Screens, profiles, settings, audio, and game modules |
| `assets/` | Images, animations, audio, and font notices |
| `android/` | Android application and Gradle build configuration |
| `test/` | Unit, widget, interaction, and layout tests |
| `tools/` | Asset checks and optional audio/optimization utilities |
| `.github/` | CI and contribution templates |

The repository is organized so evaluators can find the implementation in `lib/`, runtime assets in `assets/`, automated checks in `test/`, and maintenance utilities in `tools/`. Generated build output, dependency caches, local environments, credentials, and private learner data are excluded by `.gitignore`.

## Prerequisites and setup

Validated locally with **Flutter 3.47.4 stable / Dart 3.13.3**; the Dart constraint is `^3.13.3`. This project targets Android APK distribution. Install Git, Flutter, the Android SDK, Android SDK platform/build tools, and a compatible Java 17 toolchain.

```sh
git clone https://github.com/parillamelchor9-pixel/Subtraventure_app.git
cd Subtraventure_app
flutter doctor
flutter pub get
flutter devices
flutter run -d <android-device-id>
```

For a clean evaluation checkout, run `flutter pub get` before any test or build command. The project does not require a backend, account, API key, or database server.

On Windows, use your full `flutter.bat` path if Flutter is not on PATH. Keep the lockfile; no dependency upgrades are required for setup.

## Environment and database

No environment variables, API credentials, backend, or database service are required. No `.env.example` or migration step is applicable. Profiles, ages, settings, and progress are stored locally with SharedPreferences. Never commit real learner data, signing keys, or local SDK configuration.

## Validation

```sh
flutter analyze
flutter test --concurrency=2
```

The repository includes unit, widget, interaction, answer-key alignment, responsive layout, drag-and-drop, progress restoration, and narration playback checks.

The reference comparison in `test/guide_narration_test.dart` requires `docs/programmer_guide_narration.json`, absent from this checkout. Supply the reviewed reference to run it; do not manufacture it from the implementation. CI explicitly reports its absence and runs the other tests, including the comparison automatically when the fixture exists. To run available tests in PowerShell:

```powershell
$tests = @(Get-ChildItem test -Recurse -Filter '*_test.dart' | Where-Object { $_.Name -ne 'guide_narration_test.dart' } | ForEach-Object { $_.FullName })
flutter test --concurrency=2 @tests
```

## Build and install the Android APK

From the project root:

```powershell
flutter pub get
flutter analyze
flutter build apk --debug
```

The debug APK is created at `build/app/outputs/flutter-apk/app-debug.apk`. Install it on a connected Android device with:

```powershell
flutter install
```

For a smaller release package per CPU architecture, use:

```powershell
flutter build apk --release --split-per-abi
```

The release APKs are created under `build/app/outputs/flutter-apk/`, such as `app-arm64-v8a-release.apk`. To create one universal release APK instead, run `flutter build apk --release`.

The current Android configuration uses application ID `com.example.subraventure_app` and debug signing for local evaluation builds. Before publishing to Google Play, configure a unique application ID and private release signing; keep keystores and `key.properties` out of Git.

Keep runtime assets consistent with `pubspec.yaml`. Runtime binaries are committed, so cloning is larger than for a code-only repository. Original asset archives, previews, caches, and build outputs remain local and are ignored. Run `python tools/verify_release_assets.py <path-to-apk>` to check a built APK. Audio generation and optimization can rewrite assets/manifests: read their documentation before running them.

## Repository policies

See [CONTRIBUTING.md](CONTRIBUTING.md) and [SECURITY.md](SECURITY.md). No project software licence has been assigned. Existing third-party notices, including the Fredoka font licence, are retained; public access grants no additional licence.

## Local teacher narration on Windows

Audio regeneration additionally requires ten prepared `.txt` scripts in `docs/session4_narration/scripts/`, currently absent. Restore the reviewed scripts before running the exporter/generator instructions below. Bundled audio already supports running the app without regeneration. `python -m unittest discover -s tools -p 'test_*.py'` currently passes 11 of 12 checks; the catalog check requires those scripts.

Teacher clips are generated locally with Kokoro-82M and the American female voice `af_heart`, at a gentle 0.88 speaking speed. No API key, paid speech API, or device TTS is used. The model loads once per run, and existing MP3 files are skipped. Output filenames and the Flutter narration index stay compatible with the app.

Optional: use 64-bit Python 3.10 and run these commands in PowerShell. The virtual environment is used directly, so no activation or execution-policy change is needed:

```powershell
Set-Location '<path-to-clone>'
py -3.10 -m venv .venv-audio
.\.venv-audio\Scripts\python.exe -m pip install --upgrade pip
.\.venv-audio\Scripts\python.exe -m pip install "torch>=2.2,<3" --index-url https://download.pytorch.org/whl/cpu
.\.venv-audio\Scripts\python.exe -m pip install -r requirements.txt
.\.venv-audio\Scripts\python.exe -m spacy download en_core_web_sm

flutter pub get
dart tools/export_teacher_dialogues.dart
.\.venv-audio\Scripts\python.exe tools/generate_teacher_audio.py --dry-run
.\.venv-audio\Scripts\python.exe tools/generate_teacher_audio.py

flutter run
```

Installation and the first synthesis require internet access to download free packages, Kokoro weights, `af_heart`, and language resources. Synthesis runs on your PC; cached resources can then be reused. These commands install CPU PyTorch, so no NVIDIA GPU is required. MP3 encoding uses the bundled LAME Python wheel; FFmpeg is not needed. Kokoro's English dependencies include the eSpeak NG library loader for pronunciation fallback, rather than device narration.

`--dry-run` works even before installing the audio requirements: it refreshes the index and reports pending/skipped clips without loading or downloading a model. To generate only Session 4, add `--session session4`. To adjust pacing, use `--speed 0.92`. Existing audio is always skipped by default, including files made by the earlier generator. To deliberately replace it with the new voice, use `--overwrite` (optionally combined with `--session session4`). Listen to samples before regenerating the entire catalog. Rebuild/restart Flutter after generation to bundle the new assets.

The generator preserves question intonation, gently emphasizes math vocabulary, and adds small sentence pauses without changing the lesson text or math. See [the audio guide](tools/TEACHER_AUDIO.md) for implementation and testing details.

## Evaluation checklist

- Complete Flutter/Dart source: `lib/`
- Application assets and Android build files: `assets/` and `android/`
- Setup and run instructions: provided above
- Automated validation: `test/` and `.github/workflows/`
- Accessible repository: [github.com/parillamelchor9-pixel/Subtraventure_app](https://github.com/parillamelchor9-pixel/Subtraventure_app)
