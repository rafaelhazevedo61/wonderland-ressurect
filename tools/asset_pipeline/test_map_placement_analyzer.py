import unittest
import struct
from map_placement_analyzer import inspect_sty,inspect_binary

class PlacementTest(unittest.TestCase):
    def test_gap(self):
        data=b"S10218"+bytes(143)+b"Map10003"
        refs=[dict(offset=0,value="S10218"),dict(offset=149,value="Map10003")]
        self.assertEqual(inspect_sty(data,refs)[0]["extra_blocks_candidate"],1)
    def test_mismatch(self):
        with self.assertRaises(ValueError):
            inspect_sty(b"wrong",[dict(offset=0,value="Map10003")])
    def test_binary(self):
        data=b"Map10003"+struct.pack("<I",10003)
        result=inspect_binary(data,10003)
        self.assertEqual(result["matches"]["ascii_map"]["count"],1)
        self.assertEqual(result["matches"]["uint32_le"]["count"],1)
