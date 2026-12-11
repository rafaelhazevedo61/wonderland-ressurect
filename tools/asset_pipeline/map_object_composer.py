"""Experimental visual matching of WEM/BMG resources against a flattened map."""
import argparse
import json
import struct
from pathlib import Path
import cv2
import numpy as np
from PIL import Image, ImageDraw

def fields(entry):
    raw=bytes.fromhex(entry["payload_hex"])
    if len(raw) not in (21,22):
        raise ValueError("Unsupported WEM size")
    return dict(resource_id=struct.unpack_from("<I",raw)[0],
                dimensions=list(struct.unpack_from("<HH",raw,15)),type_candidate=raw[20])

def load_sprite(path):
    rgba=np.array(Image.open(path).convert("RGBA"))
    # Only remove a uniform, saturated green border candidate; retain original otherwise.
    rgb=rgba[:,:,:3]
    corners=rgb[[0,0,-1,-1],[0,-1,0,-1]]
    key=None
    if np.all(corners==corners[0]) and corners[0,1]>150 and int(corners[0,1])-max(int(corners[0,0]),int(corners[0,2]))>80:
        key=corners[0].tolist()
        rgba[np.all(rgb==corners[0],axis=2),3]=0
    return rgba,key

def match(scene,sprite):
    h,w=sprite.shape[:2]
    if h>scene.shape[0] or w>scene.shape[1] or min(h,w)<8:
        return None
    mask=(sprite[:,:,3]>127).astype(np.uint8)*255
    if np.count_nonzero(mask)<64:
        return None
    rgb=np.ascontiguousarray(sprite[:,:,:3])
    scores=cv2.matchTemplate(scene,rgb,cv2.TM_SQDIFF_NORMED,mask=mask)
    scores[~np.isfinite(scores)]=np.inf
    y,x=np.unravel_index(np.argmin(scores),scores.shape)
    best=float(scores[y,x])
    if not np.isfinite(best):
        return None
    scores[max(0,y-h//2):y+h//2+1,max(0,x-w//2):x+w//2+1]=np.inf
    second=float(scores.min())
    gap=second-best if np.isfinite(second) else None
    return dict(x=int(x),y=int(y),error=best,second_gap=gap,
                candidate=bool(best<=0.035 and gap is not None and gap>=0.01))

def run(report,root,map_image,out,map_id):
    scene=np.array(Image.open(map_image).convert("RGB"))
    entries=[e for e in report["entries"] if e["map_id"]==map_id]
    if not entries:
        raise ValueError("Map has no WEM entries")
    out.mkdir(parents=True,exist_ok=False)
    overlay=Image.fromarray(scene)
    draw=ImageDraw.Draw(overlay)
    sheet=Image.new("RGB",(800,160*((len(entries)+4)//5)),(45,45,45))
    labels=ImageDraw.Draw(sheet)
    results=[]
    for i,e in enumerate(entries):
        row=dict(name=e["name"],**fields(e))
        candidates=e["bmg_name_candidates"]
        row["status"]="missing" if not candidates else "ambiguous"
        if len(candidates)==1:
            c=candidates[0]
            path=(root/c["archive"]/c["file"]).resolve()
            if not path.is_relative_to(root.resolve()):
                raise ValueError("Unsafe asset path")
            try:
                sprite,key=load_sprite(path)
                h,w=sprite.shape[:2]
                row.update(status="matched_name",actual_dimensions=[w,h],dimension_match=row["dimensions"]==[w,h],chroma_key_candidate=key,asset=c)
                result=match(scene,sprite)
                row["match"]=result
                preview=Image.fromarray(sprite)
                preview.thumbnail((148,112))
                sx=(i%5)*160
                sy=(i//5)*160
                sheet.paste(preview,(sx,sy),preview)
                if result and result["candidate"]:
                    x,y=result["x"],result["y"]
                    draw.rectangle((x,y,x+w-1,y+h-1),outline="red",width=3)
                    draw.text((x,y),e["name"],fill="yellow",stroke_width=2,stroke_fill="black")
            except (OSError,cv2.error) as exc:
                row.update(status="error",error=str(exc))
        labels.text(((i%5)*160,(i//5)*160+115),e["name"],fill="white")
        labels.text(((i%5)*160,(i//5)*160+130),"type "+str(row["type_candidate"]),fill="white")
        results.append(row)
        print(i+1,len(entries),e["name"],row["status"],flush=True)
    sheet.save(out/"objects.png")
    overlay.save(out/"candidate-overlay.png")
    (out/"composition-report.json").write_text(json.dumps(dict(map_id=map_id,semantic_status="unverified",map_dimensions=[scene.shape[1],scene.shape[0]],objects=results),indent=2),encoding="utf-8")

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("wem_report",type=Path)
    p.add_argument("bmg_root",type=Path)
    p.add_argument("map_image",type=Path)
    p.add_argument("output",type=Path)
    p.add_argument("--map",default="10003")
    a=p.parse_args()
    if a.output.resolve().is_relative_to(a.bmg_root.resolve()):
        p.error("Output must be outside BMG root")
    run(json.loads(a.wem_report.read_text(encoding="utf-8")),a.bmg_root,a.map_image,a.output,a.map)
