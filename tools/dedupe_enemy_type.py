import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

for fname in ["Level1.tscn", "Level2.tscn", "Level3.tscn"]:
    path = os.path.join(ROOT, "Scenes", "Levels", fname)
    lines = open(path, encoding="utf-8").read().splitlines(keepends=True)
    out = []
    seen_type = False
    for ln in lines:
        if ln.startswith("[node "):
            seen_type = False
        if ln.startswith("enemy_type = "):
            if seen_type:
                continue
            seen_type = True
        out.append(ln)
    open(path, "w", encoding="utf-8").write("".join(out))
    print(fname, "deduped")
