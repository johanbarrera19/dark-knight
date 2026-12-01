from PIL import Image, ImageDraw
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "showcase")
OUT = os.path.join(ROOT, "tools", "sheet_analysis")
os.makedirs(OUT, exist_ok=True)
names = ["Esqueleto", "Vampiro", "Zombi", "Hombre Lobo", "Zombi Soldado"]
actions = [
    ("idle_right", "Idle derecha"),
    ("idle_left", "Idle izquierda"),
    ("run_right", "Run"),
    ("attack_right", "Attack derecha"),
    ("attack_left", "Attack izquierda"),
    ("defend_right", "Defend"),
    ("jump_right", "Jump"),
    ("hurt_right", "Hurt"),
    ("death", "Death"),
]
# crop the interesting area (world y ~ -180..120 -> screen y 0..600)
for i, name in enumerate(names):
    cell_w, cell_h = 320, 180
    sheet = Image.new("RGB", (cell_w * 3, cell_h * 3), (18, 15, 24))
    d = ImageDraw.Draw(sheet)
    for idx, (suffix, label) in enumerate(actions):
        p = os.path.join(SRC, f"type{i}_{suffix}.png")
        if not os.path.exists(p):
            continue
        im = Image.open(p).convert("RGB")
        # crop a 640x360 area around the enemy and scale to 320x180
        im = im.crop((320, 340, 960, 700)).resize((cell_w, cell_h), Image.LANCZOS)
        x = (idx % 3) * cell_w
        y = (idx // 3) * cell_h
        sheet.paste(im, (x, y))
        d.rectangle([x, y, x + cell_w - 1, y + 24], fill=(10, 8, 14))
        d.text((x + 6, y + 4), label, fill=(230, 220, 245))
    sheet.save(os.path.join(OUT, f"actions_type{i}.png"))
print("done")
