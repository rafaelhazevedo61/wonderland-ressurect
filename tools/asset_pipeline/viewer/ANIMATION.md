# Animation laboratory

From repository root:

```powershell
python tools/asset_pipeline/viewer/catalog.py tools/output/jma_batch --jxa-root tools/output/jxa_batch
```

Open http://127.0.0.1:8765/animation. Existing SQLite index is reused. Select source and package, choose a manual inclusive range (zero-based list positions), FPS and loop. Play/pause, step and reset are supported. Empty frames display blank. Offsets use manifest canvas and coordinates as an experimental placement rule. Export JSON contains source, package, frame metadata and optional candidate JXA record. JXA record association is provisional; playback is JMA frame order, not decoded original animation timing or direction. No assets copied into Godot. Runtime validation pending.
