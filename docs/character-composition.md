# Character composition engine

Run from repository root:

```powershell
python -m unittest discover -s tools/asset_pipeline -p test_compose_character.py
python tools/asset_pipeline/compose_character.py tools/output/jma_batch tools/output/composed/hero002 --layer 002.jma.decoded 0 --layer 002h.jma.decoded 0
```

The first layer is drawn below subsequent layers. All shared original frame names are composed automatically, preserving a stable symmetric canvas. Output includes PNGs, manifest.json, composition.json and preview sheets. Send composition.json and preview PNGs for visual review. Output must not already exist; use a new folder for each experiment. Failed runs can leave partial output. Candidate base/hair identities, offsets and draw order are hypotheses, not verified. No directional animation rules or automatic semantic layer selection yet. Keep extracted and composed assets local. Tests not executed in this environment.
