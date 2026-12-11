import argparse
import json
from pathlib import Path
from PIL import Image

def export(source, maps):
    m=json.loads((source/"grid.json").read_text(encoding="utf-8"))
    key,w,h,c,r=(m[k] for k in ("map_id","width","height","cols","rows"))
    cells=(source/"cells.bin").read_bytes()
    if not (10000<=key<=65535 and 0<w<=20000 and 0<h<=20000 and c==w//20+1 and r==h//20+1 and len(cells)==c*r):
        raise ValueError("Invalid grid")
    with Image.open(maps/f"{key}.jpg") as im:
        if im.size!=(w,h):
            raise ValueError("Map dimensions differ")
    target=maps/f"{key}.terrain.json"
    with target.open("x",encoding="utf-8") as stream:
        json.dump(dict(width=w,height=h,cols=c,rows=r,offset=m["offset"],cells=cells.hex()),stream)
    return target

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("source",type=Path)
    p.add_argument("maps",type=Path)
    a=p.parse_args()
    print(export(a.source,a.maps))
