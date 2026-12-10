# Godot character exporter

Use only original or authorized assets. In the animation lab, select a range, FPS and loop, then export JSON. Save separate selections for each action/direction. From repository root:

```powershell
python tools/asset_pipeline/export_godot.py tools/output/jma_batch client demo --animation idle_down "$env:USERPROFILE\Downloads\animation-selection.json"
```

Multiple animations can be provided by repeating --animation NAME JSON (e.g. walk_down, walk_left). Names must be lowercase ASCII identifiers. Pillow is required (same dependency as JMA decoder). The exporter reads original manifest metadata, creates transparent normalized PNGs with a shared canvas centered on the original canvas origin, preserves empty frames, generates frames.tres and preview.tscn. The positioning convention is experimental. Existing character folders are not overwritten; choose another identifier for a new export.

Open client/project.godot, wait for import, open res://assets/generated/demo/preview.tscn and press F6. F5 still opens the original main scene. The preview autoplays the first animation; select others in the AnimatedSprite2D inspector. Generated assets are ignored by Git. No automatic JXA interpretation, movement or multiplayer in this PR. Godot runtime validation pending.
