import argparse
import shutil
import re
from pathlib import Path
from PIL import Image

def import_maps(root, client, ids):
    target=client/"assets/generated/maps"
    sources={}
    for p in root.rglob("*.jpg"):
        if re.fullmatch(r"\d+\.jpg",p.name):
            sources.setdefault(p.stem,[]).append(p)
    selected=[]
    for key in dict.fromkeys(ids):
        matches=sources.get(key,[])
        if len(matches)!=1:
            raise ValueError(f"Map {key}: {len(matches)} matches")
        p=matches[0]
        with Image.open(p) as im:
            if im.format!="JPEG":
                raise ValueError(f"Not JPEG: {p}")
            im.verify()
        dest=target/p.name
        if dest.exists():
            raise FileExistsError(dest)
        selected.append((p,dest))
    target.mkdir(parents=True,exist_ok=True)
    for p,dest in selected:
        with p.open("rb") as src, dest.open("xb") as out:
            shutil.copyfileobj(src,out)
    return len(selected)

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("root",type=Path)
    p.add_argument("client",type=Path)
    p.add_argument("ids",nargs="+")
    a=p.parse_args()
    print(f"{import_maps(a.root,a.client,a.ids)} maps imported")
