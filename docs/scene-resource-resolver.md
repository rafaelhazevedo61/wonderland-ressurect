# Scene resource resolver

```powershell
python -m unittest discover -s tools/asset_pipeline -p test_scene_resolver.py
python tools/asset_pipeline/scene_resolver.py tools/output/sty_batch/sty-decode-report.json tools/output/scene-resource-report.json --assets bmg tools/output/bmg_batch --assets jma tools/output/jma_batch
```

Add `--assets jmg PATH` using the actual local JMG extraction directory. The index supports list manifests and dictionaries with images or frames lists containing file and name/source_name fields. An empty index means no compatible named entries were found, not proof of absent resources. Map references also try the numeric stem. Exact case-insensitive stem matches are candidates, not verified links. Offset gaps matching 116 + 33*n are hypotheses only. No coordinates or rendering changes. Output must not exist. Review local report before sharing. Tests added, execution pending.
