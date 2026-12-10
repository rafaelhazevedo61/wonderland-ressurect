# Local sprite catalog

Python 3.10+, no extra dependencies. From repository root:

```powershell
python tools/asset_pipeline/viewer/catalog.py tools/output/jma_batch
```

Open http://127.0.0.1:8765 after indexing. Ctrl+C stops the server. Use `--rebuild` after new extraction, or `--port 8766` if necessary. SQLite index is stored in the extraction directory, not in Git. Empty frames are excluded. The viewer loads 60 sprites per page and supports source, package and original name filters, checkerboard preview, individual SHA-256 and JSON selection export. Selection is in memory until exported; it does not copy assets into Godot. Global duplicate detection is not implemented yet. Only authorized local assets; do not publish extracted files. Server binds to loopback only.
