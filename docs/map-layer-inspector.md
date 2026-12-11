# Map layer inspector

Read-only investigation of BMG, STY and MMG files for potential foreground resources.

```powershell
python -m unittest discover -s tools/asset_pipeline -p test_inspect_map_layers.py
python tools/asset_pipeline/inspect_map_layers.py "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island" tools/output/map-layer-report.json
```

Reports archive header groups, candidate filenames and surrounding bytes, bounded signature samples and candidate map ID references. BMP candidates receive basic header validation; other signatures and ID matches may be accidental. No semantic decoding or foreground extraction yet. Reads one entire archive at a time; large BMG files may require substantial memory. Review report before sharing, since it includes original asset names and byte samples. Keep authorized original assets local. No Godot changes. Tests not executed here.
