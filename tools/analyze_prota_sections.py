from PIL import Image
import numpy as np
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_new_enemy_assets import label_components

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def analyze(name):
    a = np.array(Image.open(os.path.join(ROOT, "Assets", "NUEVO_PROTA", name)).convert("RGBA"))
    mask = a[:, :, 3] > 8
    labels, comps = label_components(mask)
    comps = [c for c in comps if c["n"] >= 100]
    labels_removed = []
    keep = []
    for c in comps:
        x, y, w, h = c["bbox"]
        if w >= 150 and h <= 55 and c["n"] >= 2500:
            labels_removed.append(c)
        else:
            keep.append(c)
    print("=" * 25, name, "components", len(comps), "labels", len(labels_removed))
    # group by y center with 30 px gap
    keep.sort(key=lambda c: c["bbox"][1] + c["bbox"][3] / 2)
    groups = []
    for c in keep:
        cy = c["bbox"][1] + c["bbox"][3] / 2
        placed = False
        for g in groups:
            if abs(cy - g["cy"]) < 80:
                g["items"].append(c)
                g["cy"] = sum(i["bbox"][1] + i["bbox"][3] / 2 for i in g["items"]) / len(g["items"])
                placed = True
                break
        if not placed:
            groups.append({"cy": cy, "items": [c]})
    groups.sort(key=lambda g: g["cy"])
    for gi, g in enumerate(groups):
        print(f" ROW {gi} cy={g['cy']:.0f} items={len(g['items'])}")
        for side, sel in [("L", [c for c in g["items"] if c["bbox"][0] + c["bbox"][2] / 2 < 768]),
                          ("R", [c for c in g["items"] if c["bbox"][0] + c["bbox"][2] / 2 >= 768])]:
            sel.sort(key=lambda c: c["bbox"][0])
            print("  ", side, [(c["bbox"], c["n"]) for c in sel])

for n in ["144349.png", "espada_transparente_espaciado.png", "file_00000000472081f7a13119701907d2cd.png"]:
    analyze(n)
