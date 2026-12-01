"""Build the Crimson Warrior (Guerrero Carmesí) boss from the new sheet.

Sheet layout (labels are separate rows above each block):
  IDLE (7) | WALK (7)
  RUN (6)  | JUMP (6)
  FALL (5) | HURT (5)
  ATTACK1 (7) | ATTACK2 (6)
  SKILL (8) | DASH (4)
  DEATH (7) | SPECIAL FX (6)
"""
from PIL import Image, ImageDraw
import numpy as np
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BOSS = os.path.join(ROOT, "Assets", "BOSS")
ANALYSIS = os.path.join(ROOT, "tools", "sheet_analysis")
os.makedirs(ANALYSIS, exist_ok=True)
SRC = os.path.join(BOSS, "Hoja de sprites góticos del guerrero carmesí.png")

CELL_W, CELL_H = 200, 160
BASELINE, CENTER_X = 150, 100

# (y0, y1, left_count, right_count)
BLOCKS = [
    (34, 148, 7, 7),    # idle / walk
    (178, 311, 6, 6),   # run / jump
    (371, 472, 5, 5),   # fall / hurt
    (530, 637, 7, 6),   # attack1 / attack2
    (695, 798, 8, 4),   # skill / dash
    (859, 974, 7, 6),   # death / special fx
]

ANIMATIONS = [
    ("idle", 7.0, True, [("b0l", i) for i in range(7)]),
    ("walk", 9.0, True, [("b0r", i) for i in range(7)]),
    ("run", 12.0, True, [("b1l", i) for i in range(6)]),
    ("jump", 10.0, False, [("b1r", i) for i in range(6)]),
    ("fall", 10.0, False, [("b2l", i) for i in range(5)]),
    ("land", 10.0, False, [("b1r", 5), ("b2l", 4)]),
    ("hurt", 12.0, False, [("b2r", i) for i in range(5)]),
    ("attack_windup", 8.0, False, [("b3l", 0), ("b3l", 1)]),
    ("attack_normal", 12.0, False, [("b3l", i) for i in range(7)]),
    ("attack_slash", 13.0, False, [("b3l", 2), ("b3l", 3), ("b3l", 4)]),
    ("attack_recover", 8.0, False, [("b3l", 5), ("b3l", 6)]),
    ("attack2_windup", 8.0, False, [("b3r", 0), ("b3r", 1)]),
    ("attack2_slash", 12.0, False, [("b3r", 2), ("b3r", 3), ("b3r", 4)]),
    ("attack2_recover", 8.0, False, [("b3r", 5)]),
    ("wave_windup", 7.0, False, [("b4l", i) for i in range(4)]),
    ("wave_cast", 10.0, False, [("b4l", i) for i in range(4, 8)]),
    ("dash", 12.0, False, [("b4r", i) for i in range(4)]),
    ("death", 7.0, False, [("b5l", i) for i in range(7)]),
    ("intro", 6.0, False, [("b0l", 0), ("b0l", 1), ("b0l", 2)]),
    ("turn", 9.0, False, [("b0l", 0), ("b1l", 0)]),
    ("attack", 12.0, False, [("b3l", i) for i in range(7)]),
    ("combo", 12.0, False, [("b3l", 2), ("b3l", 3), ("b3l", 4), ("b3r", 2), ("b3r", 3)]),
]


