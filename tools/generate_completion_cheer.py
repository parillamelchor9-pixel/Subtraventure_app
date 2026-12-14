"""Create an original synthetic group cheer with the local Kokoro voice setup.

Run with .venv-audio/Scripts/python.exe tools/generate_completion_cheer.py.
Each voice is synthesized separately, then mixed into one bundled MP3.
"""
from pathlib import Path

from generate_teacher_audio import LocalTeacherSynthesizer, SAMPLE_RATE, encode_mp3

# Different voices, modest pitch lifts and staggered entrances create a group,
# rather than a doubled copy of one speaker. Slower synthesis compensates for
# resampling, keeping the children's words clear instead of rushing the phrase.
VOICES = [
    ('af_bella', 2.5, .92, 0.000, 1.00),
    ('af_sky', 3.0, .94, 0.032, .82),
    ('af_heart', 4.0, .91, 0.065, .76),
    ('am_puck', 6.0, .86, 0.090, .68),
]


def voice_segment(synthesizer, text, voice, semitones, speed):
    np = synthesizer.numpy
    chunks = []
    with synthesizer.torch.inference_mode():
        for _, _, audio in synthesizer.pipeline(
            text, voice=voice, speed=speed, split_pattern=None,
        ):
            if audio is None:
                raise RuntimeError('The celebration voice returned no audio.')
            chunks.append(audio.detach().cpu().numpy().reshape(-1))
    samples = np.concatenate(chunks)
    ratio = 2 ** (semitones / 12)
    samples = np.interp(np.arange(0, len(samples) - 1, ratio),
                        np.arange(len(samples)), samples).astype(np.float32)
    peak = float(np.max(np.abs(samples)))
    if not np.isfinite(samples).all() or peak <= 0:
        raise RuntimeError('The celebration voice contains invalid samples.')
    # Remove leading model silence so each chorus entrance can be intentional.
    audible = np.flatnonzero(np.abs(samples) > peak * .025)
    samples = samples[max(0, audible[0] - 240):min(len(samples), audible[-1] + 600)]
    samples *= .8 / peak
    fade = min(int(SAMPLE_RATE * .008), len(samples) // 2)
    samples[:fade] *= np.linspace(0, 1, fade)
    samples[-fade:] *= np.linspace(1, 0, fade)
    return samples


def main():
    target = Path(__file__).resolve().parents[1] / 'assets/audio/game/session_cheer_group.mp3'
    synthesizer = LocalTeacherSynthesizer()
    np = synthesizer.numpy
    takes = []
    for name, semitones, speed, delay, gain in VOICES:
        voice = synthesizer.pipeline.load_voice(name)
        cheer = voice_segment(synthesizer, 'Yehey!', voice, semitones, speed)
        praise = voice_segment(synthesizer, 'You did it!', voice, semitones, speed * 1.04)
        takes.append((cheer, praise, delay, gain))
        print(f'Recorded {name}: {len(cheer) / SAMPLE_RATE:.2f}s + {len(praise) / SAMPLE_RATE:.2f}s', flush=True)
    # Align the second phrase separately to keep the group understandable.
    praise_start = max(len(cheer) / SAMPLE_RATE + delay for cheer, _, delay, _ in takes) + .10
    duration = praise_start + max(len(praise) / SAMPLE_RATE + delay for _, praise, delay, _ in takes) + .20
    mix = np.zeros(int(duration * SAMPLE_RATE), dtype=np.float32)
    for cheer, praise, delay, gain in takes:
        for samples, start in [(cheer, .03 + delay), (praise, praise_start + delay)]:
            at = int(start * SAMPLE_RATE)
            mix[at:at + len(samples)] += samples[:len(mix) - at] * gain
    # Preserve headroom and gently soften group peaks without hard clipping.
    mix = np.tanh(mix * .85)
    mix *= .88 / np.max(np.abs(mix))
    assert np.isfinite(mix).all() and np.max(np.abs(mix)) < .9
    target.write_bytes(encode_mp3(mix, np, synthesizer.lameenc))
    print(f'Group duration: {len(mix) / SAMPLE_RATE:.2f}s; peak: {np.max(np.abs(mix)):.2f}')
    print(f'Generated {target.name}: {target.stat().st_size} bytes')


if __name__ == '__main__':
    main()
