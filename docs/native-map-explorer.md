# Native Map Explorer

Launch from repository root:

```powershell
& $godot --path client res://scenes/native_map_preview.tscn -- "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island"
```

The explorer enumerates numeric .map entries directly from Ground.MMG. Search by partial ID, press Enter for exact ID, select dropdown or use previous/next. Zoom slider and WASD/arrows. Console reports missing resources. No verified map-name table is available, so IDs are displayed rather than guessed names. Starter Beach ID remains unknown. Existing renderer limitations apply. Runtime testing required.
