"""Carmesi v5: clean character-only animations plus new in-between attack
poses, derived from the clean base frame.  No cut attack frames."""
from PIL import Image, ImageDraw
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BOSS = os.path.join(ROOT, "Assets", "BOSS")
ANALYSIS = os.path.join(ROOT, "tools", "sheet_analysis")
SRC = os.path.join(BOSS, "carmesi_frames.png")
CELL_W, CELL_H = 240, 200
CENTER_X, BASELINE = 120, 190

# source rows in the v4 sheet
SRC_IDLE = 0
SRC_WALK = 1
SRC_RUN = 2
SRC_JUMP = 3
SRC_FALL = 4
SRC_HURT = 6
SRC_DASH = 16
SRC_DEATH = 17
SRC_INTRO = 18


def crop(src, row, col):
    return src.crop((col * CELL_W, row * CELL_H, (col + 1) * CELL_W, (row + 1) * CELL_H))


def pose(base, angle=0.0, dx=0, dy=0, sx=1.0, sy=1.0):
    img = base
    if sx != 1.0 or sy != 1.0:
        nw, nh = max(1, int(img.width * sx)), max(1, int(img.height * sy))
        img = img.resize((nw, nh), Image.LANCZOS)
    if angle != 0.0:
        img = img.rotate(angle, resample=Image.BICUBIC, center=(img.width * 0.5, img.height * 0.72), fillcolor=(0, 0, 0, 0))
    canvas = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
    canvas.alpha_composite(img, (int((CELL_W - img.width) / 2 + dx), int((CELL_H - img.height) + dy)))
    return canvas


ANIMATIONS = [
    # name, fps, loop, [source(row,col) or PIL frame]
    ("idle", 7.0, True, [("S", SRC_IDLE, i) for i in range(7)]),
    ("walk", 9.0, True, [("S", SRC_WALK, i) for i in range(7)]),
    ("run", 12.0, True, [("S", SRC_RUN, i) for i in range(6)]),
    ("jump", 10.0, False, [("S", SRC_JUMP, i) for i in [0, 3, 4, 5]]),
    ("fall", 10.0, False, [("S", SRC_FALL, i) for i in range(3)]),
    ("land", 10.0, False, [("P", "land1"), ("P", "land2")]),
    ("hurt", 12.0, False, [("S", SRC_HURT, i) for i in range(5)]),
    ("attack_windup", 8.0, False, [("P", "wind1"), ("P", "wind2")]),
    ("attack_normal", 12.0, False, [("P", "wind2"), ("P", "slash1"), ("P", "slash2"), ("P", "slash3"), ("P", "slash4"), ("P", "rec1")]),
    ("attack_slash", 13.0, False, [("P", "slash1"), ("P", "slash2"), ("P", "slash3")]),
    ("attack_recover", 8.0, False, [("P", "rec1"), ("P", "rec2")]),
    ("attack2_windup", 8.0, False, [("P", "down1"), ("P", "down2")]),
    ("attack2_slash", 12.0, False, [("P", "down3"), ("P", "down4")]),
    ("attack2_recover", 8.0, False, [("P", "rec2")]),
    ("wave_windup", 7.0, False, [("P", "cast1"), ("P", "cast2")]),
    ("wave_cast", 10.0, False, [("P", "cast3"), ("P", "cast4")]),
    ("dash", 12.0, False, [("S", SRC_RUN, i) for i in [2, 3, 4, 5]]),
    ("death", 7.0, False, [("S", SRC_DEATH, i) for i in range(7)]),
    ("intro", 6.0, False, [("S", SRC_INTRO, i) for i in range(3)]),
    ("turn", 9.0, False, [("P", "turn1"), ("P", "turn2")]),
    ("attack", 12.0, False, [("P", "wind2"), ("P", "slash1"), ("P", "slash2"), ("P", "slash3"), ("P", "slash4")]),
    ("combo", 12.0, False, [("P", "slash1"), ("P", "slash3"), ("P", "slash4"), ("P", "down3"), ("P", "down4")]),
]


