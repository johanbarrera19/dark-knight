from PIL import Image
import numpy as np
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from extract_enemy_frames import label_components, ROOT, SPECS

for key, spec in SPECS.items():
    im = Image.open(os.path.join(ROOT, "Assets", "enemigos_nuevos", spec["sheet"])).convert("RGBA")
    print("\n" + "=" * 30, key)
    for row_name, (y0, y1) in spec["rows"].items():
        a = np.array(im.crop((0, y0, im.width, y1)))
        if spec["mode"] == "alpha":
            mask = a[:, :, 3] > 6
        else:
            mask = a[:, :, :3].max(axis=2) > 4
        labels, comps = label_components(mask)
        comps = [c for c in comps if c["n"] >= 80]
        comps.sort(key=lambda c: -c["n"])
        print(f"\n {row_name}: {len(comps)} comps >=80")
        for c in comps[:12]:
            bx, by, bw, bh = c["bbox"]
            print(f"   area={c['n']:6d} w={bw:4d} h={bh:3d} cx={bx+bw/2:7.1f} bbox=({bx},{by})")
