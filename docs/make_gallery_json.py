#!/usr/bin/env python3
"""Write data/gallery.json from the photos in figures/gallery/.

Run from the docs/ folder:  python3 make_gallery_json.py
Every image file in figures/gallery/ (jpg, jpeg, png, gif, webp, svg) gets an entry
{file, caption}. New files get their file name as the placeholder caption, in bold
on the page, so they can be found and captioned here. Entries that already have a
caption keep it, and the order of existing entries is kept; new files are appended in
name order. Entries whose file no longer exists are dropped.
"""
import json, pathlib, sys

docs = pathlib.Path(__file__).resolve().parent
folder = docs / "figures" / "gallery"
out = docs / "data" / "gallery.json"
exts = {".jpg", ".jpeg", ".png", ".gif", ".webp", ".svg"}

if not folder.is_dir():
    sys.exit(f"{folder} does not exist")
files = sorted(f.name for f in folder.iterdir() if f.suffix.lower() in exts and not f.name.startswith("."))

old = []
if out.exists():
    old = json.loads(out.read_text(encoding="utf-8"))
kept = [e for e in old if e.get("file") in files]
seen = {e["file"] for e in kept}
new = [{"file": f, "caption": f} for f in files if f not in seen]
entries = kept + new
out.write_text(json.dumps(entries, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
print(f"{len(entries)} photos listed in {out.relative_to(docs)} ({len(new)} new, {len(old) - len(kept)} dropped)")
