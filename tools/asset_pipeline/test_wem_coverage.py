import unittest
from wem_coverage import terrain_at,payload_info

class CoverageTest(unittest.TestCase):
    def test_column_major(self):
        grid=dict(width=40,height=40,rows=3,decoded=bytes(range(9)))
        self.assertEqual(terrain_at(grid,21,1),3)
        self.assertEqual(terrain_at(grid,1,21),1)
        self.assertEqual(terrain_at(grid,40,0),-1)

    def test_payload(self):
        result=payload_info(b"\x01\x00BM")
        self.assertEqual(result["words16"][0],1)
        self.assertEqual(result["signatures"]["bmp"],[2])
