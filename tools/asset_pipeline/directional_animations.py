"""Generate directional profiles from the visually reviewed family 002 layout."""
import argparse
import json
from pathlib import Path
from export_godot import export

DIRECTIONS=("up","up_left","left","down_left","down","down_right","right","up_right")

def profile(manifest, source, package=0, fps=8):
    lookup={}
    for f in manifest:
        if f["package"] != package or not f.get("file"):
            continue
        name=f["source_name"].casefold()
        if name in lookup:
            raise ValueError("Duplicate frame name: "+name)
        lookup[name]=f
    animations={}
    for i,direction in enumerate(DIRECTIONS):
        for action,prefix,count in (("walk",i,4),("idle",i+8,1)):
            names=[f"{prefix:02d}-{j}.bmp" for j in range(1,count+1)]
            missing=[n for n in names if n not in lookup]
            if missing:
                raise ValueError("Missing frames: "+", ".join(missing))
            animations[action+"_"+direction]=dict(source=source,package=package,fps=fps,loop=action=="walk",frames=[lookup[n] for n in names])
    return dict(version=1,animations=animations)

def main():
    p=argparse.ArgumentParser()
    p.add_argument("root",type=Path)
    p.add_argument("source")
    p.add_argument("client",type=Path)
    p.add_argument("character")
    p.add_argument("--fps",type=float,default=8)
    p.add_argument("--package",type=int,default=0)
    a=p.parse_args()
    folder=(a.root/a.source).resolve()
    if not folder.is_relative_to(a.root.resolve()):
        p.error("Invalid source")
    data=profile(json.loads((folder/"manifest.json").read_text(encoding="utf-8")),a.source,a.package,a.fps)
    print(export(a.root,a.client,a.character,list(data["animations"].items())))

if __name__=="__main__":
    main()
