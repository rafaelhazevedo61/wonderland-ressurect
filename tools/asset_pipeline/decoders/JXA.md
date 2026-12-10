# Experimental JXA structural decoding

Run from repository root:

```powershell
python tools/asset_pipeline/decoders/decode_jxa.py "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island" tools/output/jxa_batch
python -m unittest discover -s tools/asset_pipeline/decoders -p test_decode_jxa.py
```

Observed layout in two local samples: `jx`, little-endian uint32 total size, data offset 14, record count, then count * 80 bytes. JMA package counts match in those samples. Record index is a candidate package association, not a verified mapping. Byte meanings, frame ordering, timing and action/direction semantics are unknown. JSON preserves every byte without assigning invented meanings. Batch matches case-insensitive stems, prefers same-directory matches, reports ambiguous or missing pairs and unsupported layouts. A successful parse does not prove animation semantics. Output is local only; do not commit original or extracted assets.
