import unittest
from scene_resolver import resolve,key

class ResolverTest(unittest.TestCase):
    def test_key(self):
        self.assertEqual(key("S10001.BMP"),"s10001")
    def test_resolution(self):
        report=[dict(source="test.sty",status="candidate_parsed",strings=[dict(offset=26,value="S10001"),dict(offset=142,value="Map10003"),dict(offset=291,value="missing")])]
        result=resolve(report,{"bmg":{"s10001":{("a","1.png"),("b","2.png")}},"jmg":{"10003":{("map","10003.jpg")}}},"10003")
        self.assertEqual(result["counts"],{"ambiguous":1,"unique_candidate":1,"unresolved":1})
        self.assertEqual(len(result["target_map"]["scenes"]),1)
        self.assertEqual(result["gap_pattern_candidates"],{"116":1,"149":1})
    def test_error(self):
        self.assertEqual(resolve([{"status":"error"}],{},"10003")["counts"],{"parse_error":1})
