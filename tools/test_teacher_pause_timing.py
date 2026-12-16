import unittest
import numpy as np
from generate_teacher_audio import shorten_silent_pauses, SAMPLE_RATE
class PauseTimingTests(unittest.TestCase):
    def test_long_silence_reduced_without_changing_speech(self):
        voice=np.full(SAMPLE_RATE,.25,dtype=np.float32)
        audio=np.concatenate([np.zeros(SAMPLE_RATE),voice,np.zeros(SAMPLE_RATE),voice,np.zeros(SAMPLE_RATE)])
        result=shorten_silent_pauses(audio,np)
        self.assertEqual(np.count_nonzero(result),np.count_nonzero(audio))
        np.testing.assert_array_equal(result[result!=0],audio[audio!=0])
        self.assertAlmostEqual(len(result)/SAMPLE_RATE,2.55,places=2)
    def test_natural_short_pause_preserved(self):
        voice=np.full(SAMPLE_RATE,.25,dtype=np.float32)
        audio=np.concatenate([voice,np.zeros(int(SAMPLE_RATE*.3)),voice])
        np.testing.assert_array_equal(shorten_silent_pauses(audio,np),audio)
if __name__=='__main__':unittest.main()
