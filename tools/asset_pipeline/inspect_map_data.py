"""Read-only map data reconnaissance; matches are not semantic proof."""
import argparse
import collections
import json
import math
import re
import struct
from pathlib import Path

NAMES={"ground.mmg","scenedata.dat","npc.dat","eve.emg"}
SUFFIXES={".bmg",".sty",".mmg"}

def map_ids(root):
    return sorted({int(p.stem) for p in root.rglob("*.jpg")
                   if p.stem.isascii() and p.stem.isdigit() and int(p.stem)<=65535})

def inspect(path, ids):
    data=path.read_bytes()
    head=data[:256]
    freq=collections.Counter(data)
    entropy=-sum((n/len(data))*math.log2(n/len(data)) for n in freq.values()) if data else 0
    matches=[]
    for width,fmt in ((2,"<H"),(4,"<I")):
        for key in ids:
            needle=struct.pack(fmt,key)
            count=data.count(needle)
            if count:
                offsets=[]
                pos=data.find(needle)
                while pos>=0 and len(offsets)<8:
                    offsets.append(pos)
                    pos=data.find(needle,pos+width)
                matches.append(dict(id=key,width=width,count=count,offsets=offsets))
    strings=[dict(offset=m.start(),value=m.group().decode("ascii")) for m in re.finditer(rb"[ -~]{5,}",data[:65536])][:40]
    return dict(size=len(data),header_hex=head.hex(),entropy=round(entropy,4),
                header_u16=[v[0] for v in struct.iter_unpack("<H",head[:len(head)//2*2])],
                header_u32=[v[0] for v in struct.iter_unpack("<I",head[:len(head)//4*4])],
                strings=strings,map_id_candidates=matches,status="unverified")

def batch(source, ids):
    files=[]
    for p in sorted(source.rglob("*")):
        if not p.is_file() or not (p.name.lower() in NAMES or p.suffix.lower() in SUFFIXES):
            continue
        try:
            files.append(dict(source=p.relative_to(source).as_posix(),**inspect(p,ids)))
        except OSError as exc:
            files.append(dict(source=p.relative_to(source).as_posix(),status="error",error=str(exc)))
    return dict(semantic_status="unverified",map_ids=ids,files=files)

def main():
    p=argparse.ArgumentParser()
    p.add_argument("source",type=Path)
    p.add_argument("maps",type=Path)
    p.add_argument("output",type=Path)
    p.add_argument("--ids",nargs="+",type=int,default=[10000,10001,10003,11003])
    a=p.parse_args()
    if not a.source.is_dir() or not a.maps.is_dir() or a.output.exists() or a.output.resolve().is_relative_to(a.source.resolve()):
        p.error("Use existing source/maps directories and a new output outside source")
    available=set(map_ids(a.maps))
    ids=sorted(set(a.ids))
    if not set(ids)<=available:
        p.error("Requested map IDs not found in extracted JPEGs")
    report=batch(a.source,ids)
    a.output.parent.mkdir(parents=True,exist_ok=True)
    with a.output.open("x",encoding="utf-8") as stream:
        json.dump(report,stream,indent=2)
    print(f"{len(report['files'])} files inspected")
    if any(f["status"]=="error" for f in report["files"]):
        raise SystemExit(1)

if __name__=="__main__":
    main()