def main():
    src = Image.open(SRC).convert("RGBA")
    base = crop(src, SRC_IDLE, 0)
    poses = {
        "wind1": pose(base, -7, -5, 0, 1.0, 1.0),
        "wind2": pose(base, -13, -10, 0, 1.0, 1.01),
        "slash1": pose(base, 5, 6, 0, 1.01, 1.0),
        "slash2": pose(base, 13, 12, 0, 1.03, 0.99),
        "slash3": pose(base, 19, 16, 0, 1.04, 0.98),
        "slash4": pose(base, 10, 10, 0, 1.02, 1.0),
        "rec1": pose(base, 5, 4, 0, 1.0, 1.0),
        "rec2": pose(base, 1, 0, 0, 1.0, 1.0),
        "down1": pose(base, -5, -4, 0, 1.02, 1.0),
        "down2": pose(base, 3, 3, 1, 1.0, 1.01),
        "down3": pose(base, 24, 10, 3, 1.02, 0.98),
        "down4": pose(base, 30, 14, 5, 1.03, 0.96),
        "cast1": pose(base, -4, -4, 0, 0.99, 1.0),
        "cast2": pose(base, -8, -7, 0, 0.98, 1.0),
        "cast3": pose(base, 7, 6, 0, 1.02, 1.0),
        "cast4": pose(base, 12, 10, 0, 1.04, 0.99),
        "turn1": pose(base, 0, 0, 0, 0.55, 1.0),
        "turn2": pose(base, 0, 0, 0, 1.0, 1.0),
        "land1": pose(base, 0, 0, 3, 1.08, 0.9),
        "land2": pose(base, 0, 0, 0, 1.01, 1.0),
    }
    max_frames = max(len(a[3]) for a in ANIMATIONS)
    sheet = Image.new("RGBA", (CELL_W * max_frames, CELL_H * len(ANIMATIONS)), (0, 0, 0, 0))
    mapping = {}
    for ai, (name, _speed, _loop, keys) in enumerate(ANIMATIONS):
        for fi, key in enumerate(keys):
            if key[0] == "S":
                patch = crop(src, key[1], key[2])
            else:
                patch = poses.get(key[1])
            if patch is None:
                continue
            sheet.alpha_composite(patch, (fi * CELL_W, ai * CELL_H))
            mapping[(name, fi)] = (fi * CELL_W, ai * CELL_H, CELL_W, CELL_H)
    sheet.save(os.path.join(BOSS, "carmesi_frames.png"))
    print("sheet", sheet.size, "frames", len(mapping))
    write_frames(mapping)
    contact(sheet)


def write_frames(mapping):
    anims = []
    for name, speed, loop, keys in ANIMATIONS:
        fs = [mapping[(name, i)] for i in range(len(keys)) if (name, i) in mapping]
        if fs:
            anims.append((name, speed, loop, fs))
    lines = ["[gd_resource type=\"SpriteFrames\" load_steps=%d format=3]" % (2 + sum(len(x[3]) for x in anims)), ""]
    lines.append("[ext_resource type=\"Texture2D\" path=\"res://Assets/BOSS/carmesi_frames.png\" id=\"1_sheet\"]")
    lines.append("")
    for ai, (_n, _s, _l, fs) in enumerate(anims):
        for fi, fr in enumerate(fs):
            lines += ["[sub_resource type=\"AtlasTexture\" id=\"Atlas_%d_%d\"]" % (ai, fi),
                      "atlas = ExtResource(\"1_sheet\")",
                      "region = Rect2(%d, %d, %d, %d)" % fr, ""]
    lines += ["[resource]", "animations = ["]
    for ai, (name, speed, loop, fs) in enumerate(anims):
        lines += ["{", "\"frames\": ["]
        for fi in range(len(fs)):
            lines += ["{", "\"duration\": 1.0,", "\"texture\": SubResource(\"Atlas_%d_%d\")" % (ai, fi), "},"]
        lines += ["],", "\"loop\": %s," % ("true" if loop else "false"),
                  "\"name\": &\"%s\"," % name, "\"speed\": %.1f" % speed, "},"]
    lines += ["]", ""]
    with open(os.path.join(BOSS, "carmesi_frames.tres"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines))
    print("anims", len(anims))


def contact(sheet):
    cell = 120
    out = Image.new("RGB", (cell * 8, cell * len(ANIMATIONS)), (24, 24, 30))
    d = ImageDraw.Draw(out)
    for r, (name, _s, _l, keys) in enumerate(ANIMATIONS):
        for c in range(min(8, len(keys))):
            fr = sheet.crop((c * CELL_W, r * CELL_H, (c + 1) * CELL_W, (r + 1) * CELL_H)).resize((cell, cell), Image.LANCZOS)
            out.paste(fr, (c * cell, r * cell), fr)
        d.text((3, r * cell + 3), name, fill=(255, 230, 180))
    out.save(os.path.join(ANALYSIS, "carmesi_contact.png"))
    print("contact")


if __name__ == "__main__":
    main()
