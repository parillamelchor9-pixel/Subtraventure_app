"""Losslessly optimize the registered PNGs and exclude redundant bundle files.

Original PNGs are backed up under .codex_tmp/asset_size_originals. Pixel data,
dimensions, transparency, and color-management chunks must match before a
smaller encoding is accepted. No resizing, quantization, or audio encoding.

After adding images to an existing source folder, run with --manifest-only to
refresh pubspec.yaml. New source folders belong in asset_bundle_sources.json.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import io
import json
from pathlib import Path
import re
import shutil
import struct

from PIL import Image, PngImagePlugin

ROOT = Path(__file__).resolve().parents[1]
BACKUP = ROOT / '.codex_tmp/asset_size_originals'
SOURCE_LIST = ROOT / 'tools/asset_bundle_sources.json'
REPORT = ROOT / '.codex_tmp/asset_size_report.json'
SHARED_TEACHERS = 'assets/images/shared/teacher_talking_frames/'
BACKGROUND = 'assets/images/build&regroup/background_for_build&regroup.png'


def color_chunks(data):
    result = {}
    offset = 8
    while offset + 12 <= len(data):
        count = struct.unpack('>I', data[offset:offset + 4])[0]
        tag = data[offset + 4:offset + 8]
        if tag in (b'cHRM', b'gAMA', b'sRGB', b'iCCP', b'sBIT'):
            result[tag] = data[offset + 8:offset + 8 + count]
        offset += 12 + count
    return result


def optimize_png(path):
    before = path.read_bytes()
    image = Image.open(io.BytesIO(before))
    image.load()
    metadata = PngImagePlugin.PngInfo()
    for tag, data in color_chunks(before).items():
        if tag != b'iCCP':
            metadata.add(tag, data)
    output = io.BytesIO()
    image.save(output, format='PNG', optimize=True, compress_level=9,
               pnginfo=metadata, icc_profile=image.info.get('icc_profile'),
               **({'transparency': image.info['transparency']}
                  if 'transparency' in image.info else {}))
    after = output.getvalue()
    if len(after) >= len(before):
        return {'path': path.relative_to(ROOT).as_posix(), 'saved': 0}
    decoded = Image.open(io.BytesIO(after))
    decoded.load()
    original_colors = color_chunks(before)
    encoded_colors = color_chunks(after)
    # iCCP contains compressed profile data: compare the actual profile below.
    original_colors.pop(b'iCCP', None)
    encoded_colors.pop(b'iCCP', None)
    assert image.size == decoded.size
    assert image.convert('RGBA').tobytes() == decoded.convert('RGBA').tobytes()
    assert image.info.get('icc_profile') == decoded.info.get('icc_profile')
    assert original_colors == encoded_colors
    backup = BACKUP / path.relative_to(ROOT)
    if not backup.exists():
        backup.parent.mkdir(parents=True, exist_ok=True)
        backup.write_bytes(before)
    path.write_bytes(after)
    return {'path': path.relative_to(ROOT).as_posix(),
            'before': len(before), 'after': len(after),
            'saved': len(before) - len(after), 'pixels_identical': True}


def rewrite_sources():
    shared = ROOT / SHARED_TEACHERS
    shared.mkdir(parents=True, exist_ok=True)
    for path in (ROOT / 'assets/images/story_solver/teacher_talking_frames').glob('*.png'):
        target = shared / path.name
        if not target.exists():
            shutil.copy2(path, target)
    replacements = {
        '${widget.assetRoot}teacher_talking_frames/': SHARED_TEACHERS,
        '${_assets}status/teacher_talking_frames/': SHARED_TEACHERS,
        '${session4Assets}teacher_talking_frames/': SHARED_TEACHERS,
        '${_root}teacher_talking_frames/': SHARED_TEACHERS,
        '${session4Assets}background_for_build&regroup2.png': BACKGROUND,
        '${practiceAssets}background_for_build&regroup.png': BACKGROUND,
        '${_assets}background_for_build&regroup.png': BACKGROUND,
        '${_assets}quick_subtract_bg.png': BACKGROUND,
        'assets/images/practice_zone1/background_for_build&regroup.png': BACKGROUND,
        '${_root}background_achievement.png':
            'assets/images/place_value/backgrounds/place_value_background.png',
    }
    for path in list((ROOT / 'lib').rglob('*.dart')) + [ROOT / 'test/build_and_regroup_ii_test.dart']:
        original = path.read_text(encoding='utf-8')
        updated = original
        for old, new in replacements.items():
            updated = updated.replace(old, new)
        if updated != original:
            path.write_text(updated, encoding='utf-8')


def build_manifest():
    pubspec = ROOT / 'pubspec.yaml'
    source = pubspec.read_text(encoding='utf-8')
    block = re.search(r'(?m)^  assets:\n((?:    - .*\n)+)', source)
    assert block, 'Cannot find asset declarations'
    if not SOURCE_LIST.exists():
        SOURCE_LIST.write_text(json.dumps(
            list(dict.fromkeys(re.findall(r'^    - (.*)$', block[1], re.M))),
            indent=2) + '\n', encoding='utf-8')
    original = json.loads(SOURCE_LIST.read_text(encoding='utf-8'))
    excluded = {
        'assets/images/main_screen/expected_output.png',
        'assets/images/map_screen/background.svg',
        'assets/images/achievement_screen/background_achievement.png',
        'assets/images/build_regroup2/background_for_build&regroup2.png',
        'assets/images/practice_zone1/background_for_build&regroup.png',
        'assets/images/practice_zone2/background_for_build&regroup.png',
        'assets/images/quick_subtract/quick_subtract_bg.png',
        'assets/images/story_solver/play_UI/challenge5_pencil_animated/animation_frames/frame_03.png',
    }
    repeated_frames = {
        'play_UI/challenge1_animated/frames': ([7, 8, 9, 10], 3),
        'play_UI/challenge2_animated/library_challenge_loop_frames': ([5, 6], 2),
        'play_UI/challenge4_animated/frames': ([7, 8, 9, 10], 3),
        'play_UI/challenge5_pencil_animated/animation_frames': ([6], 2),
        'simulate_UI/animated_for_question4/sticker_giveaway_loop_frames': ([5, 6], 2),
        'simulate_UI/animated_for_question5': ([7, 8, 9, 10], 3),
    }
    for folder, (numbers, digits) in repeated_frames.items():
        for number in numbers:
            excluded.add(f'assets/images/story_solver/{folder}/frame_{number:0{digits}d}.png')
    for color in ('gray', 'yellow'):
        for number in (2, 3):
            excluded.add('assets/images/subtraventure_question_result_assets/'
                         f'subtraventure_question_result_assets/{color}_star_{number}.png')
    paths = []
    for entry in original + [SHARED_TEACHERS]:
        if entry == 'assets/audio/game/':
            paths.extend('assets/audio/game/' + name for name in
                         ['main_theme.mp3', 'map_theme.mp3', 'tap.wav', 'yehey-kids.mp3'])
            continue
        if entry == 'assets/fonts/Fredoka-OFL.txt':
            paths.append(entry)
            continue
        if entry.startswith('assets/audio/'):
            paths.append(entry)
            continue
        if 'teacher_talking_frames/' in entry and entry != SHARED_TEACHERS:
            continue
        path = ROOT / entry
        candidates = sorted(path.iterdir()) if path.is_dir() else [path]
        for candidate in candidates:
            name = candidate.relative_to(ROOT).as_posix()
            if candidate.is_file() and candidate.suffix.lower() in {'.png', '.svg', '.vec', '.jpg', '.jpeg', '.webp'} and name not in excluded:
                paths.append(name)
    paths = list(dict.fromkeys(paths))
    new_block = ''.join(f'    - {path}\n' for path in paths)
    pubspec.write_text(source[:block.start(1)] + new_block + source[block.end(1):], encoding='utf-8')
    return paths


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--manifest-only', action='store_true')
    args = parser.parse_args()
    rewrite_sources()
    paths = build_manifest()
    if args.manifest_only:
        print(f'Updated bundle: {len(paths)} entries; originals retained on disk.')
        return
    pngs = [ROOT / path for path in paths if path.endswith('.png')]
    print(f'Optimizing {len(pngs)} PNGs without changing pixels...', flush=True)
    with ThreadPoolExecutor(max_workers=3) as pool:
        results = list(pool.map(optimize_png, pngs))
    report = {'files': results, 'saved_bytes': sum(item['saved'] for item in results),
              'verified_changed_files': sum(item['saved'] > 0 for item in results)}
    REPORT.parent.mkdir(exist_ok=True)
    REPORT.write_text(json.dumps(report, indent=2), encoding='utf-8')
    print(f"Saved {report['saved_bytes'] / 1e6:.2f} MB by lossless PNG encoding; "
          f"verified {report['verified_changed_files']} pixel-identical images.", flush=True)


if __name__ == '__main__':
    main()
