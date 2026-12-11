# Map Data Inspector

From repository root:

```powershell
python -m unittest discover -s tools/asset_pipeline -p test_inspect_map_data.py
python tools/asset_pipeline/inspect_map_data.py "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island" tools/output/jmg_batch tools/output/map-data-report.json
```

Inspects Ground.MMG, SceneData.dat, Npc.dat, Eve.emg and BMG/STY/MMG files. Reports headers, entropy, initial ASCII strings and little-endian 16/32-bit candidate references to four known map IDs. Use --ids to choose other extracted map IDs. Counts are non-overlapping byte matches, not verified references; random matches are expected. Reads one entire file at a time; large archives may require significant RAM and time. No decoding, collision inference or game changes. Report may contain original asset strings; keep local and review before sharing. Output must be new and outside original source. Tests and real archive run pending.
