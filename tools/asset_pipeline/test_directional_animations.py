import unittest
from directional_animations import profile

class DirectionalTest(unittest.TestCase):
    def setUp(self):
        self.frames=[dict(package=0,frame=i*4+j,source_name=f"{i:02d}-{j}.bmp",file=f"{i}-{j}.png") for i in range(16) for j in range(1,5)]

    def test_mapping(self):
        a=profile(self.frames,"hero")["animations"]
        self.assertEqual(len(a),16)
        self.assertEqual(sum(len(v["frames"]) for v in a.values()),40)
        self.assertEqual(a["walk_down_left"]["frames"][0]["source_name"],"03-1.bmp")
        self.assertEqual(a["idle_up_right"]["frames"][0]["source_name"],"15-1.bmp")
        self.assertFalse(a["idle_down"]["loop"])
        self.assertTrue(a["walk_down"]["loop"])

    def test_missing(self):
        with self.assertRaises(ValueError):
            profile(self.frames[1:],"hero")

    def test_duplicate(self):
        with self.assertRaises(ValueError):
            profile(self.frames+self.frames[:1],"hero")
