"""Build the new Caballero boss from Assets/BOSS/caballero.png.

Rows (manual, alpha-checked):
  0 idle 6      1 walk 8      2 run 8      3 jump 7
  4 attack 5 + slash effects 3
  5 fireball 5 + projectile 2 + impact 1
  6 death 9
"""
from PIL import Image, ImageDraw
import numpy as np
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BOSS = os.path.join(ROOT, "Assets", "BOSS")
ANALYSIS = os.path.join(ROOT, "tools", "sheet_analysis")
SRC = os.path.join(BOSS, "caballero.png")
CELL_W, CELL_H = 220, 180
BASELINE, CENTER_X = 170, 110

ROWS = {
    0: (6, 152, 6),
    1: (160, 307, 8),
    2: (317, 445, 8),
    3: (455, 595, 7),
    4: (609, 738, 8),
    5: (762, 878, 8),
    6: (895, 1010, 9),
}


def split_row(cols, x0, x1, count):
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


def trim(cell):
    mask = cell[:, :, 3] > 8
    if not mask.any():
        return None
    ys, xs = np.where(mask)
    return cell[int(ys.min()):int(ys.max()) + 1, int(xs.min()):int(xs.max()) + 1]


def place(patch):
    canvas = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
    if patch is None:
        return canvas
    img = Image.fromarray(patch, "RGBA")
    x = int(round(CENTER_X - img.width * 0.5))
    y = int(round(BASELINE - img.height))
    canvas.alpha_composite(img, (x, y))
    return canvas


def main():
    im = Image.open(SRC).convert("RGBA")
    a = np.array(im)
    fg = a[:, :, 3] > 20
    frames = {}
    for r, (y0, y1, count) in ROWS.items():
        band = a[y0:y1 + 1]
        cols = fg[y0:y1 + 1].any(axis=0)
        xs = np.where(cols)[0]
        x0, x1 = int(xs.min()), int(xs.max())
        cells = split_row(cols, x0, x1, count)
        for c, (cx0, cx1) in enumerate(cells):
            frames[(r, c)] = trim(band[:, cx0:cx1])
        print("row", r, len(cells))

    # Effect sprites (separate from the character, no duplicate sword).
    effects = {}
    for c in (5, 6, 7):
        patch = frames.get((4, c))
        if patch is None:
            continue
        arr = patch.copy()
        r = arr[:, :, 0].astype(np.int16)
        g = arr[:, :, 1].astype(np.int16)
        b = arr[:, :, 2].astype(np.int16)
        a = arr[:, :, 3]
        keep = (a > 20) & (r > 115) & (r > g * 1.7) & (r > b * 1.15)
        arr[~keep] = 0
        ys, xs = np.where(arr[:, :, 3] > 8)
        if len(ys) == 0:
            continue
        crop = arr[int(ys.min()):int(ys.max()) + 1, int(xs.min()):int(xs.max()) + 1]
        pad = 8
        out = np.zeros((crop.shape[0] + pad * 2, crop.shape[1] + pad * 2, 4), np.uint8)
        out[pad:pad + crop.shape[0], pad:pad + crop.shape[1]] = crop
        effects[("slash", c - 5)] = out
    for c in (5, 6):
        effects[("fireball", c - 5)] = frames.get((5, c))
    effects[("impact", 0)] = frames.get((5, 7))

    # Character animation rows.
    global anim_keys_global
    anim_keys = [
        ("idle", 7.0, True, [(0, i) for i in range(6)]),
        ("walk", 9.0, True, [(1, i) for i in range(8)]),
        ("run", 12.0, True, [(2, i) for i in range(8)]),
        ("jump", 10.0, False, [(3, i) for i in range(4)]),
        ("fall", 10.0, False, [(3, 4), (3, 5)]),
        ("land", 9.0, False, [(3, 6)]),
        ("attack_windup", 8.0, False, [(4, 0), (4, 1)]),
        ("attack_slash", 12.0, False, [(4, 2), (4, 3)]),
        ("attack_recover", 8.0, False, [(0, 0)]),
        ("fireball_windup", 7.0, False, [(5, 0), (5, 1), (5, 2)]),
        ("fireball_cast", 10.0, False, [(5, 3), (5, 4)]),
        ("combo", 12.0, False, [(4, 0), (4, 2), (4, 3)]),
        ("hurt", 10.0, False, [(6, 0)]),
        ("death", 7.0, False, [(6, i) for i in range(9)]),
        ("intro", 6.0, False, [(0, 0), (0, 1), (0, 2)]),
        ("turn", 9.0, False, [(0, 0), (2, 0)]),
    ]

    anim_keys_global = anim_keys
    # Build one row per animation, max 9 frames.
    max_frames = max(len(x[3]) for x in anim_keys)
    sheet = Image.new("RGBA", (CELL_W * max_frames, CELL_H * len(anim_keys)), (0, 0, 0, 0))
    mapping = {}
    for ai, (name, _s, _l, keys) in enumerate(anim_keys):
        for fi, key in enumerate(keys):
            patch = frames.get(key)
            if key == (99, 0):
                lp = frames.get((3, 6))
                if lp is None:
                    continue
                img = Image.fromarray(lp, "RGBA")
                img = img.resize((max(1, int(img.width * 1.05)), max(1, int(img.height * 0.9))), Image.LANCZOS)
                canvas = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
                canvas.alpha_composite(img, (int((CELL_W - img.width) / 2), int(BASELINE - img.height)))
            else:
                if patch is None:
                    continue
                canvas = place(patch)
            sheet.alpha_composite(canvas, (fi * CELL_W, ai * CELL_H))
            mapping[(name, fi)] = (fi * CELL_W, ai * CELL_H, CELL_W, CELL_H)

    # Extra landing frame: compression of the real landing pose.
    land_patch = frames.get((3, 6))
    if land_patch is not None:
        img = Image.fromarray(land_patch, "RGBA")
        img = img.resize((max(1, int(img.width * 1.05)), max(1, int(img.height * 0.9))), Image.LANCZOS)
        pass

    # Sword overlay for the fireball poses (the sheet's cast frames omit it).
    # Keep only the red blade: do not drag a copy of the leg/cape under the boss.
    idle_patch = frames.get((0, 0))
    if idle_patch is not None:
        arr = idle_patch.copy()
        h, w = arr.shape[:2]
        r = arr[:, :, 0].astype(np.int16)
        g = arr[:, :, 1].astype(np.int16)
        b = arr[:, :, 2].astype(np.int16)
        a = arr[:, :, 3]
        yy, xx = np.indices((h, w))
        keep = (a > 20) & (r > 100) & (r > g * 1.7) & (r > b * 1.15) & (xx > w * 0.48)
        arr[~keep] = 0
        ys, xs = np.where(arr[:, :, 3] > 8)
        if len(ys):
            crop = arr[int(ys.min()):int(ys.max()) + 1, int(xs.min()):int(xs.max()) + 1]
            out = np.zeros((crop.shape[0] + 12, crop.shape[1] + 12, 4), np.uint8)
            out[6:6 + crop.shape[0], 6:6 + crop.shape[1]] = crop
            Image.fromarray(out, "RGBA").save(os.path.join(BOSS, "caballero_sword.png"))

    sheet.save(os.path.join(BOSS, "caballero_frames.png"))
    print("sheet", sheet.size, "frames", len(mapping))
    write_frames(mapping)
    contact(sheet)
    write_effects(effects)


