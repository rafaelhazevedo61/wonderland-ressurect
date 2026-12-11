"""Extract WEM archive entries using a validated candidate index layout."""
import argparse
import collections
import json
import re
import struct
from pathlib import Path

def decode(data):
    matches=list(re.finditer(rb"\x0c([0-9]{8}\.wem)",data,re.I))
    if not matches:
        raise ValueError("No WEM index candidates")
    start=matches[0].start()
    if any(m.start()!=start+i*29 for i,m in enumerate(matches)):
        raise ValueError("Non-contiguous candidate index")
    end=start+29*len(matches)
    if end>len(data) or len(data)-end>2:
        raise ValueError("Unexpected index boundary")
    entries=[]
    names=set()
    cursor=0
    for m in matches:
        pos=m.start()
        name=m.group(1).decode("ascii").lower()
        offset,size=struct.unpack_from("<II",data,pos+21)
        if name in names or offset!=cursor or size==0 or offset+size>start:
            raise ValueError("Invalid entry: "+name)
        names.add(name)
        cursor=offset+size
        payload=data[offset:cursor]
        entries.append(dict(name=name,map_id=name[:5],offset=offset,size=size,
            index_offset=pos,unknown_index_hex=data[pos+13:pos+21].hex(),
            payload_hex=payload.hex(),bytes=list(payload),
            words16=[struct.unpack_from("<H",payload,i)[0] for i in range(0,size-1,2)],
            words32=[struct.unpack_from("<I",payload,i)[0] for i in range(0,size-3,4)]))
    if cursor!=start:
        raise ValueError("Payload boundary does not match index")
    return dict(semantic_status="unverified",index_start=start,index_end=end,
        trailer_hex=data[end:].hex(),entries=entries)

def export(data,out,map_id,bmg_root=None):
    result=decode(data)
    names=collections.defaultdict(list)
    if bmg_root:
        for p in bmg_root.rglob("manifest.json"):
            manifest=json.loads(p.read_text(encoding="utf-8"))
            if not isinstance(manifest,dict):
                continue
            for item in manifest.get("images",[]):
                names[Path(item["name"]).stem.casefold()].append(dict(
                    archive=p.parent.relative_to(bmg_root).as_posix(),file=item["file"]))
    out.mkdir(parents=True,exist_ok=False)
    groups=collections.Counter()
    sizes=collections.Counter()
    for entry in result["entries"]:
        folder=out/entry["map_id"]
        folder.mkdir(exist_ok=True)
        (folder/entry["name"]).write_bytes(bytes.fromhex(entry["payload_hex"]))
        groups[entry["map_id"]]+=1
        sizes[entry["size"]]+=1
        entry["bmg_name_candidates"]=names.get(Path(entry["name"]).stem,[])
    result.update(map_counts=dict(groups),size_counts=dict(sizes),entry_count=len(result["entries"]),
        target_map=map_id,target_entries=[e for e in result["entries"] if e["map_id"]==map_id])
    (out/"wem-report.json").write_text(json.dumps(result,indent=2),encoding="utf-8")
    print(result["entry_count"],"entries;",groups[map_id],"target map entries")

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("source",type=Path)
    p.add_argument("output",type=Path)
    p.add_argument("--map",default="10003")
    p.add_argument("--bmg-root",type=Path)
    a=p.parse_args()
    if a.output.exists() or a.output.resolve().is_relative_to(a.source.resolve().parent):
        p.error("Use a new output outside the source directory")
    if a.bmg_root and not a.bmg_root.is_dir():
        p.error("BMG root does not exist")
    export(a.source.read_bytes(),a.output,a.map,a.bmg_root)
