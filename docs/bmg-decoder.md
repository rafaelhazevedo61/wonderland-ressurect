# BMG decoder

From repository root:

```powershell
python -m unittest discover -s tools/asset_pipeline/decoders -p test_decode_bmg.py
python tools/asset_pipeline/decoders/decode_bmg.py "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island" tools/output/bmg_batch
```

Requires Pillow (existing decoder requirements). Outputs numbered PNGs, manifests preserving original names and offsets, contact sheets and bmg-report.json. Optional --transparent-rgb 0 255 0 applies an exact RGB color key; default preserves decoded colors. Use a different output directory for each run. Invalid table entries abort that archive; image decode errors are reported individually. One archive is read into memory at a time. Original assets remain local and must be authorized for use. No Godot or STY changes. Tests and full extraction pending local validation.
