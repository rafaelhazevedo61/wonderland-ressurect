"""Read-only reconnaissance of potential foreground resources."""
import argparse
import collections
import json
import re
import struct
from pathlib import Path

NAME = re.compile(rb"[A-Za-z0-9_-]{1,64}\.(?:bmp|png|jpg|jpeg|sty|bmg|mmg)", re.I)
MAGICS = {"bmp": b"BM", "png": b"\x89PNG\r\n\x1a\n", "jpeg": b"\xff\xd8\xff", "jm": b"jm"}

def inspect(path, ids):
    data = path.read_bytes()
    names = []
    count = 0
    for match in NAME.finditer(data):
        count += 1
        if len(names) < 80:
            pos = match.start()
            names.append(dict(name=match.group().decode("ascii"), offset=pos,
                              context=data[max(0,pos-12):match.end()+24].hex()))
    signatures = {}
    for label, magic in MAGICS.items():
        offsets = []
        for match in re.finditer(re.escape(magic), data):
            pos = match.start()
            if label == "bmp":
                if pos+26 > len(data):
                    continue
                length, reserved, pixels, dib = struct.unpack_from("<IIII",data,pos+2)
                if reserved != 0 or dib not in (12,40,52,56,108,124) or not 14+dib <= pixels < length <= len(data)-pos:
                    continue
            offsets.append(pos)
            if len(offsets) == 32:
                break
        signatures[label] = offsets
    refs = []
    for key in ids:
        for width, fmt in ((2,"<H"),(4,"<I")):
            needle = struct.pack(fmt,key)
            n = data.count(needle)
            if n:
                offsets = []
                for match in re.finditer(re.escape(needle),data):
                    offsets.append(match.start())
                    if len(offsets)==8:
                        break
                refs.append(dict(id=key,width=width,count=n,offsets=offsets))
    return dict(size=len(data),header=data[:256].hex(),name_count=count,names=names,
                signature_samples=signatures,map_id_candidates=refs,status="unverified")

def batch(root, ids):
    files = []
    groups = collections.Counter()
    for path in sorted(root.rglob("*")):
        if not path.is_file() or path.suffix.lower() not in {".bmg",".sty",".mmg"}:
            continue
        name = path.relative_to(root).as_posix()
        try:
            entry = dict(source=name,**inspect(path,ids))
            groups[path.suffix.lower()+":"+entry["header"][:8]] += 1
        except OSError as exc:
            entry = dict(source=name,status="error",error=str(exc))
        files.append(entry)
    return dict(semantic_status="unverified",groups=dict(groups),files=files)

def main():
    p=argparse.ArgumentParser()
    p.add_argument("source",type=Path)
    p.add_argument("output",type=Path)
    p.add_argument("--ids",nargs="+",type=int,default=[10000,10003,11003])
    a=p.parse_args()
    if not a.source.is_dir() or a.output.exists() or a.output.resolve().is_relative_to(a.source.resolve()) or any(not 0<=i<=65535 for i in a.ids):
        p.error("Invalid source, output or map IDs")
    report=batch(a.source,sorted(set(a.ids)))
    a.output.parent.mkdir(parents=True,exist_ok=True)
    with a.output.open("x",encoding="utf-8") as stream:
        json.dump(report,stream,indent=2)
    print(f"{len(report['files'])} files inspected")
    if any(f["status"]=="error" for f in report["files"]):
        raise SystemExit(1)

if __name__=="__main__":
    main()
