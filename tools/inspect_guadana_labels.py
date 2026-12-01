import sys
import numpy as np
from PIL import Image

sys.path.insert(0, "tools")
from build_new_enemy_assets import label_components

a = np.array(Image.open("Assets/NUEVO_PROTA/GUADAÑA.png").convert("RGBA"))
mask = a[:, :, 3] > 8
labels, comps = label_components(mask)
targets = [(274, 636, 218, 192), (169, 836, 318, 172), (1059, 836, 304, 175)]
for t in targets:
    for c in comps:
        if c["bbox"] == t:
            x, y, w, h = t
            cm = labels == c["id"]
            print("COMP", t)
            for yy in range(y, min(y + 70, y + h)):
                row = np.where(cm[yy])[0]
                if len(row):
                    print(f"  y={yy}: x={row.min()}..{row.max()} w={row.max()-row.min()+1} n={len(row)}")
                else:
                    print(f"  y={yy}: empty")
            break
