# Local teacher audio

The development-only generator uses `hexgrad/Kokoro-82M` locally with `af_heart` (American English female) at speed 0.88. It makes no paid API calls and does not read or require an API key. No inference server is needed. See the project [README](../README.md#local-teacher-narration-on-windows) for exact PowerShell installation and generation commands.

Use a 64-bit Python 3.10-3.13 environment. `requirements.txt` pins Kokoro and Misaki to 0.9.4, constrains Transformers below version 5, and installs NumPy, PyTorch, and LAME for MP3 encoding. The documented setup installs CPU PyTorch first to avoid unnecessary GPU packages. The spaCy English model is downloaded explicitly during setup. Misaki's English dependencies provide eSpeak NG library/data loading for pronunciation fallback. No FFmpeg executable or Flutter runtime TTS dependency is needed.

Packages, model weights, the voice pack, and language data require free downloads on first use. After those resources are cached, synthesis runs locally. Use `--device cpu` (the default) with the documented CPU installation. `--device cuda` requires a separately configured CUDA-enabled PyTorch installation; `--device auto` lets Kokoro choose a device. No credentials are stored or passed to the generator.

## Stable files and incremental generation

1. `tools/export_teacher_dialogues.dart` exports authored and runtime dialogue to `tools/teacher_dialogues.json`.
2. `tools/generate_teacher_audio.py` also reads the guide-aligned Session 4 scripts under `docs/session4_narration/scripts/`.
3. The original sentence splitting, clip naming, per-session folders, and text lookup keys are preserved. Output remains `assets/audio/session1/` through `assets/audio/session8/`, with ordered clip lists in `assets/audio/narration_index.json`.
4. Every existing MP3 is skipped by default, regardless of the old fingerprint cache or which generator created it. A fully completed batch does not even import or load Kokoro. `--overwrite` is an explicit opt-in to replace existing clips; voice/script changes do not silently overwrite audio.
5. A single `LocalTeacherSynthesizer` creates one Kokoro pipeline and preloads one `af_heart` voice pack for all pending dialogue entries. The pipeline uses inference mode and all audio chunks it returns. Each clip is encoded locally as a real 128 kbps, 24 kHz, mono MP3. Files are written through `.mp3.part` and replaced only after successful synthesis/encoding, so interrupted runs can resume by rerunning the command.

`--dry-run` refreshes the index and reports planned, pending, and skipped clips using only Python's standard library. It does not import audio packages, instantiate a model, download anything, or synthesize speech. `--session session4` limits synthesis to Session 4; the default command prepares all sessions. The index continues to describe the complete app catalog, so other ungenerated clips remain unavailable until their sessions are generated.

## Natural delivery

The generator expands math symbols and known legacy incorrectly decoded minus glyphs into clear spoken words. It preserves question marks, adds gentle punctuation to encouragement and transition phrases, and uses Misaki's supported stress markup for “tens,” “ones,” “exchange,” “regroup,” and “subtract.” This is prosody markup, not a spoken style instruction. Original subtitle and index text stays unchanged.

Each MP3 includes 60 ms of leading room and 300 ms of trailing silence, increased to 450 ms after questions. Automatically chunked speech receives a small 120 ms gap. These pauses survive the Flutter service's sequential playback. Kokoro does not accept the previous API's free-form voice instructions: expression comes from the selected voice, pacing, punctuation, emphasis, and silence. Listen to representative clips and adjust `--speed` if needed before releasing them.

## Flutter playback

The Flutter app remains unchanged by this generator migration. It plays bundled MP3s through `TeacherAudioService` and `audioplayers`; speaker/replay buttons use the existing controller adapter. Playback respects narration volume, serializes requests, supports pause/resume/replay/stop, stops on screen disposal or backgrounding, and does not loop. Missing clips leave readable lesson text without device TTS fallback. Settings already disclose that the voice is AI-generated.

Rebuild/restart the app after generating audio so new assets are bundled. Session 4 scripts and runtime authored dialogue now follow the reviewed programmer guide; see docs/NARRATION_GUIDE_REVIEW.md. The Python tools, virtual environment, and model cache are not Flutter assets or APK contents.

## Validation

```powershell
.\.venv-audio\Scripts\python.exe -m unittest discover -s tools -p test_generate_teacher_audio.py
.\.venv-audio\Scripts\python.exe tools/generate_teacher_audio.py --dry-run
```

Tests cover stable clip paths, clean math pronunciation, question/encouragement prosody, existing-file skips, explicit overwrites, session filtering, dry-run without model initialization, one pipeline/voice per batch, pauses, empty audio failures, and real local MP3 encoding when NumPy/LAME are installed. They mock Kokoro inference and do not download weights. Full model generation and listening review are separate from these offline checks.

Files changed for this migration: `tools/generate_teacher_audio.py`, `tools/test_generate_teacher_audio.py`, `requirements.txt`, `README.md`, `tools/TEACHER_AUDIO.md`, and `.gitignore` (excludes `.venv-audio/`). Flutter source and asset registrations are unchanged.

Upstream references:

- Kokoro: https://github.com/hexgrad/kokoro
- Pipeline and voice loading: https://github.com/hexgrad/kokoro/blob/main/kokoro/pipeline.py
- Misaki emphasis syntax: https://github.com/hexgrad/misaki/blob/main/misaki/en.py
- Local MP3 encoder: https://github.com/chrisstaite/lameenc

## Refreshing changed guide dialogue

Before changing scripts, save a copy of assets/audio/narration_index.json. After exporting the new authored dialogue, use --refresh-from-index with that saved index. Only clips whose script mapping changed are regenerated; already refreshed clips resume from their matching source text and MP3 hash in tools/teacher_audio_receipts.json. --guide-only selects teacher dialogue, question prompts, and corrective explanations. Default runs still skip existing MP3s.

Run tools/audit_guide_narration.py with the guide DOCX path after exporting the authored text. The audit treats the document as reference data, reports wording and answer-key differences, and records two documented paper typos without teaching an incorrect answer. See docs/NARRATION_GUIDE_REVIEW.md for PowerShell commands and verification limits.

## Narration pause timing

Teacher clips preserve their spoken speed and pitch. Silent leading/trailing padding longer than 200 ms is reduced to 100 ms; silent internal gaps longer than 750 ms retain 350 ms of breathing room. The generator applies this before MP3 encoding. This keeps sequential instructions moving while the teacher animation follows the playback state. Existing bundled narration has been processed with the same thresholds. Music and sound effects are untouched.
