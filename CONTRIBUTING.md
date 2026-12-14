# Contributing

Discuss substantial lesson, scoring, progression, or UI changes with the maintainer first. Keep changes focused; avoid unrelated dependency upgrades or asset regeneration.

1. Use the documented Flutter/Dart toolchain and run `flutter pub get`.
2. Work on a topic branch. Preserve authored lesson text and asset provenance.
3. Add meaningful checks for behaviour changes. Check small screens, orientation, and larger text for UI changes.
4. Run `flutter analyze` and the available tests documented in README. Report missing fixtures and platform checks not run.
5. Submit a pull request explaining the problem, resulting behaviour, validation, and relevant screenshots.

Never submit learner information, credentials, signing keys, local SDK paths, caches, or build outputs. Keep `pubspec.lock` committed and review manifest changes whenever assets change. Replace user-supplied audio/images only for an agreed reason.

No project software licence has been assigned. Do not add or change one without owner approval; retain third-party notices.
