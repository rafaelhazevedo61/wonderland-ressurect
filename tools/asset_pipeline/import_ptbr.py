import argparse
import json
from pathlib import Path

def main():
    p = argparse.ArgumentParser()
    p.add_argument("export", type=Path)
    p.add_argument("--locale", type=Path, default=Path("client/data/pt_br.json"))
    p.add_argument("--apply", action="store_true")
    args = p.parse_args()
    source = json.loads(args.export.read_text(encoding="utf-8-sig"))
    locale = json.loads(args.locale.read_text(encoding="utf-8"))
    for category in ("npc_names", "talk_ids"):
        target = locale.setdefault(category, {})
        records = source[category]
        for key, row in records.items():
            value = row.get("pt_br", "")
            if not isinstance(value, str):
                raise ValueError(f"Invalid translation: {category}/{key}")
            if value.strip():
                target[key] = value.strip()
        count = sum(bool(target.get(key, "").strip()) for key in records)
        print(f"{category}: {count}/{len(records)} ({100*count/max(1,len(records)):.2f}%) by ID")
    if args.apply:
        args.locale.write_text(json.dumps(locale, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")
    else:
        print("Preview only; use --apply to save.")

if __name__ == "__main__":
    main()
