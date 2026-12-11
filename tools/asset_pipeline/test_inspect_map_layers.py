import tempfile
import unittest
import struct
from pathlib import Path
from inspect_map_layers import batch

class LayerTest(unittest.TestCase):
    def test_candidates(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            (root/"test.BMG").write_bytes(b"tree.bmp\x00"+struct.pack("<I",10003))
            (root/"test.STY").write_bytes(b"")
            (root/"ignore.dat").touch()
            result=batch(root,[10003])
            self.assertEqual(len(result["files"]),2)
            f=result["files"][0]
            self.assertEqual(f["names"][0]["name"],"tree.bmp")
            self.assertEqual(f["signature_samples"]["bmp"],[])
            self.assertTrue(any(x["id"]==10003 and x["width"]==4 for x in f["map_id_candidates"]))
    def test_empty(self):
        with tempfile.TemporaryDirectory() as tmp:
            self.assertEqual(batch(Path(tmp),[])["files"],[])
