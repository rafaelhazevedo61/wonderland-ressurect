# Character asset analyzer

Run from repository root:

```powershell
python tools/asset_pipeline/character_assets.py tools/output/jma_batch 002h.jma.decoded 0 tools/output/character-analysis
python -m unittest discover -s tools/asset_pipeline -p test_character_assets.py
```

Send candidates.json for analysis. The tool scans extracted manifests and ranks packages by shared original frame names (Jaccard similarity and reference coverage). Matching names are structural evidence only, not proof of compatible body parts. To preview a candidate, use its exact source and package with --layer SOURCE PACKAGE --frame 00-1.bmp. The reference is drawn first, subsequent layers on top, with experimental canvas-centered offsets. Multiple --layer arguments are supported. Ambiguous duplicate frame names are rejected. Outputs stay local. No automatic semantic classification or verified movement profiles yet. Full catalog indexing may require substantial memory. Tests pending.