def main():
    im = Image.open(SRC).convert("RGBA")
    a = np.array(im)
    fg = a[:, :, 3] > 20
    sheet = Image.new("RGBA", (CELL_W * 9, CELL_H * 6), (0, 0, 0, 0))
    mapping = {}
    fx_sheet = Image.new("RGBA", (CELL_W * 7, CELL_H), (0, 0, 0, 0))
    fx_map = []
    for bi, (y0, y1, lc, rc) in enumerate(BLOCKS):
        band_fg = fg[y0:y1 + 1]
        cols = band_fg.any(axis=0)
        xs = np.where(cols)[0]
        x_start, x_end = int(xs.min()), int(xs.max())
        # Half boundary = largest internal gap.
        gaps = []
        run = None
        for x in range(x_start, x_end + 1):
            if not cols[x]:
                if run is None:
                    run = x
            elif run is not None:
                gaps.append((run, x - 1))
                run = None
        if run is not None:
            gaps.append((run, x_end))
        internal = [g for g in gaps if g[0] > x_start + 20 and g[1] < x_end - 20]
        split = (x_start + x_end) // 2
        if internal:
            big = max(internal, key=lambda g: g[1] - g[0])
            if big[1] - big[0] > 25:
                split = (big[0] + big[1]) // 2
        halves = [(x_start, split, lc, "b%dl" % bi), (split + 1, x_end, rc, "b%dr" % bi)]
        for (hx0, hx1, count, key) in halves:
            width = (hx1 - hx0 + 1) / count
            for c in range(count):
                cx0 = int(round(hx0 + c * width))
                cx1 = int(round(hx0 + (c + 1) * width))
                cell = a[y0:y1 + 1, cx0:cx1]
                mask = cell[:, :, 3] > 8
                if not mask.any():
                    continue
                ys, xs2 = np.where(mask)
                cy0, cy1 = int(ys.min()), int(ys.max())
                ccx0, ccx1 = int(xs2.min()), int(xs2.max())
                patch = cell[cy0:cy1 + 1, ccx0:ccx1 + 1]
                h = patch.shape[0]
                dest_x = int(round(CENTER_X - (cx0 + cx1) * 0.5))
                dest_y = int(round(BASELINE - cy1 - 1))
                sheet.alpha_composite(Image.fromarray(patch, "RGBA"),
                                      (c * CELL_W + dest_x, bi * CELL_H + dest_y))
                mapping[(key, c)] = (c * CELL_W, bi * CELL_H, CELL_W, CELL_H)
                if bi == 5 and key == "b5r":
                    fx_sheet.alpha_composite(Image.fromarray(patch, "RGBA"),
                                             (c * CELL_W + dest_x, dest_y))
                    fx_map.append((c * CELL_W, 0, CELL_W, CELL_H))
        print("block", bi, "split", split, "frames", lc, rc)
    sheet.save(os.path.join(BOSS, "carmesi_frames.png"))
    fx_sheet.save(os.path.join(BOSS, "carmesi_fx.png"))
    print("sheet", sheet.size)
    write_frames(mapping)
    contact(sheet, mapping)


def write_frames(mapping):
    animations = []
    for name, speed, loop, keys in ANIMATIONS:
        frames = [mapping[k] for k in keys if k in mapping]
        if frames:
            animations.append((name, speed, loop, frames))
    lines = ["[gd_resource type=\"SpriteFrames\" load_steps=%d format=3]" % (2 + sum(len(a[3]) for a in animations)), ""]
    lines.append("[ext_resource type=\"Texture2D\" path=\"res://Assets/BOSS/carmesi_frames.png\" id=\"1_sheet\"]")
    lines.append("")
    for ai, (_n, _s, _l, frames) in enumerate(animations):
        for fi, fr in enumerate(frames):
            lines += ["[sub_resource type=\"AtlasTexture\" id=\"Atlas_%d_%d\"]" % (ai, fi),
                      "atlas = ExtResource(\"1_sheet\")",
                      "region = Rect2(%d, %d, %d, %d)" % fr, ""]
    lines.append("[resource]")
    lines.append("animations = [")
    for ai, (name, speed, loop, frames) in enumerate(animations):
        lines += ["{", "\"frames\": ["]
        for fi in range(len(frames)):
            lines += ["{", "\"duration\": 1.0,", "\"texture\": SubResource(\"Atlas_%d_%d\")" % (ai, fi), "},"]
        lines += ["],", "\"loop\": %s," % ("true" if loop else "false"),
                  "\"name\": &\"%s\"," % name, "\"speed\": %.1f" % speed, "},"]
    lines += ["]", ""]
    with open(os.path.join(BOSS, "carmesi_frames.tres"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines))
    print("animations", len(animations))


def contact(sheet, mapping):
    cell = 120
    out = Image.new("RGB", (cell * 9, cell * len(ANIMATIONS)), (24, 24, 30))
    d = ImageDraw.Draw(out)
    for r, (name, _s, _l, keys) in enumerate(ANIMATIONS):
        for c, (key, idx) in enumerate(keys):
            if (key, idx) not in mapping:
                continue
            rx, ry, rw, rh = mapping[(key, idx)]
            fr = sheet.crop((rx, ry, rx + rw, ry + rh))
            if fr.width <= 0 or fr.height <= 0:
                print('empty', key, idx, mapping[(key, idx)])
                continue
            fr = fr.resize((cell, cell), Image.LANCZOS)
            out.paste(fr, (c * cell, r * cell), fr)
        d.text((3, r * cell + 3), name, fill=(255, 230, 180))
    out.save(os.path.join(ANALYSIS, "carmesi_contact.png"))
    print("contact")


if __name__ == "__main__":
    main()
