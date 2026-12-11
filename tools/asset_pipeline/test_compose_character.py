import json
import tempfile
import unittest
from pathlib import Path
from PIL import Image
from compose_character import compose

class CompositionTest(unittest.TestCase):
    def test_shared_frames(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            for name,color in [("body","red"),("hair","blue")]:
                folder=root/name
                folder.mkdir()
                Image.new("RGBA",(2,2),color).save(folder/"a.png")
                f=dict(file="a.png",source_name="00-1.bmp",package=0,frame=0,width=2,height=2,canvas_width=2,canvas_height=2,x=0,y=0)
                (folder/"manifest.json").write_text(json.dumps([f]))
            out=root/"out"
            result=compose(root,[("body",0),("hair",0)],out)
            self.assertEqual(result["shared"],1)
            with Image.open(out/"0000.png") as im:
                self.assertEqual(im.getpixel((0,0)),(0,0,255,255))
            self.assertTrue((out/"preview-001.png").exists())
            with self.assertRaises(FileExistsError):
                compose(root,[("body",0)],out)
