import io
import struct
import tempfile
import unittest
from pathlib import Path
from PIL import Image
from decode_jmg import decode

class DecoderTest(unittest.TestCase):
    def test_archive(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            buf=io.BytesIO()
            Image.new("RGB",(8,12),"red").save(buf,format="JPEG")
            data=buf.getvalue()
            name=b"10000.jpg"
            row=bytes([len(name)])+name+bytes(23-len(name))
            src=root/"sample.jmg"
            src.write_bytes(struct.pack("<H",1)+row+struct.pack("<II",34,len(data))+data)
            result=decode(src,root/"out")
            self.assertEqual(result[0]["height"],12)
            self.assertEqual((root/"out"/"10000.jpg").read_bytes(),data)
            self.assertTrue((root/"out"/"preview-001.png").exists())
            src.write_bytes(struct.pack("<H",1)+row+struct.pack("<II",33,len(data))+data)
            with self.assertRaises(ValueError):
                decode(src,root/"bad")
