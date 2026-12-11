# Occlusion refinement diagnostics

Run from repository root:

```powershell
python tools/asset_pipeline/analyze_occlusion.py tools/output/map_composition_v2/composition-report.json tools/output/occlusion-analysis.json
```

Send occlusion-analysis.json. The tool compares raw WEM words against accepted visual positions, separates type 3 and 5, and checks nearby alpha coverage at four reported HUD coordinates. HUD center and provisional feet offset are distinct. Existing assets and depth behavior remain unchanged. Ambiguous placements are not promoted. In Godot enable depth debug to see object names, depth Y and foreground ON/OFF. Disable terrain debug for clearer screenshots. This is a diagnostic step, not a confirmed depth correction.
