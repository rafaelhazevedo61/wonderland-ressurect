import unittest
from decode_ground import HEADER,candidates

class GroundTest(unittest.TestCase):
    def test_records(self):
        head=HEADER.pack(100,100,1,10003,0,6,6)
        cells=bytes(range(36))
        data=head+cells+b"unknown trailer"+head+cells
        result=list(candidates(data))
        self.assertEqual(len(result),2)
        self.assertEqual(result[0][1],cells)
        self.assertEqual(result[1][0]["offset"],len(head+cells+b"unknown trailer"))
    def test_truncated(self):
        self.assertEqual(list(candidates(HEADER.pack(100,100,1,10003,0,6,6)+b"x")),[])
