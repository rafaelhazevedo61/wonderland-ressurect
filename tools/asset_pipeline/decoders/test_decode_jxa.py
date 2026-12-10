import struct
import unittest
from decode_jxa import decode

def fixture(count):
    return b"jx"+struct.pack("<III",14+80*count,14,count)+bytes(range(80))*count

class DecoderTest(unittest.TestCase):
    def test_records(self):
        result=decode(fixture(2))
        self.assertEqual(result["record_count"],2)
        self.assertEqual(result["records"][1]["offset"],94)
        self.assertEqual(result["records"][1]["values"],list(range(80)))

    def test_truncated(self):
        with self.assertRaises(ValueError):
            decode(fixture(1)[:-1])

    def test_signature(self):
        with self.assertRaises(ValueError):
            decode(b"xx"+fixture(1)[2:])

if __name__=="__main__":
    unittest.main()
