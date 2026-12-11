import unittest
import numpy as np
from map_object_composer import match,fields

class ComposerTest(unittest.TestCase):
    def test_match(self):
        rng=np.random.default_rng(42)
        scene=rng.integers(0,256,(80,90,3),dtype=np.uint8)
        sprite=np.dstack((scene[21:41,33:53].copy(),np.full((20,20),255,dtype=np.uint8)))
        result=match(scene,sprite)
        self.assertEqual((result["x"],result["y"]),(33,21))
        self.assertTrue(result["candidate"])
    def test_empty(self):
        self.assertIsNone(match(np.zeros((40,40,3),dtype=np.uint8),np.zeros((10,10,4),dtype=np.uint8)))
    def test_fields(self):
        result=fields({"payload_hex":"699a9800000000000000000004f401dc00b407ff0101"})
        self.assertEqual(result["resource_id"],10001001)
        self.assertEqual(result["dimensions"],[220,1972])
