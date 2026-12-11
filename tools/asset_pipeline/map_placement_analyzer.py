"""Read-only reconnaissance of scene references and candidate binary fields."""
import argparse
import collections
import json
import re
import struct
from pathlib import Path

def inspect_sty(data, refs):
    blocks=[]
    for i,ref in enumerate(refs):
        offset=ref["offset"]
        name=ref["value"]
        if offset<0 or data[offset:offset+len(name)]!=name.encode("ascii"):
            raise ValueError("Reference does not match original bytes")
        end=refs[i+1]["offset"] if i+1<len(refs) else min(len(data),offset+116)
        gap=end-offset
        blocks.append(dict(name=name,offset=offset,gap=gap if i+1<len(refs) else None,
            extra_blocks_candidate=(gap-116)//33 if i+1<len(refs) and gap>=116 and (gap-116)%33==0 else None,
            before_hex=data[max(0,offset-32):offset].hex(),body_hex=data[offset:end].hex(),
            words16=[dict(relative_offset=j,value=struct.unpack_from("<h",data,offset+j)[0]) for j in range(0,min(gap,116)-1,2)]))
    return blocks

def hits(data,needle):
    return [m.start() for m in re.finditer(re.escape(needle),data)]

def inspect_binary(data,map_id):
    patterns={"ascii_map":("Map"+str(map_id)).encode(),"ascii_id":str(map_id).encode(),"uint16_le":struct.pack("<H",map_id) if map_id<=65535 else None,"uint32_le":struct.pack("<I",map_id)}
    result={}
    for name,pattern in patterns.items():
        if pattern is None:
            continue
        offsets=hits(data,pattern)
        result[name]=dict(count=len(offsets),samples=[dict(offset=o,context=data[max(0,o-24):o+len(pattern)+24].hex()) for o in offsets[:64]])
    return dict(size=len(data),header=data[:128].hex(),matches=result)

def run(source,report,map_id):
    scenes=[]
    for scene in report["scenes"]:
        refs=scene["references"]
        if not any(r.get("map_id")==str(map_id) for r in refs):
            continue
        path=source/"sty"/scene["source"]
        if not path.resolve().is_relative_to((source/"sty").resolve()):
            raise ValueError("Unsafe STY path")
        try:
            scenes.append(dict(source=scene["source"],blocks=inspect_sty(path.read_bytes(),refs)))
        except (OSError,ValueError) as exc:
            scenes.append(dict(source=scene["source"],error=str(exc)))
    binaries=[]
    for p in sorted(source.rglob("*")):
        if p.is_file() and (p.suffix.lower() in {".dat",".mmg",".emg",".map"} or p.stem==str(map_id)):
            try:
                binaries.append(dict(source=p.relative_to(source).as_posix(),**inspect_binary(p.read_bytes(),map_id)))
            except OSError as exc:
                binaries.append(dict(source=p.relative_to(source).as_posix(),error=str(exc)))
    return dict(map_id=map_id,semantic_status="unverified",scenes=scenes,binaries=binaries)

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("source",type=Path)
    p.add_argument("report",type=Path)
    p.add_argument("output",type=Path)
    p.add_argument("--map",type=int,default=10003)
    a=p.parse_args()
    if not a.source.is_dir() or not 0<=a.map<=4294967295 or a.output.exists() or a.output.resolve().is_relative_to(a.source.resolve()):
        p.error("Invalid source, map ID or output")
    result=run(a.source,json.loads(a.report.read_text(encoding="utf-8")),a.map)
    a.output.parent.mkdir(parents=True,exist_ok=True)
    with a.output.open("x",encoding="utf-8") as f:
        json.dump(result,f,indent=2)
    print(len(result["scenes"]),"STY scenes;",len(result["binaries"]),"binary files inspected")
