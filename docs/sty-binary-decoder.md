# Experimental STY binary decoder

```powershell
python -m unittest discover -s tools/asset_pipeline/decoders -p test_decode_sty.py
python tools/asset_pipeline/decoders/decode_sty.py "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island\sty" tools/output/sty_batch
```

Candidate count: little-endian uint32 at offset 17. Candidate tail starts at file size minus 8 minus count times 16. Each record has four uint32 fields; footer has two. Header words and unknown body bytes are preserved. ASCII strings are candidates only. Bounds checks do not establish semantic validity. No coordinate, object, event or depth interpretation is asserted. Output includes per-file JSON and sty-decode-report.json. Use a new output directory. Original assets stay local. No Godot changes. Synthetic tests included, execution pending.
