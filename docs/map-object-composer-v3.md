# Composer V3

Run from repository root with existing OpenCV, NumPy and Pillow:

```powershell
python -m unittest discover -s tools/asset_pipeline -p test_map_object_composer_v3.py
python tools/asset_pipeline/map_object_composer_v3.py tools/output/map_composition_v2/composition-report.json client/assets/generated/maps/10003.jpg tools/output/map_composition_v3
```

Send composition-report.json, coverage.png and candidate-overlay.png from V3. Cyan outlines are newly accepted candidates. V2 accepted placements are retained. The experimental second pass ranks up to five separated positions and checks normalized squared error, gap, mean absolute color error, pixel agreement and declared dimensions. Thresholds are provisional, not calibrated against original placements. No automatic Godot export or depth changes. Coverage probes use a 40x80 rectangle and provisional feet offset, not the actual character silhouette. WEM semantics remain unresolved. Existing outputs are not overwritten. Tests and real map validation pending.
