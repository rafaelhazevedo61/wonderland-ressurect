"""Compare actual character alpha coverage and candidate spatial relationships."""
import argparse
import json
from pathlib import Path
from PIL import Image, ImageChops

POINTS = [(2392,2532),(2393,2568),(2368,2430),(2454,2707)]

def diagnose(report, root, character, points=POINTS):
    alpha = character.convert("RGBA").getchannel("A")
    total = sum(alpha.getdata())
    if not total:
        raise ValueError("Empty character alpha")
    accepted = []
    pending = []
    for row in report["objects"]:
        m = row.get("match") or {}
        if not m.get("candidate"):
            pending.append(dict(name=row["name"], spatial_words=row.get("spatial_words"),
                                candidates=row.get("v3_candidates", [])))
            continue
        path = (root / row["file"]).resolve()
        if not path.is_relative_to(root.resolve()):
            raise ValueError("Unsafe sprite path")
        with Image.open(path) as im:
            mask = im.convert("RGBA").getchannel("A")
        accepted.append((row,m,mask))
    results = []
    for x,y in points:
        modes = {}
        for mode, fraction in [("original",1),("75%",.75),("50%",.5),("always",None)]:
            union = Image.new("L",alpha.size)
            names = []
            for row,m,mask in accepted:
                if fraction is not None and y+36 >= m["y"]+mask.height*fraction:
                    continue
                offset = (m["x"]-x+alpha.width//2,m["y"]-y+alpha.height//2)
                layer = Image.new("L",alpha.size)
                layer.paste(mask,offset)
                if ImageChops.multiply(layer,alpha).getbbox():
                    names.append(row["name"])
                    union = ImageChops.lighter(union,layer)
            modes[mode] = dict(coverage_percent=100*sum(ImageChops.multiply(union,alpha).getdata())/total,objects=names)
        results.append(dict(x=x,y=y,modes=modes))
    for row in pending:
        for candidate in row["candidates"]:
            candidate["nearest_accepted"] = sorted(
                [dict(name=a["name"],distance=((m["x"]-candidate["x"])**2+(m["y"]-candidate["y"])**2)**.5,
                      same_spatial_words=a.get("spatial_words")==row["spatial_words"]) for a,m,_ in accepted],
                key=lambda v:v["distance"])[:5]
    return dict(semantic_status="unverified",accepted=len(accepted),pending=pending,points=results)

def main():
    p=argparse.ArgumentParser()
    p.add_argument("report",type=Path)
    p.add_argument("character_png",type=Path)
    p.add_argument("output",type=Path)
    a=p.parse_args()
    with Image.open(a.character_png) as im:
        result=diagnose(json.loads(a.report.read_text(encoding="utf-8")),a.report.parent,im)
    with a.output.open("x",encoding="utf-8") as f:
        json.dump(result,f,indent=2)
    print(result["accepted"],"accepted;",len(result["pending"]),"pending")

if __name__=="__main__":
    main()
