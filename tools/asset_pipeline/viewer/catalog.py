"""Local, read-only sprite browser. Python 3.10+, standard library."""
import argparse
import hashlib
import json
import sqlite3
from pathlib import Path
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit, parse_qs

def build(root, db):
    db.execute("CREATE TABLE sprites(id INTEGER PRIMARY KEY, source TEXT, package INTEGER, frame INTEGER, name TEXT, width INTEGER, height INTEGER, path TEXT)")
    for manifest in sorted(root.rglob("manifest.json")):
        source = manifest.parent.relative_to(root).as_posix()
        rows = []
        for item in json.loads(manifest.read_text(encoding="utf-8")):
            if not item.get("file"):
                continue
            path = (manifest.parent / item["file"]).resolve()
            if not path.is_relative_to(root) or path.suffix.lower() != ".png":
                continue
            rows.append((source, item["package"], item["frame"], item["source_name"], item["width"], item["height"], path.relative_to(root).as_posix()))
        db.executemany("INSERT INTO sprites(source,package,frame,name,width,height,path) VALUES(?,?,?,?,?,?,?)", rows)
        print(source, len(rows), flush=True)
    db.execute("CREATE INDEX source_package ON sprites(source,package)")
    db.commit()

def serve(root, database, port, jxa_root=None):
    class Handler(BaseHTTPRequestHandler):
        def reply(self, data, mime="application/json", status=200):
            self.send_response(status)
            self.send_header("Content-Type", mime)
            self.send_header("Content-Length", str(len(data)))
            self.send_header("X-Content-Type-Options", "nosniff")
            self.end_headers()
            self.wfile.write(data)
        def json(self, data):
            self.reply(json.dumps(data).encode())
        def do_GET(self):
            url = urlsplit(self.path)
            q = parse_qs(url.query)
            try:
                with sqlite3.connect(database) as db:
                    db.row_factory = sqlite3.Row
                    if url.path == "/":
                        self.reply(Path(__file__).with_name("index.html").read_bytes(), "text/html; charset=utf-8")
                    elif url.path == "/animation":
                        self.reply(Path(__file__).with_name("animation.html").read_bytes(), "text/html; charset=utf-8")
                    elif url.path == "/packages":
                        self.json([r[0] for r in db.execute("SELECT DISTINCT package FROM sprites WHERE source=? ORDER BY package",(q["source"][0],))])
                    elif url.path == "/frames":
                        source, package = q["source"][0], int(q["package"][0])
                        folder = (root / source).resolve()
                        if not folder.is_relative_to(root):
                            raise ValueError("Invalid source")
                        rows = db.execute("SELECT id,frame FROM sprites WHERE source=? AND package=?",(source,package))
                        ids = {r["frame"]:r["id"] for r in rows}
                        manifest = json.loads((folder/"manifest.json").read_text(encoding="utf-8"))
                        frames = [dict(m,id=ids.get(m["frame"])) for m in manifest if m["package"]==package]
                        frames.sort(key=lambda m:m["frame"])
                        record = None
                        if jxa_root:
                            stem = folder.name.removesuffix(".decoded").removesuffix(".jma").casefold()
                            matches = [p for p in jxa_root.rglob("*.json") if p.name.casefold()==stem+".jxa.json"]
                            if len(matches)==1:
                                records=json.loads(matches[0].read_text(encoding="utf-8"))["records"]
                                if 0<=package<len(records):
                                    record=records[package]
                        self.json({"frames":frames,"jxa_candidate":record})
                    elif url.path == "/sources":
                        self.json([r[0] for r in db.execute("SELECT DISTINCT source FROM sprites ORDER BY source")])
                    elif url.path == "/sprites":
                        where, args = [], []
                        for key, col in (("source","source"),("package","package"),("name","name")):
                            if q.get(key):
                                where.append(col + (" LIKE ?" if key == "name" else " = ?"))
                                args.append("%"+q[key][0]+"%" if key == "name" else q[key][0])
                        clause = " WHERE " + " AND ".join(where) if where else ""
                        page = max(0, int(q.get("page", ["0"])[0]))
                        total = db.execute("SELECT count(*) FROM sprites"+clause,args).fetchone()[0]
                        rows = db.execute("SELECT id,source,package,frame,name,width,height FROM sprites"+clause+" ORDER BY id LIMIT 60 OFFSET ?",args+[page*60])
                        self.json({"total":total,"items":[dict(r) for r in rows]})
                    elif url.path in ("/image","/hash"):
                        row = db.execute("SELECT path FROM sprites WHERE id=?", (int(q["id"][0]),)).fetchone()
                        if not row:
                            return self.reply(b"Not found","text/plain",404)
                        path = (root / row[0]).resolve()
                        if not path.is_relative_to(root) or path.suffix.lower() != ".png":
                            return self.reply(b"Not found","text/plain",404)
                        data = path.read_bytes()
                        if url.path == "/hash":
                            self.json({"sha256":hashlib.sha256(data).hexdigest()})
                        else:
                            self.reply(data,"image/png")
                    else:
                        self.reply(b"Not found","text/plain",404)
            except (ValueError, KeyError, OSError):
                self.reply(b"Invalid request or missing file","text/plain",400)
    print(f"Open http://127.0.0.1:{port}", flush=True)
    ThreadingHTTPServer(("127.0.0.1",port),Handler).serve_forever()

def main():
    p = argparse.ArgumentParser()
    p.add_argument("root",type=Path)
    p.add_argument("--port",type=int,default=8765)
    p.add_argument("--rebuild",action="store_true")
    p.add_argument("--jxa-root",type=Path)
    a = p.parse_args()
    root = a.root.resolve()
    if not root.is_dir():
        p.error("Extraction directory not found")
    database = root / "sprite-catalog.sqlite"
    if a.rebuild or not database.exists():
        temp = root / "sprite-catalog.build.sqlite"
        temp.unlink(missing_ok=True)
        db = sqlite3.connect(temp)
        try:
            build(root,db)
        finally:
            db.close()
        temp.replace(database)
    serve(root,database,a.port,a.jxa_root.resolve() if a.jxa_root else None)

if __name__ == "__main__":
    main()
