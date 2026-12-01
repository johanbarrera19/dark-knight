"""Crimson Warrior extraction v2 using the sheet's regular frame grid."""
from PIL import Image, ImageDraw
import numpy as np
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BOSS = os.path.join(ROOT, "Assets", "BOSS")
ANALYSIS = os.path.join(ROOT, "tools", "sheet_analysis")
SRC = os.path.join(BOSS, "Hoja de sprites góticos del guerrero carmesí.png")

CELL_W, CELL_H = 200, 160
BASELINE, CENTER_X = 150, 100
BOX_W = 110

# rows: y0, y1 (labels excluded)
ROWS = [(34, 148), (200, 311), (371, 472), (530, 637), (695, 798), (859, 974)]

def centers(start, end, count):
    step = (end - start) / count
    return [start + step * (i + 0.5) for i in range(count)]

# manual center lists per row (from the sheet's 7/7, 6/6, 5/5, 7/6, 8/4, 7/6 layout)
LEFT = {
    0: centers(17, 783, 7),
    1: centers(17, 767, 6),
    2: centers(17, 689, 5),
    3: centers(17, 772, 7),
    4: centers(17, 790, 8),
    5: centers(14, 812, 7),
}
RIGHT = {
    0: centers(828, 1518, 7),
    1: centers(828, 1507, 6),
    2: centers(836, 1464, 5),
    3: centers(833, 1515, 6),
    4: centers(838, 1414, 4),
    5: centers(846, 1524, 6),
}

ANIMATIONS = [
    ("idle", 7.0, True, [("L", 0, i) for i in range(7)]),
    ("walk", 9.0, True, [("R", 0, i) for i in range(7)]),
    ("run", 12.0, True, [("L", 1, i) for i in range(6)]),
    ("jump", 10.0, False, [("R", 1, i) for i in range(6)]),
    ("fall", 10.0, False, [("L", 2, i) for i in range(5)]),
    ("land", 10.0, False, [("R", 1, 5), ("L", 2, 4)]),
    ("hurt", 12.0, False, [("R", 2, i) for i in range(5)]),
    ("attack_windup", 8.0, False, [("L", 3, 0), ("L", 3, 1)]),
    ("attack_normal", 12.0, False, [("L", 3, i) for i in range(7)]),
    ("attack_slash", 13.0, False, [("L", 3, 2), ("L", 3, 3), ("L", 3, 4)]),
    ("attack_recover", 8.0, False, [("L", 3, 5), ("L", 3, 6)]),
    ("attack2_windup", 8.0, False, [("R", 3, 0), ("R", 3, 1)]),
    ("attack2_slash", 12.0, False, [("R", 3, 2), ("R", 3, 3), ("R", 3, 4)]),
    ("attack2_recover", 8.0, False, [("R", 3, 5)]),
    ("wave_windup", 7.0, False, [("L", 4, i) for i in range(4)]),
    ("wave_cast", 10.0, False, [("L", 4, i) for i in range(4, 8)]),
    ("dash", 12.0, False, [("R", 4, i) for i in range(4)]),
    ("death", 7.0, False, [("L", 5, i) for i in range(7)]),
    ("intro", 6.0, False, [("L", 0, 0), ("L", 0, 1), ("L", 0, 2)]),
    ("turn", 9.0, False, [("L", 0, 0), ("L", 1, 0)]),
    ("attack", 12.0, False, [("L", 3, i) for i in range(7)]),
    ("combo", 12.0, False, [("L", 3, 2), ("L", 3, 3), ("L", 3, 4), ("R", 3, 2), ("R", 3, 3)]),
]


def crop_frame(a, xc, y0, y1):
    x0 = max(0, int(round(xc - BOX_W * 0.5)))
    x1 = min(a.shape[1], int(round(xc + BOX_W * 0.5)))
    cell = a[y0:y1 + 1, x0:x1]
    mask = cell[:, :, 3] > 8
    if not mask.any():
        return None
    ys, xs = np.where(mask)
    cy0, cy1 = int(ys.min()), int(ys.max())
    cx0, cx1 = int(xs.min()), int(xs.max())
    return cell[cy0:cy1 + 1, cx0:cx1 + 1]


