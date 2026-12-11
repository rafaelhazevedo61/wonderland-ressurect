"""Analyze coverage and WEM word hypotheses without promoting ambiguous matches."""
import argparse
import json
from pathlib import Path
from collections import Counter
from PIL import Image

POINTS=((2392,2532),(2393,2568),(2368,2430),(2454,2707))

def coverage(rows,root,points):
    result=[]
    for x,y in points:
        hits=[]
        for row in rows:
            m=row.get("match") or {}
            if not m.get("candidate"):
                continue
            w,h=row["actual_dimensions"]
            # HUD coordinates refer to sprite center; inspect the whole nearby region.
            if not (m["x"]-50<=x<m["x"]+w+50 and m["y"]-50<=y<m["y"]+h+50):
                continue
            path=(root/row["file"]).resolve()
            if not path.is_relative_to(root.resolve()):
                raise ValueError("Unsafe sprite path")
            with Image.open(path) as im:
                alpha=im.convert("RGBA").getchannel("A")
                px,py=x-m["x"],y-m["y"]
                opaque=0<=px<w and 0<=py<h and alpha.getpixel((px,py))>127
            hits.append(dict(name=row["name"],type=row["type_candidate"],opaque_at_center=opaque,depth_y=m["y"]+h,feet_y_candidate=y+36,foreground_candidate=y+36<m["y"]+h))
        result.append(dict(x=x,y=y,nearby=hits))
    return result

def analyze(report,root):
    rows=report["objects"]
    groups={}
    for row in rows:
        groups.setdefault(str(row["type_candidate"]),[]).append(row)
    types={k:dict(total=len(v),accepted=sum(bool((r.get("match") or {}).get("candidate")) for r in v)) for k,v in groups.items()}
    comparisons=[]
    for row in rows:
        m=row.get("match") or {}
        words=row.get("spatial_words",[])
        if m.get("candidate") and len(words)==2:
            comparisons.append(dict(name=row["name"],type=row["type_candidate"],words=words,visual_xy=[m["x"],m["y"]],delta=[words[0]-m["x"],words[1]-m["y"]]))
    return dict(semantic_status="unverified",types=types,spatial_comparisons=comparisons,ambiguous=[dict(name=r["name"],match=r.get("match"),words=r.get("spatial_words")) for r in rows if not (r.get("match") or {}).get("candidate")],regression_points=coverage(rows,root,POINTS))

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("report",type=Path)
    p.add_argument("output",type=Path)
    a=p.parse_args()
    result=analyze(json.loads(a.report.read_text(encoding="utf-8")),a.report.parent.resolve())
    with a.output.open("x",encoding="utf-8") as f:
        json.dump(result,f,indent=2)
    print(result["types"])
