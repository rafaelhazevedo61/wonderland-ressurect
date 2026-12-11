# Automatic directional animations

From repository root:

```powershell
python -m unittest discover -s tools/asset_pipeline -p test_directional_animations.py
python tools/asset_pipeline/directional_animations.py tools/output/composed hero002 client hero002_directional
```

Open Godot, run F5, select hero002_directional and enable movement. Test cardinal and diagonal keys, stop in each direction. Existing four-direction assets remain usable with static fallback for missing diagonal animations. Mapping is based on reviewed family 002 sheets: prefixes 00–07 walking, 08–15 idle, suffixes 1–4 walking, suffix 1 idle. Default 8 FPS is provisional; --fps changes it. Export refuses existing target; use a new character ID to retry. Other families require visual validation. Tests and Godot runtime not executed here.