def main():
    im = Image.open(SRC).convert("RGBA")
    a = np.array(im)
    sheet = Image.new("RGBA", (CELL_W * 9, CELL_H * 6), (0, 0, 0, 0))
    mapping = {}
    for side, data in (("L", LEFT), ("R", RIGHT)):
        for r, cs in data.items():
            y0, y1 = ROWS[r]
            for c, xc in enumerate(cs):
                patch = crop_frame(a, xc, y0, y1)
                if patch is None:
                    continue
                ci = c if side == "L" else 4 + c
                dest_x = int(round(CENTER_X - patch.shape[1] * 0.5))
                dest_y = int(round(BASELINE - patch.shape[0]))
                sheet.alpha_composite(Image.fromarray(patch, "RGBA"),
                                      (ci * CELL_W + dest_x, r * CELL_H + dest_y))
                mapping[(side, r, c)] = (ci * CELL_W, r * CELL_H, CELL_W, CELL_H)
    sheet.save(os.path.join(BOSS, "carmesi_frames.png"))
    print("sheet", sheet.size, "frames", len(mapping))
    write_frames(mapping)
    contact(sheet, mapping)
    extract_fx(im, a)


def write_frames(mapping):
    anims = []
    for name, speed, loop, keys in ANIMATIONS:
        frames = [mapping[k] for k in keys if k in mapping]
        if frames:
            anims.append((name, speed, loop, frames))
    lines = ["[gd_resource type=\"SpriteFrames\" load_steps=%d format=3]" % (2 + sum(len(x[3]) for x in anims)), ""]
    lines.append("[ext_resource type=\"Texture2D\" path=\"res://Assets/BOSS/carmesi_frames.png\" id=\"1_sheet\"]")
    lines.append("")
    for ai, (_n, _s, _l, frames) in enumerate(anims):
        for fi, fr in enumerate(frames):
            lines += ["[sub_resource type=\"AtlasTexture\" id=\"Atlas_%d_%d\"]" % (ai, fi),
                      "atlas = ExtResource(\"1_sheet\")",
                      "region = Rect2(%d, %d, %d, %d)" % fr, ""]
    lines.append("[resource]")
    lines.append("animations = [")
    for ai, (name, speed, loop, frames) in enumerate(anims):
        lines += ["{", "\"frames\": ["]
        for fi in range(len(frames)):
            lines += ["{", "\"duration\": 1.0,", "\"texture\": SubResource(\"Atlas_%d_%d\")" % (ai, fi), "},"]
        lines += ["],", "\"loop\": %s," % ("true" if loop else "false"),
                  "\"name\": &\"%s\"," % name, "\"speed\": %.1f" % speed, "},"]
    lines += ["]", ""]
    with open(os.path.join(BOSS, "carmesi_frames.tres"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines))
    print("anims", len(anims))


def contact(sheet, mapping):
    cell = 120
    out = Image.new("RGB", (cell * 9, cell * len(ANIMATIONS)), (24, 24, 30))
    d = ImageDraw.Draw(out)
    for r, (name, _s, _l, keys) in enumerate(ANIMATIONS):
        for c, key in enumerate(keys):
            if key not in mapping:
                continue
            x, y, w, h = mapping[key]
            fr = sheet.crop((x, y, x + w, y + h))
            if fr.width <= 0 or fr.height <= 0:
                continue
            fr = fr.resize((cell, cell), Image.LANCZOS)
            out.paste(fr, (c * cell, r * cell), fr)
        d.text((3, r * cell + 3), name, fill=(255, 230, 180))
    out.save(os.path.join(ANALYSIS, "carmesi_contact.png"))
    print("contact")


def extract_fx(im, a):
    # SPECIAL FX row: 6 separate effects; save each as its own texture.
    y0, y1 = ROWS[5]
    fx = []
    for i, xc in enumerate(RIGHT[5]):
        patch = crop_frame(a, xc, y0, y1)
        if patch is None:
            continue
        x0 = int(round(xc - patch.shape[1] * 0.5))
        y_top = y0 + 0
        # crop_frame already tight; save the patch directly
        name = os.path.join(BOSS, "carmesi_fx_%d.png" % i)
        Image.fromarray(patch, "RGBA").save(name)
        fx.append((i, patch.shape))
    print("fx", fx)


if __name__ == "__main__":
    main()
