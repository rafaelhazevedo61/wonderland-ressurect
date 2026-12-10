"""Read-only asset inventory. Python 3.10+, standard library only."""
import argparse
from collections import Counter
import hashlib
import json
import os
from pathlib import Path
import tempfile

IMAGES = {".bmp", ".png", ".jpg", ".jpeg", ".gif", ".ico"}
AUDIO = {".wav", ".ogg", ".mp3"}
LEGACY = {".sty", ".dat", ".jxa", ".jma", ".bmg", ".ani", ".jmg",
          ".jxan", ".mmg", ".bls", ".twn", ".jpc", ".mbtm", ".emg",
          ".flst", ".asd", ".ui"}

def category(ext):
    if ext in IMAGES:
        return "image_candidate"
    if ext in AUDIO:
        return "audio_candidate"
    if ext in LEGACY:
        return "legacy_unknown"
    return "other"

def inspect_file(path, root):
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        header = stream.read(32)
        digest.update(header)
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    ext = path.suffix.lower()
    return {"path": path.relative_to(root).as_posix(),
            "extension": ext, "size_bytes": path.stat().st_size,
            "sha256": digest.hexdigest(), "header_hex": header.hex(),
            "category": category(ext), "redistribution": "unverified"}

def scan(root):
    root = Path(root).resolve(strict=True)
    if not root.is_dir():
        raise ValueError("Source must be a directory")
    records, errors = [], []
    def onerror(exc):
        errors.append({"path": str(exc.filename), "error": str(exc)})
    for directory, dirs, files in os.walk(root, followlinks=False, onerror=onerror):
        dirs[:] = sorted(d for d in dirs if not (Path(directory) / d).is_symlink())
        for name in sorted(files):
            path = Path(directory) / name
            if path.is_symlink() or not path.is_file():
                continue
            try:
                records.append(inspect_file(path, root))
            except OSError as exc:
                errors.append({"path": path.relative_to(root).as_posix(), "error": str(exc)})
    records.sort(key=lambda item: item["path"])
    return {"schema_version": 1, "file_count": len(records),
            "total_bytes": sum(r["size_bytes"] for r in records),
            "extensions": dict(sorted(Counter(r["extension"] for r in records).items())),
            "categories": dict(sorted(Counter(r["category"] for r in records).items())),
            "files": records, "errors": errors}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--client", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    try:
        root = args.client.resolve(strict=True)
        output = args.output.resolve()
        if output == root or root in output.parents:
            parser.error("Output must be outside the client directory")
        if output.suffix.lower() != ".json":
            parser.error("Output must be a JSON file")
        report = scan(root)
        output.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=output.parent,
                                         delete=False) as stream:
            temp = Path(stream.name)
            try:
                json.dump(report, stream, indent=2, ensure_ascii=False)
                stream.write("\n")
            except BaseException:
                stream.close()
                temp.unlink(missing_ok=True)
                raise
        try:
            os.replace(temp, output)
        finally:
            temp.unlink(missing_ok=True)
    except (OSError, ValueError) as exc:
        parser.exit(1, f"Catalog failed: {exc}\n")
    print(f"Catalog: {report['file_count']} files; {len(report['errors'])} errors")
    for ext, count in sorted(report["extensions"].items(), key=lambda pair: (-pair[1], pair[0])):
        print(f"{ext or '(none)':12} {count:6}")
    print(f"Report: {output}")
    return 2 if report["errors"] else 0

if __name__ == "__main__":
    raise SystemExit(main())
