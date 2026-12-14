"""Read the DOCX as reference data and compare it with exported lesson text."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import zipfile
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[1]
NS = {'w': 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'}


def normalize(text):
    for bad, good in [('\u00e2\u02c6\u2019', '\u2212'), ('\u00e2\u2013\u00a1', '\u25a1'),
                      ('\u201c', '"'), ('\u201d', '"'), ('\u2019', "'")]:
        text = text.replace(bad, good)
    return re.sub(r'\s+', ' ', text).strip()


def read_guide(path):
    with zipfile.ZipFile(path) as archive:
        root = ElementTree.fromstring(archive.read('word/document.xml'))
    lines = [''.join(node.itertext()).strip() for node in root.findall('.//w:p', NS)]
    sessions, current, step = [], None, None
    for line in lines:
        if re.match(r'SESSION \d+:', line):
            current = {'session': len(sessions) + 1, 'title': line.split(':', 1)[1].strip(),
                       'learn': [], 'explore': [], 'simulate': [], 'play': [],
                       'questions': {'simulate': [], 'play': []}}
            sessions.append(current)
        elif current is not None:
            match = re.match(r'Step ([1-4])', line)
            if match:
                step = ['learn', 'explore', 'simulate', 'play'][int(match[1]) - 1]
            elif line.startswith('\u201c') and line.endswith('\u201d'):
                current[step].append(line[1:-1])
            elif 'Expected answer:' in line and step in ('simulate', 'play'):
                prompt, answer = line.split('Expected answer:', 1)
                current['questions'][step].append({'prompt': prompt.strip(), 'answer': answer.strip()})
    if len(sessions) != 8 or any(not s[k] for s in sessions for k in ('learn', 'explore', 'simulate', 'play')):
        raise ValueError('Expected eight complete sessions in the guide.')
    # Document typos must not teach mathematically incorrect answers.
    corrections = []
    for session in sessions:
        for stage in ('simulate', 'play'):
            for q in session['questions'][stage]:
                if session['session'] == 5 and q['prompt'].startswith('Does 48') and q['answer'].startswith('Yes;'):
                    corrections.append({'session': 5, 'prompt': q['prompt'], 'paper': q['answer'], 'corrected': 'No; answer 42', 'reason': '8 ones are enough to subtract 6 ones.'})
                    q['answer'] = 'No; answer 42'
                if q['answer'] == '23  ss':
                    corrections.append({'session': session['session'], 'prompt': q['prompt'], 'paper': q['answer'], 'corrected': '23', 'reason': 'Stray letters after the numeric answer.'})
                    q['answer'] = '23'
    return sessions, corrections


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('document', type=Path)
    args = parser.parse_args()
    sessions, corrections = read_guide(args.document)
    app = json.loads((ROOT / 'build/guide_review/app_lessons.json').read_text('utf-8'))
    audio_index = json.loads((ROOT / 'assets/audio/narration_index.json').read_text('utf-8'))
    lookup = {normalize(k): v for k, v in audio_index.items()}
    differences, unavailable = [], []
    for guide, lesson in zip(sessions, app):
        for stage in ('learn', 'explore', 'simulate', 'play'):
            expected = guide[stage]
            actual = lesson[stage] if isinstance(lesson[stage], list) else [lesson[stage]]
            if list(map(normalize, expected)) != list(map(normalize, actual)):
                differences.append({'session': guide['session'], 'stage': stage, 'guide': expected, 'app': actual})
            for dialogue in expected:
                clips = lookup.get(normalize(dialogue))
                if not clips or any(not (ROOT / 'assets' / clip).is_file() for clip in clips):
                    unavailable.append({'session': guide['session'], 'stage': stage, 'text': dialogue})
        for stage in ('simulate', 'play'):
            expected = [{k: normalize(v) for k, v in q.items()} for q in guide['questions'][stage]]
            actual = [{k: normalize(v) for k, v in q.items()} for q in lesson['questions'][stage]]
            if expected != actual:
                differences.append({'session': guide['session'], 'stage': f'{stage}_questions', 'guide': expected, 'app': actual})
    report = {'source': args.document.name, 'sha256': hashlib.sha256(args.document.read_bytes()).hexdigest(),
              'document_corrections': corrections, 'differences': differences,
              'missing_audio_mappings': unavailable, 'sessions': sessions}
    destination = ROOT / 'build/guide_review/guide_audit.json'
    destination.write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(f'{len(sessions)} sessions reviewed; {len(differences)} content differences; {len(unavailable)} missing full-dialogue audio mappings.')
    for item in differences:
        print(f'Session {item["session"]}: {item["stage"]}')
    print(f'{len(corrections)} document answer-key typos corrected in the audit reference.')
    return bool(differences or unavailable)


if __name__ == '__main__':
    raise SystemExit(main())
