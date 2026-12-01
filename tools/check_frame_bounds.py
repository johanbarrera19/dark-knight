from PIL import Image
import numpy as np
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = os.path.join(ROOT, "Assets", "enemies")
for folder in ["esqueletos new", "hombres lobo new", "zombies soldados new", "boss_abomination"]:
    d = os.path.join(BASE, folder)
    if not os.path.isdir(d):
        continue
    print("==", folder)
    for f in sorted(os.listdir(d)):
        if not f.endswith(".png"):
            continue
        a = np.array(Image.open(os.path.join(d, f)).convert("RGBA"))
        h, w = a.shape[:2]
        ys, xs = np.where(a[:, :, 3] > 8)
        if len(ys) == 0:
            print("  EMPTY", f)
            continue
        touch = []
        if xs.min() <= 1: touch.append("L")
        if xs.max() >= w - 2: touch.append("R")
        if ys.min() <= 1: touch.append("T")
        if ys.max() >= h - 2: touch.append("B")
        if touch:
            print("  clip", f, "bbox", xs.min(), ys.min(), xs.max(), ys.max(), "size", w, h, touch)
