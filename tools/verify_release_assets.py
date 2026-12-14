"""Check that a release APK contains the declared assets, byte for byte.

Usage: py tools/verify_release_assets.py path/to/app.apk
"""
import argparse
from collections import defaultdict
import hashlib
import json
from pathlib import Path
import re
import zipfile

ROOT = Path(__file__).resolve().parents[1]


def inspect_apk(path):
    entries = re.findall(r'^    - (assets/.*)$',
                         (ROOT / 'pubspec.yaml').read_text(encoding='utf-8'), re.M)
    expected = set()
    for entry in entries:
        source = ROOT / entry
        if source.is_dir():
            expected.update(p.relative_to(ROOT).as_posix()
                            for p in source.iterdir() if p.is_file())
        else:
            expected.add(entry)
    totals = defaultdict(int)
    with zipfile.ZipFile(path) as apk:
        names = set(apk.namelist())
        game_prefix = 'assets/flutter_assets/assets/audio/game/'
        expected_game = {'assets/flutter_assets/' + name for name in expected
                         if name.startswith('assets/audio/game/')}
        actual_game = {name for name in names
                       if name.startswith(game_prefix) and not name.endswith('/')}
        if actual_game != expected_game:
            raise ValueError('Packaged game audio includes missing or obsolete files')
        checked = 0
        for entry in sorted(expected):
            packaged = 'assets/flutter_assets/' + entry
            if packaged not in names:
                raise ValueError(f'Missing packaged asset: {entry}')
            source_hash = hashlib.sha256((ROOT / entry).read_bytes()).digest()
            apk_hash = hashlib.sha256(apk.read(packaged)).digest()
            if source_hash != apk_hash:
                raise ValueError(f'Asset differs from source: {entry}')
            checked += 1
        if any(n.endswith('.zip') for n in names):
            raise ValueError('A development ZIP is still bundled')
        for info in apk.infolist():
            if info.filename.startswith('assets/flutter_assets/assets/images/'):
                totals['images'] += info.compress_size
            elif info.filename.startswith('assets/flutter_assets/assets/audio/game/'):
                totals['game_audio'] += info.compress_size
            elif info.filename.startswith('assets/flutter_assets/assets/audio/'):
                totals['narration'] += info.compress_size
            elif info.filename.startswith('lib/'):
                totals['native_libraries'] += info.compress_size
        abis = sorted({n.split('/')[1] for n in names if n.startswith('lib/')})
    return {'apk': str(path), 'bytes': path.stat().st_size,
            'decimal_mb': round(path.stat().st_size / 1e6, 2),
            'verified_source_assets': checked, 'architectures': abis,
            'content_bytes': dict(totals)}


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('apk', type=Path)
    args = parser.parse_args()
    print(json.dumps(inspect_apk(args.apk), indent=2))
