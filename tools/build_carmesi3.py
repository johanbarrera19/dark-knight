"""Crimson Warrior final extractor: one animation row per animation, no overlap."""
from PIL import Image, ImageDraw
import numpy as np
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BOSS = os.path.join(ROOT, "Assets", "BOSS")
ANALYSIS = os.path.join(ROOT, "tools", "sheet_analysis")
SRC = os.path.join(BOSS, "Hoja de sprites góticos del guerrero carmesí.png")
CELL_W, CELL_H = 200, 160
BASELINE, CENTER_X = 150, 100

ROWS = [(34, 148), (200, 311), (371, 472), (530, 637), (695, 798), (859, 974)]
HALVES = {
    0: (7, 7), 1: (6, 6), 2: (5, 5), 3: (7, 6), 4: (8, 4), 5: (7, 6)
}

def split_half(cols, x0, x1, count):
    sub = cols[x0:x1 + 1]
    xs = np.where(sub)[0]
    if len(xs) == 0:
        return []
    s, e = int(xs.min()) + x0, int(xs.max()) + x0
    gaps = []
    run = None
    for x in range(s, e + 1):
        if not cols[x]:
            if run is None:
                run = x
        elif run is not None:
            gaps.append((run, x - 1))
            run = None
    if run is not None:
        gaps.append((run, e))
    valid = [g for g in gaps if g[0] > s and g[1] < e and g[1] - g[0] >= 4]
    if len(valid) >= count - 1:
        chosen = sorted(sorted(valid, key=lambda g: g[1] - g[0], reverse=True)[:count - 1], key=lambda g: g[0])
        cuts = [s] + [int((g[0] + g[1]) / 2) for g in chosen] + [e + 1]
        return [(cuts[i], cuts[i + 1]) for i in range(count)]
    step = (e + 1 - s) / count
    return [(int(round(s + i * step)), int(round(s + (i + 1) * step))) for i in range(count)]

# index in ANIMATIONS: (row, side, source indices)
ANIMATIONS = [
    ("idle", 7.0, True, [(0, "L", i) for i in range(7)]),
    ("walk", 9.0, True, [(0, "R", i) for i in range(7)]),
    ("run", 12.0, True, [(1, "L", i) for i in range(6)]),
    ("jump", 10.0, False, [(1, "R", i) for i in range(6)]),
    ("fall", 10.0, False, [(2, "L", i) for i in range(5)]),
    ("land", 10.0, False, [(1, "R", 5), (2, "L", 4)]),
    ("hurt", 12.0, False, [(2, "R", i) for i in range(5)]),
    ("attack_windup", 8.0, False, [(3, "L", 0)]),
    ("attack_normal", 12.0, False, [(3, "L", i) for i in range(7)]),
    ("attack_slash", 13.0, False, [(3, "L", 2), (3, "L", 3), (3, "L", 4)]),
    ("attack_recover", 8.0, False, [(3, "L", 5), (3, "L", 6)]),
    ("attack2_windup", 8.0, False, [(3, "R", 1)]),
    ("attack2_slash", 12.0, False, [(3, "R", 2), (3, "R", 3), (3, "R", 4)]),
    ("attack2_recover", 8.0, False, [(3, "L", 6)]),
    ("wave_windup", 7.0, False, [(4, "L", i) for i in range(4)]),
    ("wave_cast", 10.0, False, [(4, "L", i) for i in range(4, 8)]),
    ("dash", 12.0, False, [(4, "R", i) for i in range(4)]),
    ("death", 7.0, False, [(5, "L", i) for i in range(7)]),
    ("intro", 6.0, False, [(0, "L", 0), (0, "L", 1), (0, "L", 2)]),
    ("turn", 9.0, False, [(0, "L", 0), (1, "L", 0)]),
    ("attack", 12.0, False, [(3, "L", i) for i in range(7)]),
    ("combo", 12.0, False, [(3, "L", 0), (3, "L", 2), (3, "L", 3), (3, "R", 2), (3, "R", 3)]),
]

