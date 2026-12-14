"""Read-only candidate WEM header decoder; no rendering assumptions."""
import argparse
import hashlib
import json
import struct
from pathlib import Path

HEADER = struct.Struct("<IiiBHHHBB")
FIELDS = ("bmp_id", "dx", "dy", "frames", "interval", "width", "height", "alpha", "mode")


def decode(raw):
    if len(raw) < HEADER.size:
        raise ValueError("Truncated WEM header")
    result = dict(zip(FIELDS, HEADER.unpack_from(raw)))
    result.update(size=len(raw), trailing_hex=raw[HEADER.size:].hex(),
                  semantic_status="candidate")
    result["warnings"] = [name for name in ("frames", "width", "height") if not result[name]]
    return result


def resolve(ground, root):
    ids = sorted({int(o["wem_id"]) for o in ground["objects"]})
    index = {}
    for p in sorted(root.rglob("*")):
        if p.is_file() and p.suffix.lower() == ".wem" and p.stem.isascii() and p.stem.isdigit():
            index.setdefault(int(p.stem), []).append(p)
    resources = {}
    for key in ids:
        paths = index.get(key, [])
        entry = {"status": "missing", "paths": [p.relative_to(root).as_posix() for p in paths]}
        if paths:
            payloads = [p.read_bytes() for p in paths]
            hashes = {hashlib.sha256(raw).hexdigest() for raw in payloads}
            if len(hashes) != 1:
                entry["status"] = "ambiguous"
            else:
                try:
                    entry.update(status="decoded", metadata=decode(payloads[0]), sha256=next(iter(hashes)))
                except ValueError as exc:
                    entry.update(status="invalid", error=str(exc))
        resources[str(key)] = entry
    placements = [dict(o, resource_status=resources[str(int(o["wem_id"]))]["status"]) for o in ground["objects"]]
    counts = {s: sum(e["status"] == s for e in resources.values()) for s in ("decoded", "missing", "ambiguous", "invalid")}
    return dict(map_id=ground["map_id"], resource_count=len(ids), counts=counts,
                resources=resources, placements=placements, placement_count=len(placements))


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("ground", type=Path)
    p.add_argument("wem_root", type=Path)
    p.add_argument("output", type=Path)
    a = p.parse_args()
    if not a.wem_root.is_dir() or a.output.resolve().is_relative_to(a.wem_root.resolve()):
        p.error("Use an existing WEM directory and output outside it")
    report = resolve(json.loads(a.ground.read_text(encoding="utf-8")), a.wem_root)
    a.output.parent.mkdir(parents=True, exist_ok=True)
    with a.output.open("x", encoding="utf-8") as f:
        json.dump(report, f, indent=2)
    print(report["counts"], "placements:", report["placement_count"])


if __name__ == "__main__":
    main()
