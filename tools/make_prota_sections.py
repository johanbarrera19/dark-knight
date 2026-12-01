from PIL import Image, ImageDraw
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "tools", "sheet_analysis")
os.makedirs(OUT, exist_ok=True)

SHEETS = {
    "prota_espada": ("espada_transparente_espaciado.png", [(58, 220), (308, 455), (543, 708), (781, 943), (1028, 1139)]),
    "prota_guadana": ("file_00000000472081f7a13119701907d2cd.png", [(52, 216), (276, 426), (482, 630), (660, 830), (836, 1012)]),
    "prota_ballesta": ("144349.png", [(48, 222), (279, 425), (468, 618), (672, 820), (868, 1014)]),
}
for key, (name, bands) in SHEETS.items():
    im = Image.open(os.path.join(ROOT, "Assets", "NUEVO_PROTA", name)).convert("RGBA")
    h = sum(b[1] - b[0] + 30 for b in bands)
    sheet = Image.new("RGBA", (1564, h), (30, 28, 36, 255))
    d = ImageDraw.Draw(sheet)
    y = 0
    for i, (y0, y1) in enumerate(bands):
        left = im.crop((0, y0, 768, y1))
        right = im.crop((740, y0, 1536, y1))
        sheet.alpha_composite(left, (0, y + 15))
        sheet.alpha_composite(right, (768, y + 15))
        d.text((4, y + 1), f"Fila {i} izq", fill=(255, 220, 120))
        d.text((772, y + 1), f"Fila {i} der", fill=(255, 220, 120))
        d.line([(0, y + 14), (1536, y + 14)], fill=(120, 90, 160))
        y += y1 - y0 + 30
    sheet.convert("RGB").save(os.path.join(OUT, key + "_sections.png"))
print("done")
