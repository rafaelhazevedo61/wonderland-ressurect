"""Read-only Ground.MMG placement exporter. No runtime changes."""
import argparse
import json
import struct
from pathlib import Path


def decode_record(raw):
    cursor = 0

    def take(fmt):
        nonlocal cursor
        layout = struct.Struct("<" + fmt)
        if cursor + layout.size > len(raw):
            raise ValueError(f"Truncated record at {cursor}")
        values = layout.unpack_from(raw, cursor)
        cursor += layout.size
        return values

    width, height, count = take("IIB")
    backgrounds = [dict(zip(("id", "x", "y"), take("HHH"))) for _ in range(count)]
    cols, rows = take("HH")
    if not width or not height or not cols or not rows:
        raise ValueError("Invalid dimensions")
    size = cols * rows
    if cursor + size > len(raw):
        raise ValueError("Truncated cells")
    cells = raw[cursor:cursor + size].hex()
    cursor += size
    aux_count, = take("H")
    aux = [list(take("HHBB")) for _ in range(aux_count)]
    count, = take("H")
    objects = [dict(zip(("wem_id", "x", "y"), take("Ihh"))) for _ in range(count)]
    return dict(width=width, height=height, cols=cols, rows=rows,
                cells=cells, cell_order="column-major", backgrounds=backgrounds,
                aux=aux, objects=objects, object_count=len(objects),
                unique_wem_count=len({o["wem_id"] for o in objects}),
                parsed_bytes=cursor, remaining_bytes=len(raw)-cursor,
                semantic_status="placement_candidate")


def read_map(data, map_id):
    if len(data) < 2:
        raise ValueError("Missing archive index")
    count, = struct.unpack_from("<H", data, len(data)-2)
    base = len(data)-2-count*29
    if base < 0:
        raise ValueError("Invalid archive index")
    target = f"{map_id}.map".encode("ascii")
    matches = []
    for pos in range(base, len(data)-2, 29):
        n = data[pos]
        if n > 20:
            raise ValueError("Invalid entry name length")
        name = data[pos+1:pos+1+n].lower()
        offset, size = struct.unpack_from("<II", data, pos+21)
        if offset+size > base:
            raise ValueError("Entry outside payload")
        if name == target:
            matches.append((offset, size))
    if len(matches) != 1:
        raise ValueError(f"Expected one {target!r}, got {len(matches)}")
    offset, size = matches[0]
    return dict(decode_record(data[offset:offset+size]), map_id=map_id,
                archive_offset=offset, record_size=size)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("source", type=Path)
    p.add_argument("output", type=Path)
    p.add_argument("--map-id", type=int, default=10003)
    a = p.parse_args()
    if a.output.resolve() == a.source.resolve():
        p.error("Output must differ from source")
    result = read_map(a.source.read_bytes(), a.map_id)
    a.output.parent.mkdir(parents=True, exist_ok=True)
    with a.output.open("x", encoding="utf-8") as f:
        json.dump(result, f, indent=2)
    print(result["object_count"], "placements;", result["unique_wem_count"], "unique WEM IDs")


if __name__ == "__main__":
    main()
