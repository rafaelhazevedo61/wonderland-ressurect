# Experimental terrain collisions

After merging, run from repository root:

```powershell
python -m unittest discover -s tools/asset_pipeline -p test_export_terrain.py
python tools/asset_pipeline/export_terrain.py tools/output/ground_batch/10003-20785 client/assets/generated/maps
```

Select hero002_directional and 10003.jpg in Godot, enable movement. Collision is enabled automatically for a matching exported grid. Test beach, forest, water, diagonal movement and debug toggle. Other maps without grids remain unrestricted. Export refuses overwrite. The 36px foot offset is provisional for the reviewed 100x96 character canvas; other characters may need calibration. Only zero is walkable. Unknown values blocked. Debug texture may extend up to one cell beyond map edge. No server authority yet. Python and Godot tests have not been executed here.
