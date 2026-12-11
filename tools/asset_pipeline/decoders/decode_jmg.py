import argparse
import io
import json
import re
import struct
import tempfile
from pathlib import Path
from PIL import Image, ImageDraw

def decode(source, output):
    size=source.stat().st_size
    with source.open("rb") as stream:
        head=stream.read(2)
        if len(head)!=2:
            raise ValueError("Truncated header")
        count=struct.unpack("<H",head)[0]
        end=2+32*count
        if not count or end>size:
            raise ValueError("Invalid index size")
        entries=[]
        seen=set()
        for _ in range(count):
            row=stream.read(32)
            n=row[0]
            if not 1<=n<=23:
                raise ValueError("Invalid name length")
            name=row[1:1+n].decode("ascii")
            if not re.fullmatch(r"[A-Za-z0-9_-]+[.]jpe?g",name,re.I) or name.casefold() in seen:
                raise ValueError("Invalid or duplicate name")
            seen.add(name.casefold())
            offset,length=struct.unpack_from("<II",row,24)
            if offset<end or not length or offset+length>size:
                raise ValueError("Invalid entry bounds")
            entries.append((name,offset,length))
        previous=end
        for _,offset,length in sorted(entries,key=lambda e:e[1]):
            if offset<previous:
                raise ValueError("Overlapping entries")
            previous=offset+length
        output.parent.mkdir(parents=True,exist_ok=True)
        if output.exists():
            raise FileExistsError(output)
        with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
            stage=Path(tmp)/"decoded"
            stage.mkdir()
            manifest=[]
            for name,offset,length in entries:
                stream.seek(offset)
                data=stream.read(length)
                if len(data)!=length:
                    raise ValueError("Truncated image")
                with Image.open(io.BytesIO(data)) as im:
                    if im.format!="JPEG":
                        raise ValueError("Not JPEG: "+name)
                    w,h=im.size
                    im.load()
                (stage/name).write_bytes(data)
                manifest.append(dict(file=name,offset=offset,size=length,width=w,height=h))
            (stage/"manifest.json").write_text(json.dumps(manifest,indent=2),encoding="utf-8")
            for start in range(0,len(manifest),24):
                sheet=Image.new("RGB",(960,600),"#26343e")
                draw=ImageDraw.Draw(sheet)
                for i,f in enumerate(manifest[start:start+24]):
                    x,y=i%6*160,i//6*150
                    with Image.open(stage/f["file"]) as im:
                        im.thumbnail((156,124))
                        sheet.paste(im.convert("RGB"),(x,y))
                    draw.text((x+2,y+126),f["file"],fill="white")
                sheet.save(stage/f"preview-{start//24+1:03}.png")
            stage.rename(output)
    return manifest

def main():
    p=argparse.ArgumentParser()
    p.add_argument("source",type=Path)
    p.add_argument("output",type=Path)
    a=p.parse_args()
    if not a.source.exists() or a.output.exists():
        p.error("Source must exist and output must be new")
    if a.source.is_dir() and a.output.resolve().is_relative_to(a.source.resolve()):
        p.error("Output must be outside source")
    paths=[a.source] if a.source.is_file() else sorted(p for p in a.source.rglob("*") if p.is_file() and p.suffix.lower()==".jmg")
    a.output.mkdir(parents=True)
    report=[]
    for path in paths:
        rel=Path(path.name) if a.source.is_file() else path.relative_to(a.source)
        try:
            entries=decode(path,a.output/rel.parent/(rel.name+".decoded"))
            report.append(dict(source=rel.as_posix(),status="ok",images=len(entries)))
        except (OSError,ValueError,Image.DecompressionBombError) as exc:
            report.append(dict(source=rel.as_posix(),status="error",error=str(exc)))
    (a.output/"jmg-report.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
    print(f"{sum(r.get('images',0) for r in report)} images extracted")
    if any(r["status"]=="error" for r in report):
        raise SystemExit(1)

if __name__=="__main__":
    main()
