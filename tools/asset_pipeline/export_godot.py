"""Convert manually selected local sprite sequences to Godot 4 resources."""
import argparse
import json
import math
import re
import tempfile
import time
from pathlib import Path
from PIL import Image

def identifier(value):
    if not re.fullmatch(r"[a-z][a-z0-9_]{0,63}", value):
        raise ValueError("Use lowercase identifiers: letters, digits, underscores")
    return value

def publish(stage, target):
    for attempt in range(6):
        if target.exists():
            raise FileExistsError(target)
        try:
            stage.rename(target)
            return
        except PermissionError as exc:
            if attempt == 5:
                raise PermissionError("Cannot publish character; close Godot and Explorer, then retry") from exc
            time.sleep(0.5 * (attempt + 1))

def export(root, client, character, selections):
    character = identifier(character)
    root, client = root.resolve(), client.resolve()
    if not (client / "project.godot").is_file():
        raise ValueError("Godot project not found")
    parent = client / "assets" / "generated"
    parent.mkdir(parents=True, exist_ok=True)
    target = parent / character
    if target.exists():
        raise FileExistsError(target)
    animations = []
    names = set()
    for name, selection in selections:
        name = identifier(name)
        if name in names:
            raise ValueError("Duplicate animation")
        names.add(name)
        data = selection if isinstance(selection, dict) else json.loads(selection.read_text(encoding="utf-8-sig"))
        fps = float(data["fps"])
        if not math.isfinite(fps) or not 1 <= fps <= 30:
            raise ValueError("Invalid FPS")
        folder = (root / data["source"]).resolve()
        if not folder.is_relative_to(root):
            raise ValueError("Invalid source")
        manifest = json.loads((folder / "manifest.json").read_text(encoding="utf-8"))
        lookup = {(m["package"],m["frame"]):m for m in manifest}
        frames = [lookup[(data["package"], f["frame"])] for f in data["frames"]]
        if not frames or len(frames)>2000:
            raise ValueError("Invalid frame count")
        animations.append((name,fps,bool(data["loop"]),folder,frames))
    if not animations:
        raise ValueError("No animations")
    all_frames = [f for _,_,_,_,frames in animations for f in frames]
    # Experimental origin: center of original canvas, preserving frame offsets.
    def placement(f):
        return (int(f["x"])-int(f["canvas_width"])//2,
                int(f["y"])-int(f["canvas_height"])//2)
    nonempty = [f for f in all_frames if f.get("file")]
    if not nonempty:
        raise ValueError("All frames empty")
    rx = max(max(abs(placement(f)[0]),abs(placement(f)[0]+f["width"])) for f in nonempty)
    ry = max(max(abs(placement(f)[1]),abs(placement(f)[1]+f["height"])) for f in nonempty)
    w,h = max(2,2*rx),max(2,2*ry)
    if w>4096 or h>4096:
        raise ValueError("Canvas too large")
    with tempfile.TemporaryDirectory(prefix='.wr-export-', dir=client.parent) as tmp:
        stage=Path(tmp)/character
        stage.mkdir()
        resources, entries = [], []
        for name,fps,loop,folder,frames in animations:
            refs=[]
            for i,f in enumerate(frames):
                filename=f"{name}_{i:04d}.png"
                canvas=Image.new("RGBA",(w,h))
                if f.get("file"):
                    path=(folder/f["file"]).resolve()
                    if not path.is_relative_to(root) or path.suffix.lower()!=".png":
                        raise ValueError("Invalid image path")
                    with Image.open(path) as im:
                        if im.size!=(f["width"],f["height"]):
                            raise ValueError("Image dimensions mismatch")
                        x,y=placement(f)
                        canvas.paste(im.convert("RGBA"),(rx+x,ry+y))
                canvas.save(stage/filename)
                rid=str(len(resources)+1)
                resources.append(f'[ext_resource type="Texture2D" path="res://assets/generated/{character}/{filename}" id="{rid}"]')
                refs.append('{"duration": 1.0, "texture": ExtResource("'+rid+'")}')
            entries.append('{"frames": ['+", ".join(refs)+'], "loop": '+str(loop).lower()+', "name": &"'+name+'", "speed": '+str(fps)+'}')
        (stage/"frames.tres").write_text('[gd_resource type="SpriteFrames" load_steps='+str(len(resources)+1)+' format=3]\n\n'+"\n".join(resources)+'\n\n[resource]\nanimations = ['+",\n".join(entries)+']\n',encoding="utf-8")
        (stage/"preview.tscn").write_text('[gd_scene load_steps=2 format=3]\n\n[ext_resource type="SpriteFrames" path="res://assets/generated/'+character+'/frames.tres" id="1"]\n\n[node name="Preview" type="Node2D"]\n\n[node name="Character" type="AnimatedSprite2D" parent="."]\ntexture_filter = 1\nposition = Vector2(640, 360)\nscale = Vector2(3, 3)\nsprite_frames = ExtResource("1")\nanimation = &"'+animations[0][0]+'"\nautoplay = "'+animations[0][0]+'"\n',encoding="utf-8")
        publish(stage, target)
    return target

def main():
    p=argparse.ArgumentParser()
    p.add_argument("root",type=Path)
    p.add_argument("client",type=Path)
    p.add_argument("character")
    group=p.add_mutually_exclusive_group(required=True)
    group.add_argument("--animation",nargs=2,action="append",metavar=("NAME","JSON"))
    group.add_argument("--profile",type=Path)
    a=p.parse_args()
    if a.profile:
        profile=json.loads(a.profile.read_text(encoding="utf-8-sig"))
        if profile.get("version") != 1:
            p.error("Unsupported profile version")
        selections=list(profile["animations"].items())
    else:
        selections=[(n,Path(f)) for n,f in a.animation]
    print(export(a.root,a.client,a.character,selections))

if __name__=="__main__":
    main()
