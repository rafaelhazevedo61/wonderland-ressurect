# WEM coverage investigation

Run from repository root. Locate the extracted 10003 directory containing individual .wem payloads and pass it as wem_root. The original client directory is scanned for filenames containing the map ID and extension counts only. No file contents from that directory are interpreted. The WEM payload report preserves raw bytes and aligned words; signature hits are hypotheses, not decoded masks.

Usage:
python tools/asset_pipeline/wem_coverage.py tools/output/map_composition_v3/composition-report.json client/assets/generated/maps/10003.terrain.json client/assets/generated/maps/10003.jpg PATH_TO_EXTRACTED_10003 PATH_TO_ORIGINAL_CLIENT tools/output/wem_coverage

Outputs: wem-coverage-report.json, coverage.png, regression-points.png. Coverage is maximum alpha over accepted placements, ignoring depth. Point coverage is a 40x80 rectangle, not an animated silhouette. Terrain lookup uses column-major layout and +36 feet offset, as in Character Lab. No placements or Godot files are modified. Missing WEM payloads are reported explicitly. Filename inventory cannot rule out additional resources inside archives. Tests: python -m unittest discover -s tools/asset_pipeline -p test_wem_coverage.py
