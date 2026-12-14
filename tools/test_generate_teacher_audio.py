"""Local generator checks. No model downloads, speech services, or API keys."""
from contextlib import nullcontext
import importlib.util
import io
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
from types import SimpleNamespace
import unittest
from unittest.mock import MagicMock, patch

import generate_teacher_audio as audio


class GeneratorTests(unittest.TestCase):
    def test_catalog_preserves_short_clip_paths_and_session4_examples(self):
        index, jobs = audio.plan(audio.dialogues())
        self.assertTrue(index)
        self.assertTrue(all(len(job['text']) <= 1200 for job in jobs))
        paths = {job['path'] for job in jobs}
        self.assertEqual(len(paths), len(jobs))
        for name in ['learn_intro', 'learn_example_52_27', 'learn_example_64_28',
                     'explore_intro', 'simulate_instruction', 'correct_feedback',
                     'incorrect_hint', 'play_instruction', 'completion']:
            self.assertIn(f'audio/session4/{name}.mp3', paths)
        self.assertTrue(all(path in paths for group in index.values() for path in group))

    def test_math_is_spoken_clearly_even_in_legacy_encoded_dialogue(self):
        minus = '\u2212'
        for _ in range(3):
            self.assertEqual(audio.speech_text(f'52 {minus} 27 = 25.'), '52 minus 27 equals 25.')
            minus = minus.encode('utf-8').decode('cp1252')
        self.assertEqual(audio.speech_text('3 / 15. 2 + 10 = 12.'), '3 out of 15. 2 plus 10 equals 12.')

    def test_prosody_preserves_words_math_and_questions(self):
        self.assertEqual(audio.expressive_text('Correct.'), 'Correct!')
        self.assertEqual(audio.expressive_text('Try again.'), 'Try again...')
        self.assertEqual(audio.expressive_text('Now exchange one ten.'), 'Now, [exchange](+1) one ten.')
        question = 'How many ones are in one ten?'
        expressive = audio.expressive_text(question)
        self.assertTrue(expressive.endswith('?'))
        self.assertEqual(expressive.replace('[ones](+1)', 'ones'), question)
        self.assertIn('52 minus 27 equals 25', audio.expressive_text('52 \u2212 27 = 25'))

    def run_main(self, root, entries, arguments):
        with patch.object(audio, 'ROOT', Path(root)), patch.object(audio, 'dialogues', return_value=entries), patch.object(sys, 'argv', ['generator', *arguments]), patch('sys.stdout', new_callable=io.StringIO):
            return audio.main()

    def test_dry_run_never_initializes_model(self):
        with TemporaryDirectory() as folder, patch.object(audio, 'LocalTeacherSynthesizer') as engine:
            entries = [{'session': 'session4', 'name': 'test', 'text': 'Hello! Look at the ones.'}]
            self.assertEqual(self.run_main(folder, entries, ['--dry-run']), 0)
            engine.assert_not_called()
            self.assertTrue((Path(folder) / 'assets/audio/narration_index.json').is_file())
            self.assertFalse(list(Path(folder).rglob('*.mp3')))

    def test_batch_loads_model_once_skips_existing_files_and_needs_no_key(self):
        entries = [{'session': 'session4', 'name': 'test', 'text': 'First. Second. Third.'}]
        with TemporaryDirectory() as folder, patch.object(audio, 'LocalTeacherSynthesizer') as engine:
            destination = Path(folder) / 'assets/audio/session4/test.mp3'
            destination.parent.mkdir(parents=True)
            destination.write_bytes(b'existing-clip')
            engine.return_value.generate.return_value = b'generated-local-mp3'
            # No environment variable is needed or read by this generator.
            self.assertEqual(self.run_main(folder, entries, []), 0)
            engine.assert_called_once_with(speed=.88, device='cpu')
            self.assertEqual(engine.return_value.generate.call_count, 2)
            self.assertEqual(destination.read_bytes(), b'existing-clip')
            self.assertEqual(destination.with_name('test_02.mp3').read_bytes(), b'generated-local-mp3')
            self.assertEqual(destination.with_name('test_03.mp3').read_bytes(), b'generated-local-mp3')
            lookup = json.loads((Path(folder) / 'assets/audio/narration_index.json').read_text())
            self.assertEqual(lookup['First. Second. Third.'], [
                'audio/session4/test.mp3', 'audio/session4/test_02.mp3', 'audio/session4/test_03.mp3'])
            engine.reset_mock()
            self.assertEqual(self.run_main(folder, entries, []), 0)
            engine.assert_not_called()

    def test_session_filter_only_generates_selected_session(self):
        entries = [{'session': f'session{n}', 'name': 'test', 'text': 'Hello!'} for n in [1, 4]]
        with TemporaryDirectory() as folder, patch.object(audio, 'LocalTeacherSynthesizer') as engine:
            engine.return_value.generate.return_value = b'local-mp3'
            self.run_main(folder, entries, ['--session', 'session4'])
            engine.return_value.generate.assert_called_once()
            self.assertEqual(engine.return_value.generate.call_args.args[0]['session'], 'session4')

    def test_refresh_replaces_changed_script_but_keeps_matching_audio(self):
        entries = [{'session': 'session1', 'name': 'test', 'text': 'New words. Same words.'}]
        with TemporaryDirectory() as folder, patch.object(audio, 'LocalTeacherSynthesizer') as engine:
            root = Path(folder)
            destination = root / 'assets/audio/session1/test.mp3'
            destination.parent.mkdir(parents=True)
            destination.write_bytes(b'outdated')
            same = destination.with_name('test_02.mp3')
            same.write_bytes(b'keep')
            previous = root / 'before.json'
            previous.write_text(json.dumps({'Old words.': ['audio/session1/test.mp3'],
                                            'Same words.': ['audio/session1/test_02.mp3']}))
            engine.return_value.generate.return_value = b'corrected'
            self.run_main(folder, entries, ['--refresh-from-index', str(previous)])
            engine.return_value.generate.assert_called_once()
            self.assertEqual(destination.read_bytes(), b'corrected')
            self.assertEqual(same.read_bytes(), b'keep')
            receipt = json.loads((root / 'tools/teacher_audio_receipts.json').read_text())
            self.assertEqual(receipt['audio/session1/test.mp3']['text'], 'New words.')

    def test_overwrite_requires_explicit_option(self):
        entries = [{'session': 'session4', 'name': 'test', 'text': 'Hello!'}]
        with TemporaryDirectory() as folder, patch.object(audio, 'LocalTeacherSynthesizer') as engine:
            path = Path(folder) / 'assets/audio/session4/test.mp3'
            path.parent.mkdir(parents=True)
            path.write_bytes(b'old')
            engine.return_value.generate.return_value = b'new'
            self.run_main(folder, entries, ['--overwrite'])
            self.assertEqual(path.read_bytes(), b'new')

    def test_failed_encoding_preserves_existing_file(self):
        entries = [{'session': 'session4', 'name': 'test', 'text': 'Hello!'}]
        with TemporaryDirectory() as folder, patch.object(audio, 'LocalTeacherSynthesizer') as engine:
            path = Path(folder) / 'assets/audio/session4/test.mp3'
            path.parent.mkdir(parents=True)
            path.write_bytes(b'old')
            engine.return_value.generate.side_effect = RuntimeError('Empty audio')
            with self.assertRaises(RuntimeError):
                self.run_main(folder, entries, ['--overwrite'])
            self.assertEqual(path.read_bytes(), b'old')
            self.assertFalse(path.with_suffix('.mp3.part').exists())


