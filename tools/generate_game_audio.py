"""Compose original SubtraVenture music and effects locally (numpy + lameenc).

No downloaded recordings or runtime audio generation. The menu uses a cheerful
mallet melody; the map uses a separate, calmer flute melody in a different key.
Musical tails wrap around the loop boundary instead of ending in silence.
"""
from pathlib import Path
import json
import wave

import lameenc
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/audio/game'
RATE = 44100
RNG = np.random.default_rng(84)


def frequency(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def tone(midi, seconds, kind='mallet'):
    t = np.arange(round(seconds * RATE)) / RATE
    f = frequency(midi)
    attack = 1 - np.exp(-t / .008)
    release = np.minimum(1, np.maximum(0, (seconds - t) / .045))
    if kind == 'pad':
        signal = (np.sin(2 * np.pi * f * t) +
                  .16 * np.sin(2 * np.pi * f * 2 * t))
        envelope = np.sin(np.pi * t / seconds) ** 1.5
    elif kind == 'bass':
        signal = np.sin(2 * np.pi * f * t) + .12 * np.sin(4 * np.pi * f * t)
        envelope = attack * np.exp(-t / .3) * release
    elif kind == 'pluck':
        signal = sum((.42 ** (h - 1)) * np.sin(2 * np.pi * f * h * t)
                     for h in range(1, 5))
        envelope = attack * np.exp(-t / .22) * release
    elif kind == 'flute':
        phase = 2 * np.pi * f * t + f * .003 / 4 * np.sin(2 * np.pi * 4 * t)
        signal = np.sin(phase) + .10 * np.sin(phase * 2)
        envelope = (1 - np.exp(-t / .045)) * np.minimum(1, (seconds - t) / .13)
    else:
        signal = (np.sin(2 * np.pi * f * t) * np.exp(-t / .34) +
                  .20 * np.sin(2 * np.pi * f * 3 * t) * np.exp(-t / .10) +
                  .035 * np.sin(2 * np.pi * f * 5 * t) * np.exp(-t / .045))
        envelope = attack * release
    return signal * envelope


def add(track, sound, start, gain, pan=0, wrap=False):
    offset = round(start * RATE)
    stereo = np.column_stack((sound * np.sqrt((1 - pan) / 2),
                              sound * np.sqrt((1 + pan) / 2))) * gain
    if wrap:
        np.add.at(track, (np.arange(len(sound)) + offset) % len(track), stereo)
    else:
        count = min(len(sound), len(track) - offset)
        if count > 0:
            track[offset:offset + count] += stereo[:count]


def pcm(signal, peak):
    signal = signal / max(np.max(np.abs(signal)), .001) * peak
    return np.rint(signal * 32767).astype('<i2')


def effect(name, notes, seconds):
    signal = np.zeros((round(seconds * RATE), 2))
    for midi, start, length, gain in notes:
        add(signal, tone(midi, length), start, gain)
    data = pcm(signal.mean(axis=1), .56)
    with wave.open(str(OUT / f'{name}.wav'), 'wb') as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(data.tobytes())


def compose(name, bpm, bars, shift, kind):
    OUT.mkdir(parents=True, exist_ok=True)
    beat = 60 / bpm
    music = np.zeros((round(bars * 4 * beat * RATE), 2))
    chords = [(48, 52, 55), (45, 48, 52), (41, 45, 48), (43, 47, 50),
              (40, 43, 47), (45, 48, 52), (38, 41, 45), (43, 47, 50)]
    melodies = [
        [(76, .5), (79, .5), (76, 1), (74, .5), (72, .5), (76, 1)],
        [(76, .5), (81, .5), (79, .5), (76, .5), (72, 1), (None, 1)],
        [(77, 1), (81, .5), (79, .5), (76, 1), (72, 1)],
        [(74, .5), (79, .5), (81, .5), (79, .5), (74, 1), (71, 1)],
        [(76, 1), (79, .5), (76, .5), (74, 1), (71, 1)],
        [(72, .5), (76, .5), (81, 1), (79, .5), (76, .5), (72, 1)],
        [(74, 1), (77, .5), (81, .5), (77, 1), (76, 1)],
        [(74, .5), (79, .5), (71, 1), (74, .5), (79, .5), (74, 1)],
    ]
    if kind == 'flute':
        melodies = [
            [(72, 1.5), (76, .5), (79, 1), (76, 1)],
            [(76, 1), (72, .5), (69, .5), (72, 1), (None, 1)],
            [(77, 1.5), (76, .5), (72, 1), (69, 1)],
            [(74, 1), (71, 1), (67, 1), (None, 1)],
            [(71, 1.5), (74, .5), (76, 1), (71, 1)],
            [(69, 1), (72, .5), (76, .5), (74, 1), (72, 1)],
            [(69, .5), (74, 1.5), (77, .5), (76, .5), (74, 1)],
            [(71, 1), (74, 1), (67, 1.5), (None, .5)],
        ]
    for bar in range(bars):
        start = bar * 4 * beat
        chord = tuple(note + shift for note in chords[bar % len(chords)])
        for index, note in enumerate(chord):
            add(music, tone(note + 12, 4.3 * beat, 'pad'), start, .085,
                [-.5, 0, .5][index], wrap=True)
        for pulse in range(8):
            add(music, tone(chord[[0, 1, 2, 1, 0, 2, 1, 2][pulse]] + 12,
                            .65, 'pluck'), start + pulse * .5 * beat,
                (.105 if pulse % 2 == 0 else .075) * (.7 if kind == 'flute' else 1), -.32, wrap=True)
        for pulse in (0, 2):
            add(music, tone(chord[0] - 12, .7, 'bass'), start + pulse * beat,
                .22, .05, wrap=True)
        time = start
        for note, duration in melodies[bar % len(melodies)]:
            if note is not None:
                lead = note + shift - (12 if kind == 'flute' else 0)
                add(music, tone(lead, max(.55, duration * beat + .16), kind), time,
                    .16 if kind == 'flute' else .19, .25, wrap=True)
            time += duration * beat
        for pulse in range(8):
            noise = RNG.normal(0, 1, round(.05 * RATE))
            noise = np.convolve(noise, np.ones(5) / 5, mode='same')
            noise *= np.sin(np.linspace(0, np.pi, len(noise))) ** 2
            add(music, noise, start + (pulse + .5) * .5 * beat,
                .004 if kind == 'flute' else .008, .4, wrap=True)
    data = pcm(music, .68)
    encoder = lameenc.Encoder()
    encoder.set_bit_rate(128)
    encoder.set_in_sample_rate(RATE)
    encoder.set_channels(2)
    encoder.set_quality(2)
    (OUT / name).write_bytes(encoder.encode(data.tobytes()) + encoder.flush())
    return bars * 4 * beat


def main():
    durations = {
        'main_theme.mp3': compose('main_theme.mp3', 108, 8, 0, 'mallet'),
        'map_theme.mp3': compose('map_theme.mp3', 88, 12, 7, 'flute'),
    }
    effect('tap', [(79, 0, .09, 1)], .10)
    report = {'composition': 'Original SubtraVenture menu and map themes',
              'music_seconds': durations,
              'files': {name: (OUT / name).stat().st_size
                        for name in ['main_theme.mp3', 'map_theme.mp3', 'tap.wav']}}
    (ROOT / '.codex_tmp').mkdir(exist_ok=True)
    (ROOT / '.codex_tmp/game_audio_report.json').write_text(json.dumps(report, indent=2))
    print(json.dumps(report, indent=2))


if __name__ == '__main__':
    main()
