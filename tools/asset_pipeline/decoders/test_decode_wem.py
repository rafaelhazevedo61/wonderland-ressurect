import struct
import unittest
from decode_wem import decode

def archive():
    payload=bytes(range(43))
    def entry(name,offset,size):
        return b"\x0c"+name.encode()+bytes(8)+struct.pack("<II",offset,size)
    return payload+entry("10003001.wem",0,22)+entry("10003002.wem",22,21)+b"\x00\x00"

class WemTest(unittest.TestCase):
    def test_extract(self):
        r=decode(archive())
        self.assertEqual(r["index_start"],43)
        self.assertEqual([e["size"] for e in r["entries"]],[22,21])
        self.assertEqual(r["entries"][1]["bytes"],list(range(22,43)))
    def test_invalid_offset(self):
        data=bytearray(archive())
        struct.pack_into("<I",data,43+21,1)
        with self.assertRaises(ValueError):
            decode(data)
    def test_truncated(self):
        with self.assertRaises(ValueError):
            decode(archive()[:-4])
