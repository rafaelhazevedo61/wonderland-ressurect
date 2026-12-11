# Animation pattern analyzer

The local 002h sample was decoded and visually inspected: its 216 sprites depict hair, not a complete character. Numeric suffixes cannot be assumed to represent directions. The contact sheet aligns equal numeric prefixes across suffix groups and identifies contiguous ranges; these are structural candidates, not verified action cycles.

Run:
```powershell
python tools/asset_pipeline/animation_sheet.py tools/output/jma_batch tools/output/animation-tracks.json tools/output/animation-analysis
python -m unittest discover -s tools/asset_pipeline -p test_animation_sheet.py
```

Output contains numbered PNG sheets and analysis.json. Keep outputs local. Next investigate a complete character archive or matching body layers and verify movement rules before generating profiles. No semantic classifier or JXA timing decoder yet.
