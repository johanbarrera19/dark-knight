from PIL import Image, ImageDraw
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "showcase_player")
OUT = os.path.join(ROOT, "tools", "sheet_analysis")
labels = ["ESPADA", "GUADAÑA", "BALLESTA"]
cell_w, cell_h = 760, 720
sheet = Image.new("RGB", (cell_w * 3, cell_h + 30), (18, 15, 24))
d = ImageDraw.Draw(sheet)
for i, label in enumerate(labels):
    im = Image.open(os.path.join(SRC, f"level1_weapon_{i}.png")).convert("RGB")
    im = im.crop((0, 0, cell_w, cell_h))
    sheet.paste(im, (i * cell_w, 30))
    d.text((i * cell_w + 10, 10), label, fill=(240, 220, 255))
    d.line([(i * cell_w, 0), (i * cell_w, sheet.height)], fill=(90, 80, 110), width=1)
sheet.save(os.path.join(OUT, "resumen_armas.png"))
print(sheet.size)
