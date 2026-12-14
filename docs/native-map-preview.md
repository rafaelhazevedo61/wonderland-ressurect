# Native map preview

Run from repository root using Godot 4.7.2:

```powershell
& $godot --path client res://scenes/native_map_preview.tscn -- "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island" 10003
```

WASD/arrows move the cyan marker (or existing local hero002_directional idle sprite). Camera follows. Console reports background and object counts and missing resource IDs. Target is 83 placements, not 53 unique resources.

Independent preview leaves Character Lab unchanged. Reads Ground.MMG, Wem.MMG and pic BMG/JMG archives directly; no extracted map images needed. Uses native coordinates, mode layers, y-sort, green key and frame intervals based on recovered Reborn reference. Current limitations: lexical archive override order, no tile overlays, additive lights, portal effects or full character animation; BMP support depends on Godot decoder. Collision uses native cell values 0/8 and axis sliding. Runtime validation required. No legacy assets committed.
