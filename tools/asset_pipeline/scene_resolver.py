"""Resolve literal resource names without inferring placements."""
import argparse
import collections
import json
import re
from pathlib import Path

def key(name):
    return Path(name.replace(chr(92),"/")).stem.casefold()

def index(root):
    names=collections.defaultdict(set)
    for p in sorted(root.rglob("manifest.json")):
        data=json.loads(p.read_text(encoding="utf-8"))
        entries=data if isinstance(data,list) else data.get("images",data.get("frames",[])) if isinstance(data,dict) else []
        if not isinstance(entries,list):
            continue
        for f in entries:
            if not isinstance(f,dict) or not f.get("file"):
                continue
            name=f.get("source_name") or f.get("name")
            if isinstance(name,str) and name:
                names[key(name)].add((p.parent.relative_to(root).as_posix(),str(f["file"])))
    return names

def resolve(report,indices,map_id):
    scenes=[]
    gaps=collections.Counter()
    counts=collections.Counter()
    for f in report:
        if f.get("status")!="candidate_parsed":
            counts["parse_error"]+=1
            continue
        refs=[]
        strings=sorted(f.get("strings",[]),key=lambda s:s["offset"])
        for a,b in zip(strings,strings[1:]):
            gaps[b["offset"]-a["offset"]]+=1
        for s in strings:
            name=s["value"]
            match=re.fullmatch(r"Map(\d+)",name,re.I)
            keys=[key(name)]
            if match:
                keys.append(match.group(1))
            candidates=sorted({(kind,folder,file) for kind,idx in indices.items() for k in keys for folder,file in idx.get(k,[])})
            status="unresolved" if not candidates else "unique_candidate" if len(candidates)==1 else "ambiguous"
            counts[status]+=1
            refs.append(dict(**s,map_id=match.group(1) if match else None,status=status,candidates=[dict(kind=k,folder=d,file=p) for k,d,p in candidates]))
        scenes.append(dict(source=f["source"],references=refs))
    return dict(semantic_status="unverified",counts=dict(counts),indexed_names={k:len(v) for k,v in indices.items()},offset_gaps=dict(gaps.most_common()),gap_pattern_candidates={str(k):v for k,v in gaps.items() if k>=116 and (k-116)%33==0},scenes=scenes,target_map=dict(id=map_id,scenes=[s for s in scenes if any(r["map_id"]==map_id for r in s["references"])]))

def main():
    p=argparse.ArgumentParser()
    p.add_argument("sty_report",type=Path)
    p.add_argument("output",type=Path)
    p.add_argument("--assets",nargs=2,action="append",required=True,metavar=("KIND","ROOT"))
    p.add_argument("--map",default="10003")
    a=p.parse_args()
    indices={}
    for kind,root in a.assets:
        root=Path(root)
        if not root.is_dir() or kind in indices or a.output.resolve().is_relative_to(root.resolve()):
            p.error("Invalid asset root, duplicate kind or output inside input")
        indices[kind]=index(root)
        print(kind,len(indices[kind]),"indexed names")
    result=resolve(json.loads(a.sty_report.read_text(encoding="utf-8")),indices,a.map)
    a.output.parent.mkdir(parents=True,exist_ok=True)
    with a.output.open("x",encoding="utf-8") as f:
        json.dump(result,f,indent=2)
    print(result["counts"],"target scenes",len(result["target_map"]["scenes"]))

if __name__=="__main__":
    main()
