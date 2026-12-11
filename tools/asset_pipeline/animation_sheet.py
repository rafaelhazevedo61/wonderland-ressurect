"""Generate local contact sheets; numeric groups are not semantic labels."""
import argparse
import json
from pathlib import Path
from PIL import Image, ImageDraw

def runs(values):
    result = []
    for value in sorted(set(values)):
        if result and value == result[-1][1] + 1:
            result[-1][1] = value
        else:
            result.append([value, value])
    return result

def analyze(report, root, output):
    root = root.resolve()
    folder = (root / report["source"]).resolve()
    if not folder.is_relative_to(root):
        raise ValueError("Invalid source")
    output.mkdir(parents=True, exist_ok=True)
    groups = report["tracks"]
    rows = {}
    for track, frames in groups.items():
        for frame in frames:
            rows.setdefault(frame["step"], {})[track] = frame
    tracks = sorted(groups, key=int)
    steps = sorted(rows)
    for page, start in enumerate(range(0, len(steps), 20)):
        subset = steps[start:start+20]
        sheet = Image.new("RGB", (80+len(tracks)*144, 36+len(subset)*120), "#26343e")
        draw = ImageDraw.Draw(sheet)
        for col, track in enumerate(tracks):
            draw.text((80+col*144, 8), "Group "+track, fill="white")
        for row, step in enumerate(subset):
            y = 36+row*120
            draw.text((8,y+10), str(step), fill="white")
            for col, track in enumerate(tracks):
                frame = rows[step].get(track)
                x = 80+col*144
                if not frame or not frame.get("file"):
                    continue
                path = (folder/frame["file"]).resolve()
                if not path.is_relative_to(folder):
                    raise ValueError("Invalid frame path")
                with Image.open(path) as original:
                    sprite = original.convert("RGBA")
                sprite.thumbnail((136,96))
                sheet.paste(sprite,(x+(144-sprite.width)//2,y),sprite)
                draw.text((x+4,y+98),frame["name"],fill="white")
        sheet.save(output/f"sheet-{page+1:03}.png")
    summary = {"semantic_status":"unverified","source":report["source"],"package":report["package"],"groups":{k:{"count":len(v),"contiguous_steps":runs(f["step"] for f in v)} for k,v in groups.items()}}
    (output/"analysis.json").write_text(json.dumps(summary,indent=2),encoding="utf-8")
    return summary

def main():
    p=argparse.ArgumentParser()
    p.add_argument("root",type=Path)
    p.add_argument("report",type=Path)
    p.add_argument("output",type=Path)
    a=p.parse_args()
    print(analyze(json.loads(a.report.read_text(encoding="utf-8")),a.root,a.output))

if __name__=="__main__":
    main()
