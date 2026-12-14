import struct
import tempfile
import unittest
from pathlib import Path
from decode_wem_v2 import decode, resolve


class WemTests(unittest.TestCase):
    def test_header(self):
        raw = struct.pack("<IiiBHHHBB", 123, -2, 3, 4, 100, 64, 80, 255, 3)
        self.assertEqual(decode(raw)["dx"], -2)
        self.assertEqual(decode(raw)["mode"], 3)
        self.assertEqual(decode(raw+b"x")["trailing_hex"], "78")
        with self.assertRaises(ValueError):
            decode(raw[:-1])

    def test_resolution(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            raw = struct.pack("<IiiBHHHBB", 123, 0, 0, 1, 100, 64, 80, 255, 3)
            (root/"1.WEM").write_bytes(raw)
            (root/"3.wem").write_bytes(b"x")
            (root/"4.wem").write_bytes(raw)
            sub = root/"sub"
            sub.mkdir()
            (sub/"4.wem").write_bytes(raw+b"x")
            ground = {"map_id": 10003, "objects": [{"wem_id": i, "x": 0, "y": 0} for i in (1,1,2,3,4)]}
            report = resolve(ground, root)
            self.assertEqual(report["counts"], {"decoded":1,"missing":1,"ambiguous":1,"invalid":1})
            self.assertEqual(report["placement_count"], 5)
