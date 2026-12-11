# JMG inspection

Run from repository root:

```powershell
python -m unittest discover -s tools/asset_pipeline/decoders -p test_inspect_jmg.py
python tools/asset_pipeline/decoders/inspect_jmg.py "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island" tools/output/jmg-report.json
```

Send jmg-report.json for analysis. The inspector scans case-insensitive JMG extensions, records the first 256 bytes, candidate little-endian header fields and counts/first 32 offsets of possible embedded signatures. Short signatures can occur by chance; no decoding or image extraction is claimed. Reads in 1 MiB chunks. Source assets remain unchanged and local. Output must be new and outside the source directory. Tests not executed here.
