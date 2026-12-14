import struct
import unittest
from decode_ground_v2 import read_map, decode_record


class GroundTests(unittest.TestCase):
    def test_archive(self):
        raw = struct.pack("<IIBHHHHH", 20, 20, 1, 10003, 0, 0, 2, 2)
        raw += bytes([0, 1, 8, 0]) + struct.pack("<HHIhhIhh", 0, 2, 42, -5, 10, 42, 15, 20)
        name = b"10003.map"
        archive = raw + bytes([len(name)]) + name.ljust(20, b"\0") + struct.pack("<IIH", 0, len(raw), 1)
        result = read_map(archive, 10003)
        self.assertEqual(result["object_count"], 2)
        self.assertEqual(result["unique_wem_count"], 1)
        self.assertEqual(result["objects"][0]["x"], -5)
        self.assertEqual(result["cells"], "00010800")
        with self.assertRaises(ValueError):
            decode_record(raw[:-1])
        with self.assertRaises(ValueError):
            read_map(archive, 99999)


if __name__ == "__main__":
    unittest.main()
