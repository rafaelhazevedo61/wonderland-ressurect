# Experimental map object composer

Install local dependencies:
```powershell
python -m pip install opencv-python numpy Pillow
python -m unittest discover -s tools/asset_pipeline -p test_map_object_composer.py
python tools/asset_pipeline/map_object_composer.py tools/output/wem_batch/wem-report.json tools/output/bmg_batch client/assets/generated/maps/10003.jpg tools/output/map_composition --map 10003
```

Use the native resolution map and a new output directory. Outputs: objects.png, candidate-overlay.png, composition-report.json. Matching uses masked normalized squared difference at native scale; lower error is better. The thresholds 0.035 and 0.01 separation are experimental, not calibrated probabilities. Only strong separated candidates are drawn; all best matches are reported. Uniform saturated green corners trigger a provisional exact color key. This may remove real green pixels or miss other backgrounds. Repeated objects, JPEG artifacts, occlusion, scaling and baked shadows can prevent reliable matches. WEM dimensions and type remain hypotheses. No actual scene layers or Godot changes yet; the overlay is a diagnostic, not a reconstructed map. Tests are synthetic; local execution pending.
