import hashlib
from pathlib import Path
import tempfile
import unittest
from catalog import scan, category

class CatalogTest(unittest.TestCase):
    def test_inventory(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "nested").mkdir()
            data = b"BM" + bytes(range(32))
            (root / "nested" / "sample.BMP").write_bytes(data)
            (root / "map.JMA").write_bytes(b"synthetic")
            report = scan(root)
            self.assertEqual(report["file_count"], 2)
            self.assertEqual(report["extensions"], {".bmp": 1, ".jma": 1})
            entry = report["files"][1]
            self.assertEqual(entry["path"], "nested/sample.BMP")
            self.assertEqual(entry["sha256"], hashlib.sha256(data).hexdigest())
            self.assertEqual(entry["header_hex"], data[:32].hex())
            self.assertEqual(entry["redistribution"], "unverified")
            self.assertEqual(report["errors"], [])

    def test_categories(self):
        self.assertEqual(category(".sty"), "legacy_unknown")
        self.assertEqual(category(".wav"), "audio_candidate")
        self.assertEqual(category(".exe"), "other")

if __name__ == "__main__":
    unittest.main()
