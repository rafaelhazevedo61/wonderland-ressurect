"""Resume batch extraction without overwriting successful exports."""
import argparse
import json
import tempfile
import time
from pathlib import Path
from decode_jma import decode

def publish(stage, target):
    for attempt in range(6):
        if target.exists():
            raise FileExistsError(str(target))
        try:
            stage.rename(target)
            return
        except PermissionError:
            if attempt == 5:
                raise
            time.sleep(0.5 * (attempt + 1))

def batch(source, output, retry_failed=False):
    source, output = source.resolve(), output.resolve()
    if not source.is_dir() or output.is_relative_to(source):
        raise ValueError("Source must be a directory and output must be outside it")
    output.mkdir(parents=True, exist_ok=True)
    report_path = output / "batch-report.json"
    previous = {}
    if retry_failed:
        previous = {e["source"]: e for e in json.loads(report_path.read_text(encoding="utf-8"))}
    report = []
    paths = sorted(p for p in source.rglob("*") if p.is_file() and p.suffix.lower() == ".jma")
    for index, path in enumerate(paths, 1):
        rel = path.relative_to(source)
        target = output / rel.parent / (rel.name + ".decoded")
        entry = {"source": rel.as_posix()}
        old = previous.get(entry["source"])
        if old and old["status"] == "ok" and (target / "manifest.json").is_file():
            report.append(old)
            print(f"[{index}/{len(paths)}] {rel} preserved", flush=True)
            continue
        print(f"[{index}/{len(paths)}] {rel} processing", flush=True)
        try:
            if target.exists():
                raise FileExistsError("Output exists; refusing to overwrite")
            target.parent.mkdir(parents=True, exist_ok=True)
            with tempfile.TemporaryDirectory(dir=target.parent) as tmp:
                stage = Path(tmp) / "sprites"
                stage.mkdir()
                def progress(done, total, frames):
                    print(f"  package {done}/{total}: {frames} frames", flush=True)
                manifest = decode(path.read_bytes(), stage, progress)
                (stage / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
                publish(stage, target)
            sprites = sum(x["file"] is not None for x in manifest)
            entry.update(status="ok", sprites=sprites, empty_frames=len(manifest)-sprites, output=target.relative_to(output).as_posix())
        except Exception as exc:
            entry.update(status="error", error=str(exc))
        report.append(entry)
        print(entry["source"], entry["status"], entry.get("error", ""), flush=True)
    # Retain old entries if a source is temporarily missing.
    seen = {e["source"] for e in report}
    report.extend(e for key, e in previous.items() if key not in seen)
    temp = report_path.with_suffix(".json.tmp")
    temp.write_text(json.dumps(report, indent=2), encoding="utf-8")
    temp.replace(report_path)
    return report

if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("source", type=Path)
    p.add_argument("output", type=Path)
    p.add_argument("--retry-failed", action="store_true")
    a = p.parse_args()
    results = batch(a.source, a.output, a.retry_failed)
    print(sum(r.get("sprites", 0) for r in results), "sprites", flush=True)
    raise SystemExit(0 if results and all(r["status"] == "ok" for r in results) else 1)
