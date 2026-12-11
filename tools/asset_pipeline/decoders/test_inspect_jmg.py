import tempfile
import unittest
from pathlib import Path
from inspect_jmg import inspect, batch

class InspectorTest(unittest.TestCase):
    def test_boundary(self):
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp)/"sample.JMg"
            offset=1024*1024-1
            p.write_bytes(b"\x00"*offset+b"jm"+b"\x00"*10+b"BM")
            result=inspect(p)
            self.assertEqual(result["signature_counts"]["jm"],1)
            self.assertEqual(result["first_offsets"]["jm"],[offset])
            self.assertEqual(result["signature_counts"]["bmp"],1)
            self.assertEqual(len(batch(Path(tmp))["files"]),1)

    def test_short_file(self):
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp)/"short.jmg"
            p.write_bytes(b"j")
            self.assertEqual(inspect(p)["header_candidates"],[])
