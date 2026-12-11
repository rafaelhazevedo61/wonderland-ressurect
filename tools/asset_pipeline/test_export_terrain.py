import tempfile
import unittest
import json
from pathlib import Path
from PIL import Image
from export_terrain import export

class ExportTest(unittest.TestCase):
    def test_export(self):
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp)
            (p/"grid.json").write_text(json.dumps(dict(map_id=10003,width=40,height=40,cols=3,rows=3,offset=19)))
            (p/"cells.bin").write_bytes(bytes(range(9)))
            Image.new("RGB",(40,40)).save(p/"10003.jpg")
            out=export(p,p)
            self.assertEqual(json.loads(out.read_text())["cells"],"000102030405060708")
            with self.assertRaises(FileExistsError):
                export(p,p)
