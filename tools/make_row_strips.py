from PIL import Image, ImageDraw
import numpy as np
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "tools", "sheet_analysis")
os.makedirs(OUT, exist_ok=True)

BANDS = {
    "ESQUELETOS": [(33, 206), (248, 413), (449, 638), (678, 833), (864, 1002)],
    "HOMBRES_LOBO": [(15, 196), (224, 383), (421, 555), (582, 729), (754, 880), (909, 1009)],
    "ZOMBIES_SOLDADOS": [(15, 196), (224, 383), (421, 555), (582, 729), (754, 880), (909, 1009)],
}

for name, bands in BANDS.items():
    im = Image.open(os.path.join(ROOT, "Assets", "enemigos_nuevos", name + ".png")).convert("RGBA")
    for i, (y1, y2) in enumerate(bands):
        strip = im.crop((0, max(0, y1 - 4), 1536, min(1024, y2 + 4))).convert("RGBA")
        # put on checkerboard so transparency / black bg is visible
        bg = Image.new("RGBA", strip.size, (40, 40, 48, 255))
        d = ImageDraw.Draw(bg)
        for yy in range(0, strip.size[1], 16):
            for xx in range(0, strip.size[0], 16):
                if ((xx // 16) + (yy // 16)) % 2 == 0:
                    d.rectangle([xx, yy, xx + 15, yy + 15], fill=(70, 70, 80, 255))
        bg.alpha_composite(strip)
        d = ImageDraw.Draw(bg)
        for x in range(0, 1536, 192):
            d.line([(x, 0), (x, bg.size[1])], fill=(255, 0, 0, 160), width=1)
        bg.convert("RGB").save(os.path.join(OUT, f"{name}_row{i}.png"))
print("done")
