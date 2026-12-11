"""Read-only diagnostics; no inferred WEM semantics or asset modifications."""
import argparse
import json
import struct
from collections import Counter
from pathlib import Path
from PIL import Image, ImageDraw, ImageChops

POINTS = [(2392,2532),(2393,2568),(2368,2430),(2454,2707),(2394,2488),(2072,2380),(2673,2169)]

def terrain_at(grid,x,y):
    if not (0<=x<grid["width"] and 0<=y<grid["height"]):
        return -1
    return grid["decoded"][int(x//20)*grid["rows"]+int(y//20)]

def payload_info(data):
    return dict(size=len(data),hex=data.hex(),words16=[struct.unpack_from("<H",data,i)[0] for i in range(0,len(data)-1,2)],words32=[struct.unpack_from("<I",data,i)[0] for i in range(0,len(data)-3,4)],signatures={k:[i for i in range(len(data)) if data.startswith(v,i)] for k,v in [("bmp",b"BM"),("png",b"\x89PNG"),("jpeg",b"\xff\xd8\xff")]})

def run(report_path,terrain_path,map_path,wem_root,client_root,out):
    report=json.loads(report_path.read_text(encoding="utf-8"))
    grid=json.loads(terrain_path.read_text(encoding="utf-8"))
    grid["decoded"]=bytes.fromhex(grid["cells"])
    size=tuple(report["map_dimensions"])
    if size!=(grid["width"],grid["height"]) or grid["cols"]!=size[0]//20+1 or grid["rows"]!=size[1]//20+1 or len(grid["decoded"])!=grid["cols"]*grid["rows"]:
        raise ValueError("Terrain dimensions mismatch")
    with Image.open(map_path) as im:
        scene=im.convert("RGB")
    if scene.size!=size:
        raise ValueError("Map dimensions mismatch")
    root=report_path.parent.resolve()
    union=Image.new("L",size)
    rows=[]
    groups={}
    for row in report["objects"]:
        name=row["name"]
        if Path(name).name!=name:
            raise ValueError("Unsafe WEM name")
        raw=wem_root/name
        info=dict(name=name,type=row.get("type_candidate"),match=row.get("match"),candidates=row.get("v3_candidates",[]),payload=payload_info(raw.read_bytes()) if raw.is_file() else None)
        if row.get("file"):
            path=(root/row["file"]).resolve()
            if not path.is_relative_to(root):
                raise ValueError("Unsafe sprite path")
            with Image.open(path) as im:
                rgba=im.convert("RGBA")
            alpha=rgba.getchannel("A")
            hist=alpha.histogram()
            info["alpha"]=dict(transparent=hist[0],partial=sum(hist[1:255]),opaque=hist[255],bounds=alpha.getbbox())
            m=row.get("match") or {}
            if m.get("candidate"):
                layer=Image.new("L",size)
                layer.paste(alpha,(m["x"],m["y"]))
                union=ImageChops.lighter(union,layer)
        rows.append(info)
        groups.setdefault(str(info["type"]),[]).append(info)
    points=[]
    overlay=scene.copy()
    draw=ImageDraw.Draw(overlay)
    for x,y in POINTS:
        box=(x-20,y-40,x+20,y+40)
        hist=union.crop(box).histogram()
        points.append(dict(x=x,y=y,feet_terrain=terrain_at(grid,x,y+36),rectangle_coverage_percent=100*sum(hist[128:])/sum(hist),center_alpha=union.getpixel((x,y)) if 0<=x<size[0] and 0<=y<size[1] else None))
        draw.rectangle(box,outline="cyan",width=3)
        draw.text((x+22,y),str(len(points)),fill="white",stroke_width=2,stroke_fill="black")
    map_id=map_path.stem
    related=[]
    extensions=Counter()
    for p in client_root.rglob("*"):
        if p.is_file():
            extensions[p.suffix.lower()]+=1
            if map_id in p.stem:
                related.append(dict(path=p.relative_to(client_root).as_posix(),size=p.stat().st_size))
    summary={k:dict(count=len(v),payload_sizes=dict(Counter(str(r["payload"]["size"]) for r in v if r["payload"])),missing_payloads=sum(r["payload"] is None for r in v)) for k,v in groups.items()}
    out.mkdir(parents=True,exist_ok=False)
    union.save(out/"coverage.png")
    overlay.save(out/"regression-points.png")
    (out/"wem-coverage-report.json").write_text(json.dumps(dict(semantic_status="unverified",types=summary,objects=rows,points=points,related_filenames=related,extensions=dict(extensions)),indent=2),encoding="utf-8")
    print(len(rows),"objects;",len(points),"points;",len(related),"related filenames")

if __name__=="__main__":
    p=argparse.ArgumentParser()
    for name in ("report","terrain","map_image","wem_root","client_root","output"):
        p.add_argument(name,type=Path)
    a=p.parse_args()
    if not a.wem_root.is_dir() or not a.client_root.is_dir() or a.output.resolve().is_relative_to(a.client_root.resolve()):
        p.error("Check input directories and use output outside original client")
    run(a.report,a.terrain,a.map_image,a.wem_root,a.client_root,a.output)
