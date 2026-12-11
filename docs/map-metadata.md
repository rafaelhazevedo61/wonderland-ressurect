# Experimental map metadata

```powershell
python -m unittest discover -s tools/asset_pipeline -p test_map_metadata.py
python tools/asset_pipeline/map_metadata.py "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island\data\Wem.MMG" tools/output/map-placement-report.json tools/output/map_metadata
```

Optional: append `--image client/assets/generated/maps/10003.jpg` if that image exists and represents the original map at native resolution. Requires Pillow for overlay. Use a new output directory each run. WEM names and surrounding bytes are indexed by candidate map ID; archive payload boundaries and semantics are not decoded. STY signed 32-bit coordinate candidates use offsets 45/78 for S/E and 21/54/87 for Map, based on the previous report, not a verified schema. Repeated points are retained. Overlay assumes raw pixel coordinates and does not prove placement or depth. No Godot changes. Tests added, execution pending.
