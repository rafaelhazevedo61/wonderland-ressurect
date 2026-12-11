import tempfile
import unittest
from pathlib import Path
from PIL import Image
from character_assets import compare, compose

class CharacterAssetsTest(unittest.TestCase):
    def test_matching_and_composition(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            f=dict(file="a.png",width=2,height=2,x=0,y=0,canvas_width=2,canvas_height=2)
            for name,color in [("body","red"),("hair","blue")]:
                (root/name).mkdir()
                Image.new("RGBA",(2,2),color).save(root/name/"a.png")
            indexed={name:{0:{"00-1.bmp":[f]}} for name in ("body","hair")}
            self.assertEqual(compare(indexed,"body",0)[0]["similarity"],1.0)
            self.assertEqual(compose(root,indexed,[("body",0),("hair",0)],"00-1.bmp").getpixel((0,0)),(0,0,255,255))

if __name__=="__main__":
    unittest.main()
