from PIL import Image
import numpy as np
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_new_enemy_assets import label_components

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
for name in ["144349.png", "espada_transparente_espaciado.png", "file_00000000472081f7a13119701907d2cd.png"]:
    a = np.array(Image.open(os.path.join(ROOT, "Assets", "NUEVO_PROTA", name)).convert("RGBA"))
    mask = a[:, :, 3] > 8
    labels, comps = label_components(mask)
    comps = [c for c in comps if c["n"] >= 400]
    comps.sort(key=lambda c: (c["bbox"][1], c["bbox"][0]))
    print("=" * 20, name, "components>=400:", len(comps))
    for c in comps:
        x, y, w, h = c["bbox"]
        if w > 200 and h < 60:
            print(f"  LABEL? area={c['n']:6d} bbox=({x:4d},{y:4d},{w:4d},{h:3d})")
