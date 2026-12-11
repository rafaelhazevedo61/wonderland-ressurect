"""Compare local sprite archives without assuming semantic layer identities."""
import argparse
import json
from pathlib import Path
from collections import defaultdict
from PIL import Image

def index(root):
    result = {}
    for path in sorted(root.rglob("manifest.json")):
        groups = defaultdict(dict)
        for f in json.loads(path.read_text(encoding="utf-8")):
            if f.get("file"):
                groups[f["package"]].setdefault(f["source_name"].casefold(), []).append(f)
        result[path.parent.relative_to(root).as_posix()] = dict(groups)
    return result

def compare(indexed, source, package):
    reference = set(indexed[source][package])
    result = []
    for name, groups in indexed.items():
        for number, frames in groups.items():
            if (name, number) == (source, package):
                continue
            shared = reference & frames.keys()
            if shared:
                result.append(dict(source=name, package=number, shared=len(shared),
                    coverage=round(len(shared)/len(reference),4),
                    similarity=round(len(shared)/len(reference | frames.keys()),4)))
    return sorted(result,key=lambda x:(-x["similarity"],-x["shared"],x["source"],x["package"]))

def compose(root, indexed, layers, name):
    images = []
    for source, package in layers:
        matches = indexed[source][package].get(name.casefold(), [])
        if len(matches) != 1:
            raise ValueError(f"Expected one matching frame in {source}:{package}")
        f = matches[0]
        path = (root/source/f["file"]).resolve()
        if not path.is_relative_to(root.resolve()):
            raise ValueError("Invalid image path")
        with Image.open(path) as im:
            sprite = im.convert("RGBA")
        if sprite.size != (f["width"], f["height"]):
            raise ValueError("Unexpected sprite dimensions")
        images.append((sprite, f["x"]-f["canvas_width"]//2, f["y"]-f["canvas_height"]//2))
    left=min(x for _,x,y in images)
    top=min(y for _,x,y in images)
    right=max(x+im.width for im,x,y in images)
    bottom=max(y+im.height for im,x,y in images)
    if right-left>4096 or bottom-top>4096:
        raise ValueError("Composite too large")
    canvas=Image.new("RGBA",(right-left,bottom-top))
    for im,x,y in images:
        canvas.alpha_composite(im,(x-left,y-top))
    return canvas

def main():
    p=argparse.ArgumentParser()
    p.add_argument("root",type=Path)
    p.add_argument("source")
    p.add_argument("package",type=int)
    p.add_argument("output",type=Path)
    p.add_argument("--layer",nargs=2,action="append",metavar=("SOURCE","PACKAGE"))
    p.add_argument("--frame")
    a=p.parse_args()
    indexed=index(a.root)
    a.output.mkdir(parents=True,exist_ok=True)
    candidates=compare(indexed,a.source,a.package)
    (a.output/"candidates.json").write_text(json.dumps(dict(source=a.source,package=a.package,semantic_status="unverified",candidates=candidates),indent=2),encoding="utf-8")
    if a.layer:
        if not a.frame:
            p.error("--frame required with --layer")
        layers=[(a.source,a.package)]+[(s,int(n)) for s,n in a.layer]
        compose(a.root,indexed,layers,a.frame).save(a.output/"composite.png")
    print(f"{len(candidates)} candidate packages")

if __name__=="__main__":
    main()
