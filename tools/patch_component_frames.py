import pathlib

p = pathlib.Path("tools/build_boss_nuevo.py")
s = p.read_text(encoding="utf-8")

# Replace the frame splitting with component grouping (real sprite bounds).
start = s.index("def split_frames(")
end = s.index("\n\ndef main()", start)
new_func = '''def segment_row_groups(band_fg):
    """Group connected sprite pieces into the 14 real frames of a row."""
    mask = band_fg.copy()
    labels, comps = label_components(mask)
    comps = [c for c in comps if c["n"] >= 25]
    groups = []
    for c in sorted(comps, key=lambda k: k["bbox"][0]):
        x0, y0, w, h = c["bbox"]
        x1 = x0 + w - 1
        placed = False
        for g in groups:
            if x0 <= g["x1"] + 12 and x1 >= g["x0"] - 12:
                g["x0"] = min(g["x0"], x0)
                g["x1"] = max(g["x1"], x1)
                g["ids"].append(c["id"])
                placed = True
                break
        if not placed:
            groups.append({"x0": x0, "x1": x1, "ids": [c["id"]]})
    groups.sort(key=lambda g: g["x0"])
    # Detached pieces can create extra groups, and touching poses can merge.
    while len(groups) > 14:
        best = None
        best_gap = 1e9
        for i in range(len(groups) - 1):
            gap = groups[i + 1]["x0"] - groups[i]["x1"]
            if gap < best_gap:
                best_gap = gap
                best = i
        g = groups[best]
        g["x1"] = groups[best + 1]["x1"]
        g["ids"] += groups[best + 1]["ids"]
        del groups[best + 1]
    while len(groups) < 14:
        widest = max(groups, key=lambda g: g["x1"] - g["x0"])
        x0, x1 = widest["x0"], widest["x1"]
        cols = band_fg[:, x0:x1 + 1].any(axis=0)
        run = None
        gaps = []
        for i, v in enumerate(cols):
            if not v:
                if run is None:
                    run = i
            elif run is not None:
                gaps.append((run, i - 1))
                run = None
        if gaps:
            gap = max(gaps, key=lambda g: g[1] - g[0])
            cut = x0 + (gap[0] + gap[1]) // 2
        else:
            cut = (x0 + x1) // 2
        if cut <= x0 or cut >= x1:
            cut = (x0 + x1) // 2
        new_group = {"x0": cut, "x1": x1, "ids": []}
        widest["x1"] = cut - 1
        groups.append(new_group)
        groups.sort(key=lambda g: g["x0"])
    return [(max(0, g["x0"]), min(1535, g["x1"])) for g in groups]
'''
s = s[:start] + new_func + s[end:]

s = s.replace("        frames = [(int(round(c * 1536 / 14)), int(round((c + 1) * 1536 / 14)))\n                  for c in range(14)]",
              "        frames = segment_row_groups(band_fg)")
p.write_text(s, encoding="utf-8")
print("patched")
