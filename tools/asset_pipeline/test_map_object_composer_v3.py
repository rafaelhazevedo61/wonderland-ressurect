import unittest
import numpy as np
from map_object_composer_v3 import candidates, promote

class ComposerTest(unittest.TestCase):
    def test_unique_match(self):
        rng=np.random.default_rng(42)
        scene=rng.integers(0,256,(80,90,3),dtype=np.uint8)
        sprite=np.full((12,15,4),255,dtype=np.uint8)
        sprite[:,:,:3]=scene[20:32,30:45]
        options=candidates(scene,sprite)
        self.assertEqual((options[0]["x"],options[0]["y"]),(30,20))
        self.assertTrue(promote(options,True))
        self.assertFalse(promote(options,False))

    def test_duplicate(self):
        rng=np.random.default_rng(42)
        scene=rng.integers(0,256,(80,90,3),dtype=np.uint8)
        scene[50:62,60:75]=scene[20:32,30:45]
        sprite=np.full((12,15,4),255,dtype=np.uint8)
        sprite[:,:,:3]=scene[20:32,30:45]
        self.assertFalse(promote(candidates(scene,sprite),True))
