# Ground decoder

```powershell
python -m unittest discover -s tools/asset_pipeline -p test_decode_ground.py
python tools/asset_pipeline/decode_ground.py "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island\data\Ground.MMG" tools/output/jmg_batch tools/output/ground_batch
```

Scans candidate type-1 19-byte headers, with dimensions matching floor(pixel/20)+1. Unknown trailers are skipped, not decoded. Candidate false positives and missed variants are possible. Outputs raw cells and metadata for selected IDs, plus four orientation overlays (row/column major, vertical flip). Green=0, red=1, blue=2, yellow=other; colors do not establish walkability. Uses provisional 20px cell size and origin zero. Only overlays uniquely matched JPEGs with matching dimensions. Send ground-report.json and the four overlays in 10003-20785. No runtime collision changes. Local authorized assets only. Tests and full extraction not run here.
