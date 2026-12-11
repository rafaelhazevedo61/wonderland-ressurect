"""Exact chroma key and diagnostic placement comparison; not verified depth."""
import argparse
import json
import struct
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from map_object_composer import fields, match

def remove_key(rgba):
    result=rgba.copy()
    mask=np.all(result[:,:,:3]==[0,255,0],axis=2)
    result[mask,3]=0
    return result,int(mask.sum())

def accepted(row):
    return bool((row.get("match") or {}).get("candidate"))

def run(report,baseline,root,map_image,out,map_id):
    with Image.open(map_image) as im:
        scene=np.array(im.convert("RGB"))
    if baseline["map_id"]!=map_id or baseline["map_dimensions"]!=[scene.shape[1],scene.shape[0]]:
        raise ValueError("Baseline map or dimensions differ")
    entries=[e for e in report["entries"] if e["map_id"]==map_id]
    if not entries:
        raise ValueError("No map entries")
    old={e["name"]:e for e in baseline["objects"]}
    if set(old)!={e["name"] for e in entries}:
        raise ValueError("Baseline resource set differs")
    out.mkdir(parents=True,exist_ok=False)
    (out/"sprites").mkdir()
    overlay=Image.fromarray(scene)
    draw=ImageDraw.Draw(overlay)
    layer=Image.new("RGBA",overlay.size)
    sheet=Image.new("RGB",(800,160*((len(entries)+4)//5)),(45,45,45))
    labels=ImageDraw.Draw(sheet)
    rows=[]
    for i,e in enumerate(entries):
        name=e["name"]
        if Path(name).name!=name:
            raise ValueError("Unsafe resource name")
        raw=bytes.fromhex(e["payload_hex"])
        row=dict(name=name,**fields(e),spatial_words=list(struct.unpack_from("<II",raw,4)),previous_match=old[name].get("match"))
        candidates=e["bmg_name_candidates"]
        row["status"]="missing" if not candidates else "ambiguous"
        sx,sy=(i%5)*160,(i//5)*160
        if len(candidates)==1:
            c=candidates[0]
            path=(root/c["archive"]/c["file"]).resolve()
            if not path.is_relative_to(root.resolve()):
                raise ValueError("Unsafe asset path")
            with Image.open(path) as im:
                sprite,removed=remove_key(np.array(im.convert("RGBA")))
            h,w=sprite.shape[:2]
            image=Image.fromarray(sprite)
            filename="sprites/"+name+".png"
            image.save(out/filename)
            result=match(scene,sprite)
            row.update(status="matched_name",asset=c,file=filename,removed_key_pixels=removed,
                       actual_dimensions=[w,h],dimension_match=row["dimensions"]==[w,h],match=result)
            if result and result["error"]<=0.035 and not result["candidate"]:
                row["review_reason"]="low_error_ambiguous"
            if accepted(row):
                x,y=result["x"],result["y"]
                layer.alpha_composite(image,(x,y))
                draw.rectangle((x,y,x+w-1,y+h-1),outline="red",width=3)
                draw.text((x,y),name,fill="yellow",stroke_width=2,stroke_fill="black")
            preview=image.copy()
            preview.thumbnail((148,112))
            sheet.paste(preview,(sx,sy),preview)
        row["comparison"]="retained" if accepted(row) and accepted(old[name]) else "gained" if accepted(row) else "lost" if accepted(old[name]) else "unresolved"
        labels.text((sx,sy+115),name,fill="white")
        labels.text((sx,sy+130),row["comparison"],fill="white")
        rows.append(row)
        print(i+1,len(entries),name,row["comparison"],flush=True)
    sheet.save(out/"objects.png")
    overlay.save(out/"candidate-overlay.png")
    layer.save(out/"candidate-layer.png")
    summary={k:sum(r["comparison"]==k for r in rows) for k in ("retained","gained","lost","unresolved")}
    (out/"composition-report.json").write_text(json.dumps(dict(map_id=map_id,semantic_status="unverified",map_dimensions=list(overlay.size),summary=summary,objects=rows),indent=2),encoding="utf-8")
    print(summary)

if __name__=="__main__":
    p=argparse.ArgumentParser()
    for name in ("wem_report","baseline","bmg_root","map_image","output"):
        p.add_argument(name,type=Path)
    p.add_argument("--map",default="10003")
    a=p.parse_args()
    if a.output.resolve().is_relative_to(a.bmg_root.resolve()):
        p.error("Output must be outside BMG root")
    run(json.loads(a.wem_report.read_text(encoding="utf-8")),json.loads(a.baseline.read_text(encoding="utf-8")),a.bmg_root,a.map_image,a.output,a.map)
