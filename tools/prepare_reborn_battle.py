"""Prepare a local-only Reborn battle lab from the user's recovered project."""
import argparse
import pathlib
import zipfile
import shutil

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("archive", type=pathlib.Path)
    parser.add_argument("--output", type=pathlib.Path, default=pathlib.Path("tools/output/reborn_battle_lab"))
    args = parser.parse_args()
    out = args.output.resolve()
    if out.exists():
        raise SystemExit("Output already exists; choose a fresh directory.")
    with zipfile.ZipFile(args.archive) as z:
        required = {"project.godot", "battle/battle.tscn", "battle/battle.gd", "core/game_state.gd"}
        if not required.issubset(z.namelist()):
            raise SystemExit("Archive is missing required project files.")
        for entry in z.infolist():
            p = pathlib.PurePosixPath(entry.filename)
            if p.is_absolute() or ".." in p.parts or any(":" in part or chr(92) in part for part in p.parts):
                raise SystemExit("Unsafe archive path.")
        out.mkdir(parents=True)
        for entry in z.infolist():
            p = pathlib.PurePosixPath(entry.filename)
            if p.parts[0] in {".godot", ".autoconverted", ".git"}:
                continue
            z.extract(entry, out)
    project = out / "project.godot"
    config = project.read_text(encoding="utf-8")
    config = config.replace('config/name="WLO Reborn"', 'config/name="WR Local Battle Lab"')
    config = config.replace('run/main_scene="res://scenes/main.tscn"', 'run/main_scene="res://wr_lab.tscn"')
    project.write_text(config, encoding="utf-8")
    templates = pathlib.Path(__file__).resolve().parent / "reborn_lab"
    for name in ("wr_lab.gd", "wr_lab.tscn", "wr_actions.gd"):
        shutil.copyfile(templates / name, out / name)
    print(f"Local battle lab prepared: {out}")
    print("No recovered source files should be committed or redistributed.")

if __name__ == "__main__":
    main()
