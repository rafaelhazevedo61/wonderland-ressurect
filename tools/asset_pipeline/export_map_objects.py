"""Export accepted experimental placements, keeping assets local."""
import argparse
import json
import shutil
import tempfile
from pathlib import Path
from PIL import Image

def export(report_path, maps):
    report=json.loads(report_path.read_text(encoding="utf-8"))
    map_id=report["map_id"]
    if not isinstance(map_id,str) or not map_id.isdecimal():
        raise ValueError("Invalid map id")
    with Image.open(maps/(map_id+".jpg")) as im:
        bounds=list(im.size)
    if bounds!=report["map_dimensions"]:
        raise ValueError("Map dimensions differ")
    target=maps/(map_id+".objects")
    if target.exists():
        raise ValueError("Output already exists")
    root=report_path.parent.resolve()
    with tempfile.TemporaryDirectory(dir=maps.parent) as temp:
        stage=Path(temp)/"objects"
        stage.mkdir()
        rows=[]
        for row in report["objects"]:
            m=row.get("match") or {}
            if not m.get("candidate"):
                continue
            src=(root/row["file"]).resolve()
            if not src.is_relative_to(root):
                raise ValueError("Unsafe sprite path")
            with Image.open(src) as im:
                w,h=im.size
                if im.mode!="RGBA" or [w,h]!=row["actual_dimensions"]:
                    raise ValueError("Invalid sprite")
            x,y=m["x"],m["y"]
            if not all(isinstance(v,int) for v in (x,y)) or min(x,y)<0 or x+w>bounds[0] or y+h>bounds[1]:
                raise ValueError("Placement outside map")
            name=f"{len(rows):04d}.png"
            shutil.copyfile(src,stage/name)
            rows.append(dict(name=row["name"],file=name,x=x,y=y,width=w,height=h,depth_y=y+h,error=m["error"]))
        (stage/"manifest.json").write_text(json.dumps(dict(map_id=map_id,map_dimensions=bounds,semantic_status="unverified",objects=rows),indent=2),encoding="utf-8")
        stage.rename(target)
    return len(rows)

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("report",type=Path)
    p.add_argument("maps",type=Path)
    a=p.parse_args()
    print(export(a.report,a.maps),"objects exported")
