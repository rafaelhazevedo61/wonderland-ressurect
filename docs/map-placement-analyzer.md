# Map placement reconnaissance

```powershell
python -m unittest discover -s tools/asset_pipeline -p test_map_placement_analyzer.py
python tools/asset_pipeline/map_placement_analyzer.py "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island" tools/output/scene-resource-report.json tools/output/map-placement-report.json --map 10003
```

Scans original STY files associated with the target map, verifies literal offsets, reports candidate block lengths and signed 16-bit words, and scans DAT/MMG/EMG/MAP and target-named files for ASCII and little-endian map IDs. Includes SceneData.dat if present. Numeric hits can be coincidental. No coordinates or depth fields are established; no overlay or Godot changes. JMG resolution remains a separate optional scene resolver run. Original assets remain unchanged. Review report before sharing. Tests added but not executed by author.
