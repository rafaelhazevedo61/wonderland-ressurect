import unittest
import struct
from inspect_sty import inspect

class StyTest(unittest.TestCase):
    def test_name(self):
        result=inspect(b"\x00Tree.bmp\x00",{"tree.bmp":[{"index":7}]})
        self.assertEqual(result["name_matches"][0]["offset"],1)
        self.assertEqual(result["name_matches"][0]["candidates"][0]["index"],7)
    def test_layout(self):
        result=inspect(struct.pack("<H",3)+bytes(24),{})
        self.assertIn(dict(count_offset=0,count=3,stride=8),result["layout_candidates"])
    def test_empty(self):
        self.assertEqual(inspect(b"",{})["layout_candidates"],[])
