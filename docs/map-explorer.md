# Map Explorer

From repository root, with Godot closed:

```powershell
python tools/asset_pipeline/import_maps.py tools/output/jmg_batch client 10000 10003
```

Open Godot, wait for import, press F5. Select hero002_directional, select a map, enable movement. WASD/arrows, eight directions with appropriate profile, zoom slider and coordinates. Select Character Lab to return to preview. Map mode uses native pixel scale and center spawn; camera follows player with map limits. No collision geometry, walkable spawn guarantee, foreground occlusion or server synchronization. Only authorized local assets; generated directory is ignored. Import refuses duplicate IDs and existing destinations. Godot runtime not tested here.
