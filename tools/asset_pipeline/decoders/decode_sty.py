"""Experimental STY tail parser. Structural hypotheses, not map placements."""
import argparse
import json
import re
import struct
from pathlib import Path

def decode(data):
    if len(data)<33:
        raise ValueError("STY too short")
    count=struct.unpack_from("<I",data,17)[0]
    start=len(data)-8-count*16
    if start<25:
        raise ValueError("Candidate tail overlaps header")
    records=[]
    for offset in range(start,len(data)-8,16):
        records.append(dict(offset=offset,values=list(struct.unpack_from("<4I",data,offset))))
    strings=[]
    for m in re.finditer(rb"[A-Za-z0-9_]{5,}",data[25:start]):
        if any(65<=c<=90 or 97<=c<=122 for c in m.group()):
            strings.append(dict(offset=25+m.start(),value=m.group().decode("ascii")))
    return dict(size=len(data),semantic_status="unverified",
                header=dict(first_byte=data[0],words=list(struct.unpack_from("<6I",data,1)),tail_count_candidate=count),
                tail_start=start,records=records,footer=list(struct.unpack_from("<2I",data,len(data)-8)),
                string_candidates=strings,unknown_body_hex=data[25:start].hex())

def batch(source,out):
    paths=[source] if source.is_file() else sorted(p for p in source.rglob("*") if p.is_file() and p.suffix.lower()==".sty")
    out.mkdir(parents=True,exist_ok=False)
    report=[]
    for p in paths:
        rel=Path(p.name) if source.is_file() else p.relative_to(source)
        try:
            result=decode(p.read_bytes())
            target=out/rel.parent/(rel.name+".json")
            target.parent.mkdir(parents=True,exist_ok=True)
            target.write_text(json.dumps(result,indent=2),encoding="utf-8")
            report.append(dict(source=rel.as_posix(),status="candidate_parsed",size=result["size"],records=len(result["records"]),tail_start=result["tail_start"],footer=result["footer"],nonzero_fourth=sum(r["values"][3]!=0 for r in result["records"]),strings=result["string_candidates"]))
        except (OSError,ValueError) as exc:
            report.append(dict(source=rel.as_posix(),status="error",error=str(exc)))
    (out/"sty-decode-report.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
    return report

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("source",type=Path)
    p.add_argument("output",type=Path)
    a=p.parse_args()
    root=a.source if a.source.is_dir() else a.source.parent
    if not a.source.exists() or a.output.exists() or a.output.resolve().is_relative_to(root.resolve()):
        p.error("Use a new output outside source directory")
    report=batch(a.source,a.output)
    print(f"{len(report)} files; {sum(f['status']=='candidate_parsed' for f in report)} candidate layouts parsed")
    if not report or any(f["status"]=="error" for f in report):
        raise SystemExit(1)
