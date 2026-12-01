import sys
import numpy as np
from PIL import Image

sys.path.insert(0, "tools")
from build_player_frames import extract_section, place_frame

arr = np.array(Image.open("Assets/NUEVO_PROTA/BALLESTA.png").convert("RGBA"))
frames = extract_section(arr, 48, 222, 0, 1536, 5, "ballesta")
idle_h = float(np.median([f[2][3] for f in frames]))
scale = 180.0 / idle_h
floor_abs = max(f[2][1] + f[2][3] for f in frames)
for i, (crop, info, body) in enumerate(frames):
    canvas, clipped = place_frame(crop, info, body, floor_abs, scale)
    ys, xs = np.where(canvas[:, :, 3] > 8)
    print(i, "scale", scale, "floor", floor_abs, "info", info, "body", body,
          "bbox", (xs.min(), ys.min(), xs.max(), ys.max()) if len(ys) else None,
          "clip", clipped)
    Image.fromarray(canvas, "RGBA").save(f"tools/sheet_analysis/placed_ballesta_idle_{i}.png")
