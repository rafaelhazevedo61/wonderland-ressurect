import json
import tempfile
import unittest
from pathlib import Path
from PIL import Image
from export_godot import export

class ExportTest(unittest.TestCase):
    def test_export(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)/"sprites"
            folder=root/"sample"
            folder.mkdir(parents=True)
            client=Path(tmp)/"client"
            client.mkdir()
            (client/"project.godot").touch()
            Image.new("RGBA",(2,2),(255,0,0,255)).save(folder/"a.png")
            frame=dict(package=0,frame=0,file="a.png",x=1,y=1,width=2,height=2,canvas_width=4,canvas_height=4)
            (folder/"manifest.json").write_text(json.dumps([frame]))
            selection=Path(tmp)/"selection.json"
            selection.write_text(json.dumps(dict(source="sample",package=0,fps=8,loop=True,frames=[frame])))
            out=export(root,client,"demo",[("idle_down",selection)])
            self.assertTrue((out/"preview.tscn").is_file())
            self.assertIn('idle_down',(out/"frames.tres").read_text())
            with Image.open(out/"idle_down_0000.png") as im:
                self.assertEqual(im.size,(2,2))
            with self.assertRaises(FileExistsError):
                export(root,client,"demo",[("idle_down",selection)])

if __name__=="__main__":
    unittest.main()
