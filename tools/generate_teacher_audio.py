"""Development-only, local Kokoro teacher narration with the af_heart voice.

Run export_teacher_dialogues.dart first to refresh authored lesson dialogue.
Install requirements.txt for synthesis. --dry-run needs only Python's standard
library: it never imports Kokoro, loads a model, or downloads anything.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
MODEL = 'hexgrad/Kokoro-82M'
VOICE = 'af_heart'
SAMPLE_RATE = 24000
DEFAULT_SPEED = 0.88


def normalize(text):
    return re.sub(r'\s+', ' ', text).strip()


def segments(text):
    # Sentence clips can be reused in dynamic question/feedback combinations.
    return [part for part in re.split(r'(?<=[.!?])\s+', normalize(text)) if part]


def dialogues():
    entries = json.loads((ROOT / 'tools/teacher_dialogues.json').read_text(encoding='utf-8-sig'))
    names = [
        'learn_intro', 'learn_discussion', 'learn_example_64_28',
        'explore_intro', 'simulate_instruction', 'correct_feedback',
        'incorrect_hint', 'incorrect_extra_support', 'play_instruction', 'completion',
    ]
    scripts = sorted((ROOT / 'docs/session4_narration/scripts').glob('*.txt'))
    if len(scripts) != 10:
        raise ValueError('Expected ten prepared Session 4 narration scripts.')
    # Prefer the explicitly supplied teacher script for Session 4 production.
    prepared = [{'session': 'session4', 'name': name, 'text': script.read_text(encoding='utf-8-sig')}
                for name, script in zip(names, scripts)]
    # Give the 52 minus 27 example its own named dialogue.
    discussion = prepared[1]['text']
    marker = 'Let us solve 52 minus 27.'
    before, example = discussion.split(marker, 1)
    prepared[1]['text'] = before.strip()
    prepared.insert(2, {'session': 'session4', 'name': 'learn_example_52_27', 'text': marker + example})
    return prepared + entries


def plan(entries):
    index, jobs, seen, used_paths = {}, [], {}, set()
    for entry in entries:
        session, name = entry['session'], entry['name']
        if not re.fullmatch(r'session[1-8]', session) or not re.fullmatch(r'[a-z0-9_]+', name):
            raise ValueError('Invalid dialogue identifier.')
        paths = []
        for number, text in enumerate(segments(entry['text']), 1):
            if len(text) > 1200:
                raise ValueError(f'{session}/{name}: split this long sentence before generation.')
            key = (session, text)
            if key not in seen:
                suffix = '' if number == 1 else f'_{number:02d}'
                relative = f'audio/{session}/{name}{suffix}.mp3'
                if relative in used_paths:
                    raise ValueError(f'Duplicate clip path: {relative}')
                used_paths.add(relative)
                seen[key] = relative
                jobs.append({'path': relative, 'text': text, 'session': session})
            relative = seen[key]
            paths.append(relative)
            index.setdefault(text, [relative])
        if paths:
            index[normalize(entry['text'])] = paths
    return index, jobs


def speech_text(text):
    # Some legacy authored questions contain a mis-decoded minus glyph.
    # Keep original index/subtitle keys but give the voice clean math words.
    marker = '\u2212'
    variants = [marker]
    for _ in range(2):
        marker = marker.encode('utf-8').decode('cp1252')
        variants.append(marker)
    for variant in reversed(variants):
        text = text.replace(variant, ' minus ')
    text = re.sub(r'(?<=\d)\s*-\s*(?=\d)', ' minus ', text)
    text = text.replace(' = ', ' equals ').replace(' + ', ' plus ')
    text = text.replace(' / ', ' out of ').replace(' & ', ' and ')
    return normalize(text)


def expressive_text(text):
    """Shape prosody without adding words or changing subtitle/index keys."""
    text = speech_text(text)
    text = re.sub(r'^(Now|Next|First|Remember)\s+', r'\1, ', text)
    text = re.sub(r'^(Correct|Good job|Well done)\.$', r'\1!', text, flags=re.I)
    text = re.sub(r'^Try again\.', 'Try again...', text, flags=re.I)
    # Misaki's supported stress markup gently emphasizes the lesson vocabulary.
    text = re.sub(r'\b(tens|ones|exchange|regroup|subtract)\b', r'[\1](+1)', text, flags=re.I)
    if text and text[-1] not in '.!?\u2026':
        text += '.'
    return text


def shorten_silent_pauses(samples, numpy):
    """Keep breathing room without stretching gaps or changing spoken samples."""
    samples = numpy.asarray(samples, dtype=numpy.float32).reshape(-1)
    step = SAMPLE_RATE // 50
    quiet = [numpy.sqrt(numpy.mean(samples[i:i + step] ** 2)) < .0032
             for i in range(0, len(samples), step)]
    cuts = []
    start = None
    for i, silent in enumerate(quiet + [False]):
        if silent and start is None:
            start = i
        if not silent and start is not None:
            a, b = start * step, min(i * step, len(samples))
            start = None
            edge = a == 0 or b == len(samples)
            if b - a <= SAMPLE_RATE * (.20 if edge else .75):
                continue
            keep = int(SAMPLE_RATE * (.10 if edge else .35))
            cuts.append((a if a == 0 else a + (keep if b == len(samples) else keep // 2),
                         b if b == len(samples) else b - (keep if a == 0 else keep // 2)))
    if not cuts:
        return samples
    chunks, position = [], 0
    for a, b in cuts:
        chunks.append(samples[position:a])
        position = b
    chunks.append(samples[position:])
    return numpy.concatenate(chunks)


def encode_mp3(samples, numpy, lameenc):
    """Encode native 24 kHz mono samples locally, without an FFmpeg process."""
    samples = numpy.asarray(samples, dtype=numpy.float32).reshape(-1)
    if not samples.size or not numpy.isfinite(samples).all():
        raise RuntimeError('Kokoro returned empty or invalid audio.')
    samples = shorten_silent_pauses(samples, numpy)
    pcm = (numpy.clip(samples, -1, 1) * 32767).astype('<i2').tobytes()
    encoder = lameenc.Encoder()
    encoder.set_bit_rate(128)
    encoder.set_in_sample_rate(SAMPLE_RATE)
    encoder.set_channels(1)
    encoder.set_quality(2)
    encoder.silence()
    data = bytes(encoder.encode(pcm)) + bytes(encoder.flush())
    if not data:
        raise RuntimeError('MP3 encoding returned no audio.')
    return data


class LocalTeacherSynthesizer:
    """Own a single Kokoro model and cached voice for the entire batch."""

    def __init__(self, speed=DEFAULT_SPEED, device='cpu'):
        try:
            import numpy
            import lameenc
            import torch
            from kokoro import KPipeline
        except ImportError as error:
            raise RuntimeError(
                'Missing local audio dependencies. Run the Windows setup in '
                'README.md: python -m pip install -r requirements.txt'
            ) from error
        self.numpy, self.lameenc, self.torch = numpy, lameenc, torch
        self.speed = speed
        self.pipeline = KPipeline(
            lang_code='a', repo_id=MODEL, device=None if device == 'auto' else device,
        )
        self.voice = self.pipeline.load_voice(VOICE)

    def generate(self, job):
        text = expressive_text(job['text'])
        chunks = []
        with self.torch.inference_mode():
            for _, _, audio in self.pipeline(
                text, voice=self.voice, speed=self.speed, split_pattern=None,
            ):
                if audio is None:
                    raise RuntimeError(f'Kokoro returned no speech for {job["path"]}.')
                if hasattr(audio, 'detach'):
                    audio = audio.detach().cpu().numpy()
                samples = self.numpy.asarray(audio, dtype=self.numpy.float32).reshape(-1)
                if not samples.size or not self.numpy.isfinite(samples).all():
                    raise RuntimeError(f'Kokoro returned invalid speech for {job["path"]}.')
                if chunks:
                    chunks.append(self.numpy.zeros(int(SAMPLE_RATE * .12), dtype=self.numpy.float32))
                chunks.append(samples)
        if not chunks:
            raise RuntimeError(f'Kokoro returned no speech for {job["path"]}.')
        # Explicit silence survives the app's sequential MP3 playback.
        # Questions get a little more thinking space; no spoken pause labels.
        tail_seconds = .10
        padded = self.numpy.concatenate([
            self.numpy.zeros(int(SAMPLE_RATE * .06), dtype=self.numpy.float32),
            *chunks,
            self.numpy.zeros(int(SAMPLE_RATE * tail_seconds), dtype=self.numpy.float32),
        ])
        return encode_mp3(padded, self.numpy, self.lameenc)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run', action='store_true', help='Refresh index and report jobs; no synthesis or model downloads.')
    parser.add_argument('--session', choices=[f'session{i}' for i in range(1, 9)])
    parser.add_argument('--overwrite', action='store_true', help='Explicitly replace existing clips; default is to skip them.')
    parser.add_argument('--guide-only', action='store_true', help='Select guide dialogue, questions, and corrective explanations only.')
    parser.add_argument('--refresh-from-index', type=Path,
                        help='Regenerate only paths whose script differs from this previous narration index.')
    parser.add_argument('--speed', type=float, default=DEFAULT_SPEED, help='Speech speed, default 0.88 (gentle teacher pace).')
    parser.add_argument('--device', choices=['cpu', 'cuda', 'auto'], default='cpu')
    args = parser.parse_args()
    if not .5 <= args.speed <= 1.5:
        parser.error('--speed must be between 0.5 and 1.5.')
    entries = dialogues()
    index, jobs = plan(entries)
    audio_root = ROOT / 'assets/audio'
    audio_root.mkdir(parents=True, exist_ok=True)
    for number in range(1, 9):
        folder = audio_root / f'session{number}'
        folder.mkdir(exist_ok=True)
        (folder / '.gitkeep').touch()
    (audio_root / 'narration_index.json').write_text(json.dumps(index, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    selected = [job for job in jobs if not args.session or job['session'] == args.session]
    if args.guide_only:
        authored = [entry for entry in entries if re.fullmatch(
            r'(?:authored_)?(?:learn_\d+|explore_\d+|simulate_instruction|play_instruction|(?:simulate|play)_\d+(?:_explanation)?)', entry['name'])]
        guide_paths = {path for entry in authored for path in index.get(normalize(entry['text']), [])}
        selected = [job for job in selected if job['path'] in guide_paths]
    baseline = {}
    if args.refresh_from_index:
        previous = json.loads(args.refresh_from_index.read_text(encoding='utf-8-sig'))
        for text, paths in previous.items():
            for path in paths:
                if path not in baseline or len(text) < len(baseline[path]):
                    baseline[path] = text
    def script_key(text):
        return speech_text(text).replace('\u201c', '"').replace('\u201d', '"')
    receipt_path = ROOT / 'tools/teacher_audio_receipts.json'
    receipts = json.loads(receipt_path.read_text('utf-8')) if receipt_path.is_file() else {}
    def refreshed(job):
        receipt = receipts.get(job['path'], {})
        destination = ROOT / 'assets' / job['path']
        return (receipt.get('text') == job['text'] and destination.is_file()
                and receipt.get('sha256') == hashlib.sha256(destination.read_bytes()).hexdigest())
    pending = [job for job in selected if args.overwrite
               or not (ROOT / 'assets' / job['path']).is_file()
               or args.refresh_from_index and script_key(baseline.get(job['path'], '')) != script_key(job['text']) and not refreshed(job)]
    print(f'{len(selected)} short MP3 clips planned; model={MODEL}, voice={VOICE}, speed={args.speed}.')
    print(f'{len(pending)} to generate; {len(selected) - len(pending)} existing files skipped.')
    if args.dry_run:
        print('Dry run complete. No model loaded, no downloads, and no audio generated.')
        return 0
    if not pending:
        print('All selected clips already exist. No model loaded.')
        return 0
    print('Loading local Kokoro once. First use may download free model and language files.')
    synthesizer = LocalTeacherSynthesizer(speed=args.speed, device=args.device)
    receipt_path.parent.mkdir(parents=True, exist_ok=True)
    for position, job in enumerate(pending, 1):
        destination = ROOT / 'assets' / job['path']
        print(f'[{position}/{len(pending)}] {job["path"]}')
        data = synthesizer.generate(job)
        temporary = destination.with_suffix('.mp3.part')
        try:
            temporary.write_bytes(data)
            temporary.replace(destination)
            receipts[job['path']] = {
                'text': job['text'], 'spoken_text': speech_text(job['text']),
                'sha256': hashlib.sha256(data).hexdigest(),
                'model': MODEL, 'voice': VOICE, 'speed': args.speed,
            }
            receipt_path.write_text(json.dumps(receipts, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        finally:
            temporary.unlink(missing_ok=True)
    print('Generation complete. Listen to the clips before shipping the app.')
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except (ImportError, OSError, ValueError, RuntimeError) as error:
        print(f'Generation stopped: {error}', file=sys.stderr)
        sys.exit(1)
