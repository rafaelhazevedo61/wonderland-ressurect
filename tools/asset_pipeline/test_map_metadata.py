import unittest
import struct
from map_metadata import wem,points

class MetadataTest(unittest.TestCase):
    def test_wem(self):
        result=wem(b"\x0010003001.wem"+bytes(17)+b"10003002.WEM")
        self.assertEqual(len(result["records"]),2)
        self.assertEqual(result["records"][0]["map_id"],10003)
        self.assertEqual(result["offset_gaps"],{"29":1})
    def test_points(self):
        raw=bytearray(116)
        struct.pack_into("<ii",raw,45,885,4175)
        struct.pack_into("<ii",raw,78,885,4175)
        report={"scenes":[{"source":"test.sty","blocks":[{"name":"S10218","offset":100,"body_hex":raw.hex()}]}]}
        result=points(report)
        self.assertEqual([(p["x"],p["y"]) for p in result],[(885,4175),(885,4175)])
    def test_unknown(self):
        self.assertEqual(points({"scenes":[{"source":"test","blocks":[{"name":"unknown","body_hex":""}]}]}),[])
