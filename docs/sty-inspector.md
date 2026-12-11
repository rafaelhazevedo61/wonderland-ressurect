# STY structural analyzer

```powershell
python -m unittest discover -s tools/asset_pipeline -p test_inspect_sty.py
python tools/asset_pipeline/inspect_sty.py "$env:USERPROFILE\Desktop\Wonderland Online Rhode Island" tools/output/bmg_batch tools/output/sty-report.json
```

Reports byte distributions, header and tail samples, literal resource names matched against BMG manifests (including ambiguous matches), and candidate fixed record sizes derived from possible 16-bit counters. These are hypotheses, not decoded coordinates or verified references. Numeric-only references are not yet resolved. Review report before sharing; it contains original resource names and byte samples. Keep original assets local. No Godot changes. Tests not executed here.
