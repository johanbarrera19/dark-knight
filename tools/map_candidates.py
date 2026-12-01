import re

src = open("scripts/level_data.gd", encoding="utf-8").read()
maps = re.findall(r'"map": \[(.*?)\],', src, re.S)
for li, block in enumerate(maps):
    rows = re.findall(r'"([^"]*)"', block)
    print("level", li + 1, "rows", len(rows), "widths", [len(r) for r in rows])
    row = rows[12]
    ground = rows[13]
    cand = [i for i, ch in enumerate(row) if ch == "." and i < len(ground) and ground[i] == "#"]
    print("  row12:", row)
    print("  candidates:", cand)
