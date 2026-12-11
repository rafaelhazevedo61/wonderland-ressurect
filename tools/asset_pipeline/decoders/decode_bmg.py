"""Extract local BMG resources without modifying original archives."""
import argparse
import io
import json
import struct
import tempfile
from pathlib import Path
from PIL import Image, ImageDraw

def records(data):
    if len(data)<2:
        raise ValueError("Missing header")
    count=struct.unpack_from("<H",data)[0]
    end=2+32*count
    if end>len(data):
        raise ValueError("Truncated table")
    for i in range(count):
        pos=2+32*i
        n=data[pos]
        offset,size=struct.unpack_from("<II",data,pos+24)
        if not 1<=n<=23 or offset<end or size<14 or offset+size>len(data):
            raise ValueError(f"Invalid record {i}")
        name=data[pos+1:pos+1+n].decode("ascii","replace")
        payload=data[offset:offset+size]
        if payload[:2]!=b"BM":
            raise ValueError(f"Invalid BMP {i}")
        yield i,name,offset,payload

def decode(source,out,key=None):
    manifest=[]
    errors=[]
    out.mkdir(parents=True,exist_ok=False)
    for i,name,offset,payload in records(source.read_bytes()):
        try:
            with Image.open(io.BytesIO(payload)) as original:
                im=original.convert("RGBA")
                if key is not None:
                    im.putdata([(r,g,b,0 if (r,g,b)==key else a) for r,g,b,a in im.getdata()])
                filename=f"{i:05d}.png"
                im.save(out/filename)
                manifest.append(dict(index=i,name=name,file=filename,offset=offset,size=len(payload),width=im.width,height=im.height))
        except (OSError,ValueError) as exc:
            errors.append(dict(index=i,name=name,error=str(exc)))
    for start in range(0,len(manifest),80):
        sheet=Image.new("RGB",(1000,800),"#303030")
        draw=ImageDraw.Draw(sheet)
        for j,f in enumerate(manifest[start:start+80]):
            x,y=(j%10)*100,(j//10)*100
            with Image.open(out/f["file"]) as im:
                im.thumbnail((96,76))
                sheet.paste(im,(x+(100-im.width)//2,y),im)
            draw.text((x+2,y+78),str(f["index"])+" "+f["name"][:12],fill="white")
        sheet.save(out/f"preview-{start//80+1:03d}.jpg",quality=85)
    result=dict(source=source.name,images=manifest,errors=errors,transparent_rgb=key)
    (out/"manifest.json").write_text(json.dumps(result,indent=2),encoding="utf-8")
    return dict(images=len(manifest),errors=errors)

def batch(source,out,key):
    paths=[source] if source.is_file() else sorted(p for p in source.rglob("*") if p.is_file() and p.suffix.lower()==".bmg")
    out.mkdir(parents=True,exist_ok=False)
    report=[]
    for p in paths:
        rel=Path(p.name) if source.is_file() else p.relative_to(source)
        target=out/rel.parent/(rel.name+".decoded")
        try:
            with tempfile.TemporaryDirectory(dir=out) as tmp:
                stage=Path(tmp)/"decoded"
                result=decode(p,stage,key)
                target.parent.mkdir(parents=True,exist_ok=True)
                stage.rename(target)
            report.append(dict(source=rel.as_posix(),status="partial" if result["errors"] else "ok",**result))
        except (OSError,ValueError) as exc:
            report.append(dict(source=rel.as_posix(),status="error",error=str(exc)))
        print(rel,report[-1]["status"],flush=True)
    (out/"bmg-report.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
    return report

def main():
    p=argparse.ArgumentParser()
    p.add_argument("source",type=Path)
    p.add_argument("output",type=Path)
    p.add_argument("--transparent-rgb",nargs=3,type=int)
    a=p.parse_args()
    root=a.source if a.source.is_dir() else a.source.parent
    if not a.source.exists() or a.output.exists() or a.output.resolve().is_relative_to(root.resolve()):
        p.error("Use a new output outside source directory")
    if a.transparent_rgb and any(not 0<=v<=255 for v in a.transparent_rgb):
        p.error("RGB must be 0..255")
    report=batch(a.source,a.output,tuple(a.transparent_rgb) if a.transparent_rgb else None)
    print(f"{len(report)} archives; {sum(f.get('images',0) for f in report)} images")
    if not report or any(f["status"]!="ok" for f in report):
        raise SystemExit(1)

if __name__=="__main__":
    main()
