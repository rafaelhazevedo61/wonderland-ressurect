# Ground map V2

Independent read-only exporter; the existing collision decoder and Godot runtime are unchanged. Do not commit proprietary client files or recovered scripts.

Archive index: trailing little-endian u16 count, 29-byte entries (length-prefixed name in 21 bytes, u32 offset, u32 size). Map prefix: u32 width/height, u8 background count, 6-byte background entries, u16 grid columns/rows, column-major cell bytes, u16 auxiliary count and 6-byte records, u16 placement count and 8-byte records (u32 WEM ID, signed i16 X/Y). Preserve duplicate IDs and signed coordinates. Auxiliary semantics and remaining record bytes are not interpreted.

A direct inspection of the supplied original Ground.MMG at offset 20785 yielded 4672 x 5056, 234 x 253 cells, 105 auxiliary entries and 83 placements; first placement 10003001 at (505,1091). Full exporter validation remains required. Coordinates are not yet proven sprite origins.

Run from repository root (PowerShell):

```powershell
python -m unittest discover -s tools/asset_pipeline -p test_decode_ground_v2.py
python tools/asset_pipeline/decode_ground_v2.py "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island\data\Ground.MMG" tools/output/ground_v2/10003.json --map-id 10003
```

Output must not exist. Verify 83 placements, compare collision bytes against existing export, and inspect duplicate IDs. Next: WEM metadata and deterministic composition. No rendering changes in this PR.
