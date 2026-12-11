import argparse
import collections
import json
import re
import struct
from pathlib import Path
from PIL import Image

HEADER=struct.Struct("<IIBIHHH")
def candidates(data):
    # Type 1 headers only; scan rather than assume unknown trailer lengths.
    end=0
    for m in re.finditer(rb"\x00\x01",data):
        pos=m.start()-7
        if pos<end or pos<0 or pos+HEADER.size>len(data):
            continue
        w,h,t,key,variant,cols,rows=HEADER.unpack_from(data,pos)
        stop=pos+HEADER.size+cols*rows
        if not (100<=w<=20000 and 100<=h<=20000 and t==1 and 10000<=key<=65535
                and cols==w//20+1 and rows==h//20+1 and stop<=len(data)):
            continue
        cells=data[pos+HEADER.size:stop]
        yield dict(offset=pos,end=stop,map_id=key,variant=variant,width=w,height=h,cols=cols,rows=rows),cells
        end=stop

def overlays(meta,cells,image,out):
    cols,rows=meta["cols"],meta["rows"]
    palette={0:(40,220,80,100),1:(240,40,40,120),2:(40,100,250,120)}
    for order in ("row","column"):
        for flip in (False,True):
            mask=Image.new("RGBA",(cols,rows))
            mask.putdata([palette.get(cells[y*cols+x if order=="row" else x*rows+y],(240,200,0,130))
                          for y in range(rows) for x in range(cols)])
            if flip:
                mask=mask.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
            mask=mask.resize((cols*20,rows*20),Image.Resampling.NEAREST).crop((0,0,meta["width"],meta["height"]))
            base=image.convert("RGBA")
            base.alpha_composite(mask)
            base.thumbnail((1600,1600))
            base.convert("RGB").save(out/f"{order}-{'flip' if flip else 'normal'}.jpg",quality=90)

def run(source,maps,out,ids):
    data=source.read_bytes()
    out.mkdir(parents=True,exist_ok=False)
    images=collections.defaultdict(list)
    for p in maps.rglob("*.jpg"):
        if p.stem.isascii() and p.stem.isdigit():
            images[int(p.stem)].append(p)
    report=[]
    for meta,cells in candidates(data):
        key=meta["map_id"]
        meta["histogram"]=dict(collections.Counter(cells))
        meta["semantic_status"]="unverified"
        report.append(meta)
        if key not in ids:
            continue
        folder=out/f"{key}-{meta['offset']}"
        folder.mkdir()
        (folder/"cells.bin").write_bytes(cells)
        (folder/"grid.json").write_text(json.dumps(meta,indent=2),encoding="utf-8")
        matches=images[key]
        if len(matches)==1:
            with Image.open(matches[0]) as im:
                if im.size==(meta["width"],meta["height"]):
                    overlays(meta,cells,im,folder)
    (out/"ground-report.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
    print(f"{len(report)} candidate grids; semantics unverified")

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("source",type=Path)
    p.add_argument("maps",type=Path)
    p.add_argument("output",type=Path)
    p.add_argument("--ids",nargs="+",type=int,default=[10000,10003])
    a=p.parse_args()
    if not a.source.is_file() or not a.maps.is_dir():
        p.error("Missing source or maps")
    if a.output.resolve().is_relative_to(a.source.parent.resolve()) or a.output.resolve().is_relative_to(a.maps.resolve()):
        p.error("Output must be outside input directories")
    run(a.source,a.maps,a.output,a.ids)
