"""Conservative second-pass visual matching; original depth remains unknown."""
import argparse
import copy
import json
import shutil
from pathlib import Path
import cv2
import numpy as np
from PIL import Image, ImageDraw
from analyze_occlusion import POINTS

def candidates(scene, sprite):
    h,w=sprite.shape[:2]
    mask=(sprite[:,:,3]>127).astype(np.uint8)*255
    if h>scene.shape[0] or w>scene.shape[1] or min(h,w)<8 or np.count_nonzero(mask)<64:
        return []
    rgb=np.ascontiguousarray(sprite[:,:,:3])
    scores=cv2.matchTemplate(scene,rgb,cv2.TM_SQDIFF_NORMED,mask=mask)
    scores[~np.isfinite(scores)]=np.inf
    result=[]
    for _ in range(5):
        y,x=np.unravel_index(np.argmin(scores),scores.shape)
        error=float(scores[y,x])
        if not np.isfinite(error):
            break
        patch=scene[y:y+h,x:x+w].astype(np.float32)
        diff=np.abs(patch-rgb.astype(np.float32))[mask>0]
        result.append(dict(x=int(x),y=int(y),error=error,mae=float(diff.mean()/255),within_24=float(np.mean(np.max(diff,axis=1)<=24))))
        scores[max(0,y-h//2):y+h//2+1,max(0,x-w//2):x+w//2+1]=np.inf
    return result

def promote(options, dimension_match):
    if not dimension_match or len(options)<2:
        return False
    a,b=options[:2]
    return a["error"]<=0.0015 and b["error"]-a["error"]>=0.004 and a["mae"]<=0.025 and a["within_24"]>=0.95

def coverage(rows, sprites, size):
    layer=Image.new("RGBA",size)
    for row in rows:
        m=row.get("match") or {}
        if m.get("candidate"):
            layer.alpha_composite(sprites[row["name"]],(m["x"],m["y"]))
    return layer.getchannel("A")

def probe(rows,sprites,size):
    result=[]
    for x,y in POINTS:
        # Approximate 40x80 character rectangle, not actual animated silhouette.
        left,top,right,bottom=x-20,y-40,x+20,y+40
        if left<0 or top<0 or right>size[0] or bottom>size[1]:
            continue
        active=[r for r in rows if (r.get("match") or {}).get("candidate") and y+36<r["match"]["y"]+r["actual_dimensions"][1]]
        mask=coverage(active,sprites,size)
        result.append(dict(x=x,y=y,rectangle_coverage=float(np.mean(np.asarray(mask.crop((left,top,right,bottom)))>127))))
    return result

def run(baseline_path,map_path,out):
    baseline=json.loads(baseline_path.read_text(encoding="utf-8"))
    with Image.open(map_path) as im:
        scene=np.array(im.convert("RGB"))
    size=(scene.shape[1],scene.shape[0])
    if list(size)!=baseline["map_dimensions"]:
        raise ValueError("Map dimensions differ")
    root=baseline_path.parent.resolve()
    if out.resolve().is_relative_to(root):
        raise ValueError("Use separate output directory")
    rows=copy.deepcopy(baseline["objects"])
    sprites={}
    for row in rows:
        if not row.get("file"):
            continue
        path=(root/row["file"]).resolve()
        if not path.is_relative_to(root):
            raise ValueError("Unsafe sprite path")
        with Image.open(path) as im:
            sprites[row["name"]]=im.convert("RGBA")
    before=probe(rows,sprites,size)
    out.mkdir(parents=True,exist_ok=False)
    (out/"sprites").mkdir()
    for i,row in enumerate(rows):
        name=row["name"]
        old=row.get("match") or {}
        row["comparison"]="retained" if old.get("candidate") else "unresolved"
        if name not in sprites:
            continue
        filename=f"sprites/{i:04d}.png"
        sprites[name].save(out/filename)
        row["file"]=filename
        if not old.get("candidate"):
            options=candidates(scene,np.asarray(sprites[name]))
            row["v3_candidates"]=options
            if promote(options,row.get("dimension_match",False)):
                row["match"]=dict(**options[0],second_gap=options[1]["error"]-options[0]["error"],candidate=True)
                row["comparison"]="gained"
        print(name,row["comparison"],flush=True)
    mask=coverage(rows,sprites,size)
    mask.save(out/"coverage.png")
    overlay=Image.fromarray(scene)
    draw=ImageDraw.Draw(overlay)
    for row in rows:
        m=row.get("match") or {}
        if m.get("candidate"):
            x,y=m["x"],m["y"]
            w,h=row["actual_dimensions"]
            draw.rectangle((x,y,x+w-1,y+h-1),outline="cyan" if row["comparison"]=="gained" else "red",width=3)
    overlay.save(out/"candidate-overlay.png")
    summary={k:sum(r["comparison"]==k for r in rows) for k in ("retained","gained","unresolved")}
    report=dict(**{k:v for k,v in baseline.items() if k not in ("objects","summary")},objects=rows,summary=summary,regression_before=before,regression_after=probe(rows,sprites,size))
    (out/"composition-report.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
    print(summary)

if __name__=="__main__":
    p=argparse.ArgumentParser()
    for name in ("baseline","map_image","output"):
        p.add_argument(name,type=Path)
    a=p.parse_args()
    run(a.baseline,a.map_image,a.output)
