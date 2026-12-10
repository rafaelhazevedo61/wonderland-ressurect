"""Experimental JXA structural decoder; byte semantics remain unknown."""
import argparse
import json
import struct
from pathlib import Path

def decode(data):
    if len(data) < 14 or data[:2] != b"jx":
        raise ValueError("Invalid JXA signature")
    size, offset, count = struct.unpack_from("<III", data, 2)
    if size != len(data) or offset != 14 or size != offset + count * 80:
        raise ValueError("Unsupported JXA layout")
    return {"size": size, "record_count": count, "record_size": 80,
            "records": [{"package_candidate": i, "offset": offset+i*80,
                         "values": list(data[offset+i*80:offset+(i+1)*80])}
                        for i in range(count)]}

def inspect(source, jma=None):
    result = decode(source.read_bytes())
    result["source"] = source.name
    if jma is not None:
        with jma.open("rb") as stream:
            header = stream.read(14)
        if len(header) != 14 or header[:2] != b"ja":
            raise ValueError("Invalid paired JMA header")
        size, offset, count = struct.unpack_from("<III", header, 2)
        if size != jma.stat().st_size or not 14+count*28 <= offset <= size:
            raise ValueError("Invalid paired JMA layout")
        result["jma"] = {"source": jma.name, "package_count": count,
                         "count_matches": count == result["record_count"]}
    return result

def batch(source, output):
    source, output = source.resolve(), output.resolve()
    if not source.is_dir() or output.is_relative_to(source):
        raise ValueError("Output must be outside source directory")
    output.mkdir(parents=True, exist_ok=True)
    files = sorted(p for p in source.rglob("*") if p.is_file())
    pairs = {}
    for p in files:
        if p.suffix.lower() == ".jma":
            pairs.setdefault(p.stem.casefold(), []).append(p)
    report = []
    for p in files:
        if p.suffix.lower() != ".jxa":
            continue
        rel = p.relative_to(source)
        entry = {"source": rel.as_posix()}
        try:
            matches = pairs.get(p.stem.casefold(), [])
            local = [m for m in matches if m.parent == p.parent]
            candidates = local or matches
            result = inspect(p, candidates[0] if len(candidates)==1 else None)
            result["pair_status"] = "paired" if len(candidates)==1 else "ambiguous" if candidates else "missing"
            target = output / rel.parent / (rel.name+".json")
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(json.dumps(result, indent=2), encoding="utf-8")
            entry.update(status="ok", records=result["record_count"], pair_status=result["pair_status"], count_matches=result.get("jma",{}).get("count_matches"))
        except (ValueError, OSError) as exc:
            entry.update(status="error", error=str(exc))
        report.append(entry)
        print(entry, flush=True)
    (output/"jxa-report.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
    return report

if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("source", type=Path)
    p.add_argument("output", type=Path)
    a = p.parse_args()
    report = batch(a.source,a.output)
    raise SystemExit(0 if report and all(r["status"]=="ok" for r in report) else 1)
