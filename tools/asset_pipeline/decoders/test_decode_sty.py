import struct
import unittest
from decode_sty import decode

def sample(count):
    header=bytearray(25)
    struct.pack_into("<I",header,17,count)
    return bytes(header)+b"JRole_5_1"+struct.pack("<4I",65535,31110,2,0)*count+struct.pack("<2I",406,21)

class StyDecoderTest(unittest.TestCase):
    def test_records(self):
        r=decode(sample(2))
        self.assertEqual(r["tail_start"],34)
        self.assertEqual(r["records"][0]["values"],[65535,31110,2,0])
        self.assertEqual(r["footer"],[406,21])
        self.assertEqual(r["string_candidates"][0]["value"],"JRole_5_1")
    def test_zero(self):
        self.assertEqual(decode(sample(0))["records"],[])
    def test_invalid(self):
        b=bytearray(sample(0))
        struct.pack_into("<I",b,17,100)
        with self.assertRaises(ValueError):
            decode(b)
