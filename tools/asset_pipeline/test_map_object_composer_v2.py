import unittest
import numpy as np
from map_object_composer_v2 import remove_key,accepted
from map_object_composer import match

class ComposerV2Test(unittest.TestCase):
    def test_key_without_green_corners(self):
        a=np.array([[[1,80,2,255],[0,255,0,255]],[[0,254,0,255],[1,2,3,0]]],dtype=np.uint8)
        result,count=remove_key(a)
        self.assertEqual(count,1)
        self.assertEqual(result[:,:,3].tolist(),[[255,0],[255,0]])
        self.assertEqual(a[0,1,3],255)
    def test_masked_match(self):
        rng=np.random.default_rng(42)
        scene=rng.integers(0,200,(80,90,3),dtype=np.uint8)
        sprite=np.dstack((scene[21:41,33:53].copy(),np.full((20,20),255,dtype=np.uint8)))
        sprite[5:10,5:10,:3]=[0,255,0]
        result=match(scene,remove_key(sprite)[0])
        self.assertEqual((result["x"],result["y"]),(33,21))
        self.assertTrue(accepted({"match":result}))
    def test_missing_match(self):
        self.assertFalse(accepted({"match":None}))
