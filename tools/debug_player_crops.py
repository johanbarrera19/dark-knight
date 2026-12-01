import sys
import numpy as np
from PIL import Image

sys.path.insert(0, "tools")
from build_player_frames import extract_section, place_frame

arr = np.array(Image.open("Assets/NUEVO_PROTA/BALLESTA.png").convert("RGBA"))
frames = extract_section(arr, 468, 618, 0, 1536, 5, "ballesta")
for i, (crop, info, body) in enumerate(frames):
    print(i, "crop", crop.shape, "info", info, "body", body)
    Image.fromarray(crop, "RGBA").save(f"tools/sheet_analysis/debug_ballesta_fall_{i}.png")
