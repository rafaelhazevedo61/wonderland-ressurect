import json
import tempfile
import unittest
from pathlib import Path
from PIL import Image
from export_map_objects import export

class ExportTest(unittest.TestCase):
    def test_export(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            maps=root/"maps"
            maps.mkdir()
            Image.new("RGB",(100,100)).save(maps/"10003.jpg")
            Image.new("RGBA",(10,20)).save(root/"sprite.png")
            row=dict(name="a",file="sprite.png",actual_dimensions=[10,20],match=dict(candidate=True,x=5,y=7,error=0.001))
            report=root/"report.json"
            report.write_text(json.dumps(dict(map_id="10003",map_dimensions=[100,100],objects=[row,dict(match=dict(candidate=False))])))
            self.assertEqual(export(report,maps),1)
            data=json.loads((maps/"10003.objects/manifest.json").read_text())
            self.assertEqual(data["objects"][0]["depth_y"],27)
            with self.assertRaises(ValueError):
                export(report,maps)