def write_effects(effects):
    for (kind, idx), patch in effects.items():
        if patch is None:
            continue
        if kind == "impact":
            Image.fromarray(patch, "RGBA").save(os.path.join(BOSS, "caballero_impact.png"))
        else:
            Image.fromarray(patch, "RGBA").save(os.path.join(BOSS, "caballero_%s_%d.png" % (kind, idx)))
    # effect SpriteFrames
    lines = ["[gd_resource type=\"SpriteFrames\" load_steps=5 format=3]", ""]
    lines.append("[ext_resource type=\"Texture2D\" path=\"res://Assets/BOSS/caballero_slash_0.png\" id=\"1_s0\"]")
    lines.append("[ext_resource type=\"Texture2D\" path=\"res://Assets/BOSS/caballero_slash_1.png\" id=\"1_s1\"]")
    lines.append("[ext_resource type=\"Texture2D\" path=\"res://Assets/BOSS/caballero_slash_2.png\" id=\"1_s2\"]")
    lines += ["[resource]", "animations = [", "{", "\"frames\": ["]
    for i in range(3):
        lines += ["{", "\"duration\": 1.0,", "\"texture\": ExtResource(\"1_s%d\")" % i, "},"]
    lines += ["]", "\"loop\": false,", "\"name\": &\"slash\",", "\"speed\": 14.0", "},", "]"]
    with open(os.path.join(BOSS, "caballero_slash.tres"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines))
    lines = ["[gd_resource type=\"SpriteFrames\" load_steps=4 format=3]", ""]
    lines.append("[ext_resource type=\"Texture2D\" path=\"res://Assets/BOSS/caballero_fireball_0.png\" id=\"1_f0\"]")
    lines.append("[ext_resource type=\"Texture2D\" path=\"res://Assets/BOSS/caballero_fireball_1.png\" id=\"1_f1\"]")
    lines += ["[resource]", "animations = [", "{", "\"frames\": ["]
    for i in range(2):
        lines += ["{", "\"duration\": 1.0,", "\"texture\": ExtResource(\"1_f%d\")" % i, "},"]
    lines += ["]", "\"loop\": true,", "\"name\": &\"fly\",", "\"speed\": 12.0", "},", "]"]
    with open(os.path.join(BOSS, "caballero_fireball.tres"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines))


def write_frames(mapping):
    anims = []
    for name, speed, loop, keys in anim_keys_global:
        fs = [mapping[(name, i)] for i in range(len(keys)) if (name, i) in mapping]
        if fs:
            anims.append((name, speed, loop, fs))
    lines = ["[gd_resource type=\"SpriteFrames\" load_steps=%d format=3]" % (2 + sum(len(x[3]) for x in anims)), ""]
    lines.append("[ext_resource type=\"Texture2D\" path=\"res://Assets/BOSS/caballero_frames.png\" id=\"1_sheet\"]")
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
        lines += ["],", "\"loop\": %s," % ("true" if loop else "false"), "\"name\": &\"%s\"," % name, "\"speed\": %.1f" % speed, "},"]
    lines += ["]", ""]
    with open(os.path.join(BOSS, "caballero_frames.tres"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines))
    print("anims", len(anims))


def contact(sheet):
    cell = 110
    out = Image.new("RGB", (cell * 9, cell * len(anim_keys_global)), (24, 24, 30))
    d = ImageDraw.Draw(out)
    for r, (name, _s, _l, keys) in enumerate(anim_keys_global):
        for c in range(min(9, len(keys))):
            fr = sheet.crop((c * CELL_W, r * CELL_H, (c + 1) * CELL_W, (r + 1) * CELL_H)).resize((cell, cell), Image.LANCZOS)
            out.paste(fr, (c * cell, r * cell), fr)
        d.text((3, r * cell + 3), name, fill=(255, 230, 180))
    out.save(os.path.join(ANALYSIS, "caballero_contact.png"))


anim_keys_global = []
if __name__ == "__main__":
    main()
