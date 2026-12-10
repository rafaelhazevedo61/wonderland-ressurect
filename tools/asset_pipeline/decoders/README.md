# Experimental JMA decoder
Python 3.10+. Install dependencies with python -m pip install -r tools/asset_pipeline/decoders/requirements.txt.
Single file: python tools/asset_pipeline/decoders/decode_jma.py SOURCE OUTPUT
Batch: python tools/asset_pipeline/decoders/decode_all.py SOURCE_DIRECTORY OUTPUT_DIRECTORY
Use a fresh output directory under tools/output. Batch continues on unsupported files, writes batch-report.json and exits nonzero on errors or no inputs. Each successful file has PNGs and manifest.json.
Validated by user on two samples (216 and 16 sprites). Other variants, palette transparency and JXA animations remain experimental or unsupported. Use authorized assets only; do not commit original or extracted assets.
