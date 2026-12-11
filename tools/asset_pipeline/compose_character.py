"""Compose matching local frames on a stable, shared canvas."""
import argparse
import json
from pathlib import Path
from PIL import Image, ImageDraw

def load(root, source, package):
    folder=(root/source).resolve()
    if not folder.is_relative_to(root.resolve()):
        raise ValueError("Invalid source")
    frames={}
    for f in json.loads((folder/"manifest.json").read_text(encoding="utf-8")):
        if f["package"] != package or not f.get("file"):
            continue
        name=f["source_name"].casefold()
        if name in frames:
            raise ValueError("Duplicate frame: "+name)
        path=(folder/f["file"]).resolve()
        if not path.is_relative_to(folder):
            raise ValueError("Invalid frame path")
        frames[name]=(f,path)
    if not frames:
        raise ValueError("Empty package")
    return frames

def origin(f):
    return f["x"]-f["canvas_width"]//2, f["y"]-f["canvas_height"]//2

def compose(root, layers, output):
    maps=[load(root,s,p) for s,p in layers]
    names=sorted(set.intersection(*(set(m) for m in maps)),key=lambda n:maps[0][n][0]["frame"])
    if not names:
        raise ValueError("No shared frames")
    # Symmetric bounds keep the same anchor for every pose.
    bounds=[(origin(f),f) for m in maps for n in names for f,_ in [m[n]]]
    halfw=max(max(abs(x),abs(x+f["width"])) for (x,y),f in bounds)
    halfh=max(max(abs(y),abs(y+f["height"])) for (x,y),f in bounds)
    w,h=2*halfw,2*halfh
    if not 0<w<=2048 or not 0<h<=2048:
        raise ValueError("Unsupported canvas size")
    output.mkdir(parents=True,exist_ok=False)
    manifest=[]
    for i,n in enumerate(names):
        canvas=Image.new("RGBA",(w,h))
        for m in maps:
            f,path=m[n]
            with Image.open(path) as im:
                sprite=im.convert("RGBA")
            if sprite.size!=(f["width"],f["height"]):
                raise ValueError("Sprite dimensions mismatch")
            x,y=origin(f)
            canvas.alpha_composite(sprite,(x+halfw,y+halfh))
        filename=f"{i:04d}.png"
        canvas.save(output/filename)
        manifest.append(dict(file=filename,source_name=n,package=0,frame=i,width=w,height=h,canvas_width=w,canvas_height=h,x=0,y=0,flag=0))
    (output/"manifest.json").write_text(json.dumps(manifest,indent=2),encoding="utf-8")
    for page,start in enumerate(range(0,len(manifest),48)):
        subset=manifest[start:start+48]
        sheet=Image.new("RGB",(8*128,((len(subset)+7)//8)*128),"#26343e")
        draw=ImageDraw.Draw(sheet)
        for j,f in enumerate(subset):
            x,y=(j%8)*128,(j//8)*128
            with Image.open(output/f["file"]) as im:
                sprite=im.convert("RGBA")
            sprite.thumbnail((120,104))
            sheet.paste(sprite,(x+(128-sprite.width)//2,y),sprite)
            draw.text((x+4,y+108),f["source_name"],fill="white")
        sheet.save(output/f"preview-{page+1:03}.png")
    report=dict(semantic_status="unverified",layers=layers,shared=len(names),missing=[len(m)-len(names) for m in maps],canvas=[w,h])
    (output/"composition.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
    return report

def main():
    p=argparse.ArgumentParser()
    p.add_argument("root",type=Path)
    p.add_argument("output",type=Path)
    p.add_argument("--layer",nargs=2,action="append",required=True)
    a=p.parse_args()
    print(compose(a.root,[(s,int(n)) for s,n in a.layer],a.output))

if __name__=="__main__":
    main()
