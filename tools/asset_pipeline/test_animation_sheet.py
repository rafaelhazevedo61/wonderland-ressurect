import json
import tempfile
import unittest
from pathlib import Path
from PIL import Image
from animation_sheet import analyze, runs

class SheetTest(unittest.TestCase):
    def test_runs(self):
        self.assertEqual(runs([3,1,2,7,7]), [[1,3],[7,7]])
    def test_sheet(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            (root/"sample").mkdir()
            Image.new("RGBA",(8,8),"red").save(root/"sample"/"a.png")
            report={"source":"sample","package":0,"tracks":{"1":[{"step":0,"file":"a.png","name":"00-1.bmp"}]}}
            result=analyze(report,root,root/"out")
            self.assertEqual(result["groups"]["1"]["count"],1)
            self.assertTrue((root/"out"/"sheet-001.png").exists())
            self.assertEqual(json.loads((root/"out"/"analysis.json").read_text()),result)

if __name__=="__main__":
    unittest.main()