def main():
    im = Image.open(SRC).convert("RGBA")
    a = np.array(im)
    fg = a[:, :, 3] > 20
    frames = {}
    fx_frames = []
    for r, (y0, y1) in enumerate(ROWS):
        band_fg = fg[y0:y1 + 1]
        cols = band_fg.any(axis=0)
        xs = np.where(cols)[0]
        x_start, x_end = int(xs.min()), int(xs.max())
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
        big = max([g for g in gaps if g[1] - g[0] > 25], key=lambda g: g[1] - g[0], default=None)
        split = (big[0] + big[1]) // 2 if big else (x_start + x_end) // 2
        lc, rc = HALVES[r]
        for side, hx0, hx1, count in (("L", x_start, split, lc), ("R", split + 1, x_end, rc)):
            if side == "R" and r == 2:
                hx0 = max(hx0, 828)  # HURT starts after the big central gap
            sub = split_half(cols, hx0, hx1, count)
            for c, (cx0, cx1) in enumerate(sub):
                cell = a[y0:y1 + 1, cx0:cx1]
                mask = cell[:, :, 3] > 8
                if not mask.any():
                    continue
                ys, xs2 = np.where(mask)
                cy0, cy1 = int(ys.min()), int(ys.max())
                ccx0, ccx1 = int(xs2.min()), int(xs2.max())
                patch = cell[cy0:cy1 + 1, ccx0:ccx1 + 1]
                frames[(r, side, c)] = patch
                if r == 5 and side == "R":
                    fx_frames.append(patch)
        print("row", r, "split", split)

    # One row per animation, max 8 frames.
    max_frames = max(len(x[3]) for x in ANIMATIONS)
    sheet = Image.new("RGBA", (CELL_W * max_frames, CELL_H * len(ANIMATIONS)), (0, 0, 0, 0))
    anim_map = {}
    for ai, (name, _speed, _loop, keys) in enumerate(ANIMATIONS):
        for fi, key in enumerate(keys):
            patch = frames.get(key)
            if patch is None:
                continue
            dest_x = int(round(CENTER_X - patch.shape[1] * 0.5))
            dest_y = int(round(BASELINE - patch.shape[0]))
            sheet.alpha_composite(Image.fromarray(patch, "RGBA"),
                                  (fi * CELL_W + dest_x, ai * CELL_H + dest_y))
            anim_map[(name, fi)] = (fi * CELL_W, ai * CELL_H, CELL_W, CELL_H)
    sheet.save(os.path.join(BOSS, "carmesi_frames.png"))
    print("sheet", sheet.size, "frames", len(anim_map))
    write_frames(anim_map)
    contact(sheet)
    for i, patch in enumerate(fx_frames):
        Image.fromarray(patch, "RGBA").save(os.path.join(BOSS, "carmesi_fx_%d.png" % i))
    print("fx", len(fx_frames))


def write_frames(anim_map):
    anims = []
    for name, speed, loop, keys in ANIMATIONS:
        frames = [anim_map[(name, fi)] for fi in range(len(keys)) if (name, fi) in anim_map]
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


def contact(sheet):
    cell = 120
    out = Image.new("RGB", (cell * 8, cell * len(ANIMATIONS)), (24, 24, 30))
    d = ImageDraw.Draw(out)
    for r, (name, _s, _l, keys) in enumerate(ANIMATIONS):
        for c in range(len(keys)):
            x, y = c * CELL_W, r * CELL_H
            fr = sheet.crop((x, y, x + CELL_W, y + CELL_H))
            fr = fr.resize((cell, cell), Image.LANCZOS)
            out.paste(fr, (c * cell, r * cell), fr)
        d.text((3, r * cell + 3), name, fill=(255, 230, 180))
    out.save(os.path.join(ANALYSIS, "carmesi_contact.png"))
    print("contact")


if __name__ == "__main__":
    main()
