import io
import struct
import tempfile
import unittest
from pathlib import Path
from PIL import Image
from decode_bmg import records,decode

def sample():
    stream=io.BytesIO()
    Image.new("RGB",(2,2),(0,255,0)).save(stream,format="BMP")
    bmp=stream.getvalue()
    return struct.pack("<H",1)+bytes([8])+b"tree.bmp".ljust(23,b"\0")+struct.pack("<II",34,len(bmp))+bmp

class BmgTest(unittest.TestCase):
    def test_extract(self):
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp)
            (p/"a.bmg").write_bytes(sample())
            result=decode(p/"a.bmg",p/"out",(0,255,0))
            self.assertEqual(result["images"],1)
            with Image.open(p/"out/00000.png") as im:
                self.assertEqual(im.getpixel((0,0)),(0,255,0,0))
    def test_truncated(self):
        with self.assertRaises(ValueError):
            list(records(sample()[:-1]))
