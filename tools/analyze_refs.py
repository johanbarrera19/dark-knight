import os
import re
import glob

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
missing = {}
for ext in ("tscn", "tres", "gd", "godot"):
    for p in glob.glob(os.path.join(root, "**", "*." + ext), recursive=True):
        relp = os.path.relpath(p, root)
        if ".godot" in relp.split(os.sep) or ".git" in relp.split(os.sep):
            continue
        try:
            txt = open(p, encoding="utf-8", errors="ignore").read()
        except OSError:
            continue
        for m in re.finditer(r"res://([^\"\n]+)", txt):
            rel = m.group(1).replace("/", os.sep)
            if not os.path.exists(os.path.join(root, rel)):
                missing.setdefault(relp, set()).add(m.group(1))
for p in sorted(missing):
    print(p)
    for r in sorted(missing[p]):
        print("   MISSING", r)
