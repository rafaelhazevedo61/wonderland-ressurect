# Map Object Composer V2

```powershell
python -m unittest discover -s tools/asset_pipeline -p test_map_object_composer_v2.py
python tools/asset_pipeline/map_object_composer_v2.py tools/output/wem_batch/wem-report.json tools/output/map_composition/composition-report.json tools/output/bmg_batch client/assets/generated/maps/10003.jpg tools/output/map_composition_v2 --map 10003
```

Requires the V1 dependencies (OpenCV, NumPy, Pillow). Keep V1 output and use a new V2 directory. Exact RGB 0,255,0 becomes transparent regardless of corners; other colors and existing alpha are preserved. This is a candidate color key, not a universal BMG rule. The V1 matcher and thresholds are unchanged for comparable results. Low-error ambiguous matches are flagged, not promoted. Raw WEM spatial words are reported without interpreting them as coordinates. Outputs include sprites/, objects.png, candidate-overlay.png, candidate-layer.png and composition-report.json. The transparent layer uses accepted positions in archive order solely for diagnosis, not verified depth or Godot integration. Tests are synthetic and local execution is pending.
