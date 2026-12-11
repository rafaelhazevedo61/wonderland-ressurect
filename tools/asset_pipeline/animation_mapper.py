"""Structural animation mapper. Direction and action labels require verified rules."""
import argparse
import json
import re
from pathlib import Path

PATTERN = re.compile(r"(\d+)-(\d+)\.bmp", re.I)
SLOTS = {f"{action}_{direction}" for action in ("idle","walk") for direction in ("down","up","left","right")}

def tracks(manifest, package):
    result = {}
    for frame in manifest:
        if frame["package"] != package:
            continue
        match = PATTERN.fullmatch(frame["source_name"])
        if not match:
            continue
        step, track = map(int, match.groups())
        bucket = result.setdefault(track,{})
        if step in bucket:
            raise ValueError(f"Duplicate step {step} in track {track}")
        bucket[step] = frame
    return result

def profile(source, package, grouped, rules):
    animations = {}
    for slot, rule in rules.items():
        if slot not in SLOTS:
            raise ValueError(f"Unknown slot {slot}")
        start,end = rule["start"],rule["end"]
        if end < start or end-start > 1999 or (slot.startswith("idle_") and start != end):
            raise ValueError(f"Invalid interval for {slot}")
        selected = [grouped[rule["track"]][step] for step in range(start,end+1)]
        if any(not f.get("file") for f in selected):
            raise ValueError(f"Empty frame in {slot}")
        animations[slot] = dict(source=source,package=package,fps=rule.get("fps",8),loop=slot.startswith("walk_"),frames=selected)
    return dict(version=1,animations=animations)

def main():
    p=argparse.ArgumentParser()
    p.add_argument("root",type=Path)
    p.add_argument("source")
    p.add_argument("package",type=int)
    p.add_argument("output",type=Path)
    p.add_argument("--rules",type=Path)
    a=p.parse_args()
    root=a.root.resolve()
    folder=(root/a.source).resolve()
    if not folder.is_relative_to(root):
        p.error("Invalid source")
    manifest=json.loads((folder/"manifest.json").read_text(encoding="utf-8"))
    grouped=tracks(manifest,a.package)
    if not grouped:
        p.error("No recognized tracks")
    if a.rules:
        rules=json.loads(a.rules.read_text(encoding="utf-8"))
        data=profile(a.source,a.package,grouped,rules)
    else:
        data=dict(source=a.source,package=a.package,semantic_status="unverified",tracks={str(k):[dict(step=i,frame=f["frame"],name=f["source_name"],file=f.get("file")) for i,f in sorted(v.items())] for k,v in sorted(grouped.items())})
    a.output.parent.mkdir(parents=True,exist_ok=True)
    a.output.write_text(json.dumps(data,indent=2),encoding="utf-8")
    print(a.output)

if __name__=="__main__":
    main()
