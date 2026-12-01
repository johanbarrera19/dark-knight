from PIL import Image
import numpy as np
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
for name in ["HOMBRES_LOBO", "ZOMBIES_SOLDADOS"]:
    a = np.array(Image.open(os.path.join(ROOT, "Assets", "enemigos_nuevos", name + ".png")).convert("RGB")).astype(np.int16)
    maxc = a.max(axis=2)
    print("=" * 30, name)
    for t in [2, 4, 6, 8, 10, 14, 18, 24]:
        cnt = (maxc > t).sum(axis=1)
        # rows with count < 5
        zero = np.where(cnt < 5)[0]
        groups = []
        if len(zero):
            s = prev = zero[0]
            for y in zero[1:]:
                if y > prev + 1:
                    groups.append((int(s), int(prev)))
                    s = y
                prev = y
            groups.append((int(s), int(prev)))
        print(f" t={t:2d} total={cnt.sum():7d} max={cnt.max():4d} low-gaps={groups}")
    # print row counts at key rows
    for y in [190, 196, 200, 205, 210, 215, 220, 224, 230, 380, 390, 400, 405, 410, 415, 420]:
        print(f"  y={y}: >4={(maxc[y] > 4).sum():4d} >8={(maxc[y] > 8).sum():4d} >12={(maxc[y] > 12).sum():4d}")
