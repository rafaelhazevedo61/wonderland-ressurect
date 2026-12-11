import struct
import tempfile
import unittest
from pathlib import Path
from inspect_map_data import batch, map_ids

class InspectorTest(unittest.TestCase):
    def test_candidates(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            (root/"10003.jpg").touch()
            (root/"Ground.MMG").write_bytes(b"abc"+struct.pack("<I",10003))
            (root/"ignore.bin").write_bytes(b"abc")
            ids=map_ids(root)
            self.assertEqual(ids,[10003])
            report=batch(root,ids)
            self.assertEqual(len(report["files"]),1)
            f=report["files"][0]
            self.assertEqual(f["size"],7)
            self.assertEqual(f["status"],"unverified")
            self.assertIn(dict(id=10003,width=4,count=1,offsets=[3]),f["map_id_candidates"])

    def test_empty(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            (root/"empty.STY").touch()
            self.assertEqual(batch(root,[10003])["files"][0]["entropy"],0)
