# JMG decoder

From repository root:

```powershell
python -m unittest discover -s tools/asset_pipeline/decoders -p test_decode_jmg.py
python tools/asset_pipeline/decoders/decode_jmg.py "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island" tools/output/jmg_batch
```

Expected 439 indexed entries across six archives, subject to validation. The inferred layout is uint16 count, 32-byte records (length-prefixed name in 24 bytes, uint32 absolute offset, uint32 size), JPEG payloads. Extracts unchanged JPEGs, manifests with dimensions, and contact sheets of 24 images per page. Send jmg-report.json and the first preview from pic/map.JMG.decoded (case follows source). Output must be new. Windows rename may fail if files are locked; use a new output folder to retry. No map geometry or collision data inferred. Original assets remain local; only use authorized assets. Synthetic test and real archives not executed here.
