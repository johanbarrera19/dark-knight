from PIL import Image
import numpy as np
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHEETS = ["ESQUELETOS", "HOMBRES_LOBO", "ZOMBIES_SOLDADOS"]

for name in SHEETS:
    p = os.path.join(ROOT, "Assets", "enemigos_nuevos", name + ".png")
    im = Image.open(p).convert("RGBA")
    a = np.array(im)
    rgb = a[:, :, :3].astype(np.int16)
    alpha = a[:, :, 3]
    maxc = rgb.max(axis=2)
    if name == "ESQUELETOS":
        mask = alpha > 8
    else:
        mask = maxc > 10
    rows = mask.sum(axis=1)
    cols = mask.sum(axis=0)
    print("=" * 20, name, "=" * 20)
    print("row activity (nonzero ranges):")
    ys = np.where(rows > 3)[0]
    # group contiguous
    groups = []
    if len(ys):
        s = prev = ys[0]
        for y in ys[1:]:
            if y > prev + 2:
                groups.append((s, prev, int(rows[s:prev + 1].max())))
                s = y
            prev = y
        groups.append((s, prev, int(rows[s:prev + 1].max())))
    for g in groups:
        print("  rows", g)
    print("column gaps (cols==0):")
    xs = np.where(cols == 0)[0]
    groupsx = []
    if len(xs):
        s = prev = xs[0]
        for x in xs[1:]:
            if x > prev + 1:
                groupsx.append((s, prev))
                s = x
            prev = x
        groupsx.append((s, prev))
    print("  zero col ranges:", groupsx)
    # print col activity sampled every 16 px
    print("  col activity each 16px:")
    for x in range(0, mask.shape[1], 16):
        v = int(cols[x:x + 16].max())
        print(f"    x={x:4d}-{x+15:4d}: {v}")
