# Experimental map occlusion

Close Godot before exporting. Run from repository root:

```powershell
python -m unittest discover -s tools/asset_pipeline -p test_export_map_objects.py
python tools/asset_pipeline/export_map_objects.py tools/output/map_composition_v2/composition-report.json client/assets/generated/maps
```

Reopen Godot, allow PNG imports, run F5, select 10003.jpg, enable movement and experimental occlusion. Toggle depth diagnostics. The existing flattened background stays intact; only sprites whose provisional bottom edge is below player feet are redrawn above the player. This is a foreground depth approximation, not verified original WEM depth or full scene Y-sorting. Overlapping fragments may show seams or incorrect occlusion. Collision remains unchanged. Switch maps to verify cleanup. Generated assets remain local. Existing export directory is never overwritten. Tests and Godot runtime validation pending.
