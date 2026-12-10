# Asset catalog — 0.0.2

Requires Python 3.10+. No external dependencies. Run from the repository root in PowerShell:

```powershell
python tools/asset_pipeline/catalog.py --client "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island" --output tools/output/catalog.json
python -m unittest discover -s tools/asset_pipeline -p "test_*.py"
```

The scanner reads files without changing the source. It normalizes extensions, records relative paths, byte sizes, SHA-256 and the first 32 bytes in hex. The JSON contains extension/category counts and read errors. Exit 2 indicates a partial inventory. Symlinks are skipped. Keep the output in the ignored tools/output directory and do not publish it without review.

Classification is provisional: an extension is not proof of file format. No proprietary decoder or PNG converter is implemented in this PR. The next step is to inspect representative signatures and choose the first supported image format. All source assets are marked redistribution unverified.

Tests use synthetic bytes, not original game assets.
