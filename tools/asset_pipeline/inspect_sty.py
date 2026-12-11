"""Read-only STY reconnaissance; all matches are hypotheses."""
import argparse
import collections
import json
import re
import struct
from pathlib import Path

def catalog(root):
    names=collections.defaultdict(list)
    for p in sorted(root.rglob("manifest.json")):
        data=json.loads(p.read_text(encoding="utf-8"))
        if not isinstance(data,dict) or "images" not in data:
            continue
        for f in data["images"]:
            names[f["name"].casefold()].append(dict(archive=p.parent.relative_to(root).as_posix(),index=f["index"],width=f["width"],height=f["height"]))
    return names

def inspect(data,names):
    matches=[]
    for m in re.finditer(rb"[A-Za-z0-9_-]{1,64}\.(?:bmp|png|jpg)",data,re.I):
        name=m.group().decode("ascii").casefold()
        matches.append(dict(offset=m.start(),name=name,candidates=names.get(name,[]),context=data[max(0,m.start()-16):m.end()+16].hex()))
    layouts=[]
    for offset in range(min(16,len(data)-1)):
        count=struct.unpack_from("<H",data,offset)[0]
        if count and (len(data)-offset-2)%count==0:
            stride=(len(data)-offset-2)//count
            if 4<=stride<=256:
                layouts.append(dict(count_offset=offset,count=count,stride=stride))
    return dict(size=len(data),header=data[:128].hex(),tail=data[-64:].hex(),byte_histogram=dict(collections.Counter(data)),name_matches=matches,layout_candidates=layouts,semantic_status="unverified")

def run(source,bmg,out):
    names=catalog(bmg)
    if not names:
        raise ValueError("No BMG manifests found")
    entries=[]
    for p in sorted(source.rglob("*")):
        if p.is_file() and p.suffix.lower()==".sty":
            try:
                entries.append(dict(source=p.relative_to(source).as_posix(),status="ok",**inspect(p.read_bytes(),names)))
            except OSError as exc:
                entries.append(dict(source=p.relative_to(source).as_posix(),status="error",error=str(exc)))
    report=dict(unique_bmg_names=len(names),files=entries,semantic_status="unverified")
    out.parent.mkdir(parents=True,exist_ok=True)
    with out.open("x",encoding="utf-8") as f:
        json.dump(report,f,indent=2)
    return entries

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("source",type=Path)
    p.add_argument("bmg",type=Path)
    p.add_argument("output",type=Path)
    a=p.parse_args()
    if not a.source.is_dir() or not a.bmg.is_dir() or a.output.exists() or a.output.resolve().is_relative_to(a.source.resolve()) or a.output.resolve().is_relative_to(a.bmg.resolve()):
        p.error("Invalid inputs or output; use a new report outside inputs")
    entries=run(a.source,a.bmg,a.output)
    print(f"{len(entries)} STY files inspected")
    if not entries or any(f["status"]!="ok" for f in entries):
        raise SystemExit(1)
