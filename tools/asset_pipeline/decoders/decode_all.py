"""Batch extraction with per-file isolation and a JSON report."""
import argparse
import json
import tempfile
from pathlib import Path
from decode_jma import decode

def batch(source, output):
    source, output = source.resolve(), output.resolve()
    if not source.is_dir() or output.is_relative_to(source):
        raise ValueError("Source must be a directory and output must be outside it")
    output.mkdir(parents=True, exist_ok=True)
    report = []
    for path in sorted(source.rglob("*")):
        if not path.is_file() or path.suffix.lower() != ".jma":
            continue
        rel = path.relative_to(source)
        target = output / rel.parent / (rel.name + ".decoded")
        entry = {"source": rel.as_posix()}
        try:
            if target.exists():
                raise FileExistsError("Output exists; use a fresh output directory")
            target.parent.mkdir(parents=True, exist_ok=True)
            with tempfile.TemporaryDirectory(dir=target.parent) as tmp:
                stage = Path(tmp) / "sprites"
                stage.mkdir()
                manifest = decode(path.read_bytes(), stage)
                (stage / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
                stage.rename(target)
            entry.update(status="ok", sprites=len(manifest), output=target.relative_to(output).as_posix())
        except Exception as exc:
            entry.update(status="error", error=str(exc))
        report.append(entry)
        print(entry["source"], entry["status"])
    (output / "batch-report.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    return report

if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("source", type=Path)
    p.add_argument("output", type=Path)
    a = p.parse_args()
    results = batch(a.source, a.output)
    print(sum(r.get("sprites", 0) for r in results), "sprites")
    raise SystemExit(0 if results and all(r["status"] == "ok" for r in results) else 1)
