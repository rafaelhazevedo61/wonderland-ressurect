"""Experimental metadata extraction; no verified placement semantics."""
import argparse
import json
import re
import struct
from pathlib import Path

def wem(data):
    records=[]
    for m in re.finditer(rb"(?<![0-9])([0-9]{5})([0-9]{3})\.wem",data,re.I):
        pos=m.start()
        records.append(dict(map_id=int(m.group(1)),name=m.group().decode("ascii"),offset=pos,
            context_hex=data[max(0,pos-16):pos+len(m.group())+32].hex()))
    gaps={}
    for a,b in zip(records,records[1:]):
        gap=str(b["offset"]-a["offset"])
        gaps[gap]=gaps.get(gap,0)+1
    return dict(size=len(data),records=records,offset_gaps=gaps)

def points(report):
    result=[]
    for scene in report["scenes"]:
        for block in scene.get("blocks",[]):
            raw=bytes.fromhex(block["body_hex"])
            name=block["name"]
            start=21 if name.lower().startswith("map") else 45 if re.fullmatch(r"[SE]\d+",name,re.I) else None
            if start is None:
                continue
            for offset in range(start,len(raw)-7,33):
                x,y=struct.unpack_from("<ii",raw,offset)
                if x or y:
                    result.append(dict(source=scene["source"],name=name,offset=block["offset"]+offset,x=x,y=y))
    return result

def overlay(image,output,coords):
    from PIL import Image,ImageDraw
    with Image.open(image) as original:
        im=original.convert("RGB")
    draw=ImageDraw.Draw(im)
    outside=[]
    for i,p in enumerate(coords,1):
        x,y=p["x"],p["y"]
        if not (0<=x<im.width and 0<=y<im.height):
            outside.append(i)
            continue
        draw.ellipse((x-9,y-9,x+9,y+9),outline="red",width=3)
        draw.text((x+12,y),str(i),fill="yellow",stroke_width=2,stroke_fill="black")
    im.save(output)
    return dict(width=im.width,height=im.height,outside=outside)

def main():
    p=argparse.ArgumentParser()
    p.add_argument("wem",type=Path)
    p.add_argument("placement_report",type=Path)
    p.add_argument("output",type=Path)
    p.add_argument("--image",type=Path)
    a=p.parse_args()
    report=json.loads(a.placement_report.read_text(encoding="utf-8"))
    meta=wem(a.wem.read_bytes())
    coords=points(report)
    groups={}
    for record in meta["records"]:
        groups.setdefault(str(record["map_id"]),[]).append(record)
    a.output.mkdir(parents=True,exist_ok=False)
    result=dict(semantic_status="unverified",map_id=report["map_id"],wem_size=meta["size"],wem_offset_gaps=meta["offset_gaps"],wem_groups=groups,coordinate_candidates=coords)
    if a.image:
        result["overlay"]=overlay(a.image,a.output/"candidate-overlay.png",coords)
    (a.output/"metadata-report.json").write_text(json.dumps(result,indent=2),encoding="utf-8")
    print(len(meta["records"]),"WEM name candidates;",len(coords),"coordinate candidates")

if __name__=="__main__":
    main()
