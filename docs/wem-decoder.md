# WEM binary decoder

```powershell
python -m unittest discover -s tools/asset_pipeline/decoders -p test_decode_wem.py
python tools/asset_pipeline/decoders/decode_wem.py "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island\data\Wem.MMG" tools/output/wem_batch --map 10003 --bmg-root tools/output/bmg_batch
```

Candidate layout: contiguous payload region, 29-byte index entries (length byte, 12-byte name, eight unknown bytes, little-endian offset and size), up to two trailing bytes. Reject inconsistent bounds, duplicate names and non-contiguous payloads. Output raw WEM files grouped by map and wem-report.json with unsigned word interpretations and exact BMG stem matches. These matches do not establish semantic relationships. No coordinate or depth interpretation is verified. Tests are synthetic and execution on the original archive is pending. Use a new output directory outside original assets.
