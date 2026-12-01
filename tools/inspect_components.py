from PIL import Image
import numpy as np
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from extract_enemy_frames import label_components, ROOT

CASES = {
    ("ESQUELETOS", "alpha", (449, 639)): "skeleton attack",
    ("ZOMBIES_SOLDADOS", "key", (486, 625)): "soldier attack",
    ("HOMBRES_LOBO", "key", (581, 731)): "werewolf attack",
}
for (sheet, mode, (y0, y1)), label in CASES.items():
    im = Image.open(os.path.join(ROOT, "Assets", "enemigos_nuevos", sheet + ".png")).convert("RGBA")
    a = np.array(im.crop((0, y0, im.width, y1)))
    if mode == "alpha":
        mask = a[:, :, 3] > 6
    else:
        mask = a[:, :, :3].max(axis=2) > 4
    labels, comps = label_components(mask)
    print("=" * 20, label, "components:", len(comps))
    comps = sorted(comps, key=lambda c: -c["n"])
    for c in comps[:24]:
        bx, by, bw, bh = c["bbox"]
        print(f"  area={c['n']:6d} bbox=({bx:4d},{by:4d},{bw:4d},{bh:3d}) cx={bx+bw/2:.0f}")