@unittest.skipUnless(importlib.util.find_spec('numpy'), 'NumPy is not installed')
class LocalSynthesisTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        # Keep NumPy loaded outside temporary sys.modules patches.
        import numpy
        cls.numpy = numpy

    def test_single_pipeline_voice_af_heart_and_explicit_pauses(self):
        import numpy as np
        pipeline_factory = MagicMock()
        pipeline = pipeline_factory.return_value
        voice_pack = object()
        pipeline.load_voice.return_value = voice_pack
        pipeline.side_effect = lambda *args, **kwargs: iter([
            ('part1', 'phones', np.ones(100, dtype=np.float32) * .1),
            ('part2', 'phones', np.ones(200, dtype=np.float32) * .2),
        ])
        modules = {'kokoro': SimpleNamespace(KPipeline=pipeline_factory),
                   'torch': SimpleNamespace(inference_mode=nullcontext),
                   'lameenc': SimpleNamespace()}
        with patch.dict(sys.modules, modules), patch.object(audio, 'encode_mp3', return_value=b'mp3') as encode:
            synthesizer = audio.LocalTeacherSynthesizer()
            for text in ['Now exchange one ten.', 'How many ones remain?']:
                self.assertEqual(synthesizer.generate({'text': text, 'path': 'test.mp3'}), b'mp3')
            pipeline_factory.assert_called_once_with(lang_code='a', repo_id='hexgrad/Kokoro-82M', device='cpu')
            pipeline.load_voice.assert_called_once_with('af_heart')
            for call in pipeline.call_args_list:
                self.assertIs(call.kwargs['voice'], voice_pack)
                self.assertEqual(call.kwargs['speed'], .88)
            spoken = encode.call_args_list[0].args[0]
            question = encode.call_args_list[1].args[0]
            self.assertEqual(len(spoken), int(24000 * .06) + 100 + int(24000 * .12) + 200 + int(24000 * .30))
            self.assertGreater(len(question), len(spoken))
            self.assertTrue(np.all(question[-int(24000 * .45):] == 0))

    def test_empty_model_output_does_not_create_mp3(self):
        factory = MagicMock()
        factory.return_value.return_value = iter([])
        modules = {'kokoro': SimpleNamespace(KPipeline=factory),
                   'torch': SimpleNamespace(inference_mode=nullcontext), 'lameenc': SimpleNamespace()}
        with patch.dict(sys.modules, modules), patch.object(audio, 'encode_mp3') as encode:
            with self.assertRaisesRegex(RuntimeError, 'no speech'):
                audio.LocalTeacherSynthesizer().generate({'text': 'Hello.', 'path': 'test.mp3'})
            encode.assert_not_called()

    @unittest.skipUnless(importlib.util.find_spec('lameenc'), 'LAME encoder is not installed')
    def test_real_local_mp3_encoder_returns_mpeg_audio(self):
        import numpy as np
        import lameenc
        waveform = np.sin(np.arange(2400) / 24000 * 2 * np.pi * 220) * .1
        data = audio.encode_mp3(waveform, np, lameenc)
        self.assertGreater(len(data), 100)
        self.assertEqual(data[0], 255)  # MPEG frame sync, not a WAV with .mp3 extension.
        self.assertEqual(data[1] & 0xe0, 0xe0)
        with self.assertRaises(RuntimeError):
            audio.encode_mp3(np.array([np.nan]), np, lameenc)


if __name__ == '__main__':
    unittest.main()
