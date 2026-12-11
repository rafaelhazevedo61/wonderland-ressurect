"""Read-only structural inspection of local JMG archives."""
import argparse
import json
import struct
from pathlib import Path

SIGNATURES={"jm":b"jm","ja":b"ja","png":b"\x89PNG\r\n\x1a\n","bmp":b"BM","jpeg":b"\xff\xd8\xff"}

def inspect(path):
    size=path.stat().st_size
    with path.open("rb") as stream:
        head=stream.read(256)
        stream.seek(0)
        counts={k:0 for k in SIGNATURES}
        offsets={k:[] for k in SIGNATURES}
        tail=b""
        consumed=0
        while True:
            chunk=stream.read(1024*1024)
            if not chunk:
                break
            data=tail+chunk
            base=consumed-len(tail)
            for key,magic in SIGNATURES.items():
                pos=data.find(magic)
                while pos!=-1:
                    if pos+len(magic)>len(tail):
                        counts[key]+=1
                        if len(offsets[key])<32:
                            offsets[key].append(base+pos)
                    pos=data.find(magic,pos+1)
            consumed+=len(chunk)
            tail=data[-7:]
    candidates=[]
    if len(head)>=14:
        a,b,c=struct.unpack_from("<III",head,2)
        candidates.append(dict(offset=2,values=[a,b,c],first_equals_file_size=a==size,second_within_file=14<=b<=size))
    return dict(size=size,header_hex=head.hex(),signature_hex=head[:2].hex(),header_candidates=candidates,signature_counts=counts,first_offsets=offsets,status="unverified")

def batch(root):
    paths=[root] if root.is_file() else sorted(p for p in root.rglob("*") if p.is_file() and p.suffix.lower()==".jmg")
    result=[]
    for path in paths:
        name=path.name if root.is_file() else path.relative_to(root).as_posix()
        try:
            result.append(dict(source=name,**inspect(path)))
        except OSError as exc:
            result.append(dict(source=name,status="error",error=str(exc)))
    return dict(files=result,semantic_status="unverified")

def main():
    p=argparse.ArgumentParser()
    p.add_argument("source",type=Path)
    p.add_argument("output",type=Path)
    a=p.parse_args()
    if not a.source.exists():
        p.error("Source does not exist")
    if a.output.exists():
        p.error("Output already exists; choose a new report path")
    if a.source.is_dir() and a.output.resolve().is_relative_to(a.source.resolve()):
        p.error("Output must be outside source directory")
    report=batch(a.source)
    a.output.parent.mkdir(parents=True,exist_ok=True)
    with a.output.open("x",encoding="utf-8") as stream:
        json.dump(report,stream,indent=2)
    print(f"{len(report['files'])} files inspected")
    if any(f["status"]=="error" for f in report["files"]):
        raise SystemExit(1)

if __name__=="__main__":
    main()
