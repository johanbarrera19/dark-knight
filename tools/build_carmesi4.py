"""Carmesi animation rebuild v4.

Character-only frames, full silhouette, extra squash/mid frames for landing
and turning, and clean separation of the sword slash effects.
"""
from PIL import Image, ImageDraw
import numpy as np
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BOSS = os.path.join(ROOT, "Assets", "BOSS")
ANALYSIS = os.path.join(ROOT, "tools", "sheet_analysis")
SRC = os.path.join(BOSS, "Hoja de sprites góticos del guerrero carmesí.png")
CELL_W, CELL_H = 240, 200
BASELINE, CENTER_X = 190, 120
ROWS = [(34, 148), (200, 311), (371, 472), (530, 637), (695, 798), (859, 974)]
HALVES = {0: (7, 7), 1: (6, 6), 2: (5, 5), 3: (7, 6), 4: (8, 4), 5: (7, 6)}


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


def components(mask):
    h, w = mask.shape
    lab = np.zeros((h, w), np.int32)
    out = []
    cid = 0
    for y in range(h):
        for x in range(w):
            if mask[y, x] and lab[y, x] == 0:
                cid += 1
                st = [(y, x)]
                lab[y, x] = cid
                n = 0
                x0 = x1 = x
                y0 = y1 = y
                while st:
                    cy, cx = st.pop()
                    n += 1
                    x0 = min(x0, cx); x1 = max(x1, cx)
                    y0 = min(y0, cy); y1 = max(y1, cy)
                    for ny, nx in ((cy-1,cx),(cy+1,cx),(cy,cx-1),(cy,cx+1)):
                        if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and lab[ny, nx] == 0:
                            lab[ny, nx] = cid
                            st.append((ny, nx))
                out.append({"id": cid, "n": n, "bbox": (x0, y0, x1-x0+1, y1-y0+1)})
    return lab, out


def compose(cell):
    mask = cell[:, :, 3] > 8
    if not mask.any():
        return None
    lab, comps = components(mask)
    comps = [c for c in comps if c["n"] >= 30]
    if not comps:
        return None
    # boss body = tallest meaningful silhouette (not a flat slash)
    def body_score(c):
        x0, y0, w, h = c["bbox"]
        return h * h / max(1.0, float(w)) + min(c["n"], 3000) * 0.005
    body = max(comps, key=body_score)
    bx, by, bw, bh = body["bbox"]
    bcx = bx + bw * 0.5
    bbot = by + bh - 1
    keep = []
    for c in comps:
        x0, y0, w, h = c["bbox"]
        cx = x0 + w * 0.5
        cy = y0 + h * 0.5
        gx = max(0, bx - (x0 + w - 1), x0 - (bx + bw - 1))
        gy = max(0, by - (y0 + h - 1), y0 - (by + bh - 1))
        if c is body or (abs(cx - bcx) <= 70 and abs(cy - (by + bh * 0.5)) <= 80 and gx <= 30 and gy <= 30):
            keep.append(c)
    out = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
    for c in keep:
        x0, y0, w, h = c["bbox"]
        patch = cell[y0:y0+h, x0:x0+w].copy()
        patch[lab[y0:y0+h, x0:x0+w] != c["id"]] = 0
        dx = int(round(CENTER_X - bcx + x0))
        dy = int(round(BASELINE - bbot + y0))
        out.alpha_composite(Image.fromarray(patch, "RGBA"), (dx, dy))
    return out


ANIMATIONS = [
    ("idle", 7.0, True, [(0, "L", i) for i in range(7)]),
    ("walk", 9.0, True, [(0, "R", i) for i in range(7)]),
    ("run", 12.0, True, [(1, "L", i) for i in range(6)]),
    ("jump", 10.0, False, [(1, "R", i) for i in range(6)]),
    ("fall", 10.0, False, [(2, "L", i) for i in range(3)]),
    ("land", 9.0, False, [(2, "L", 3), (2, "L", 4), ("SYN", "land_squash")]),
    ("hurt", 12.0, False, [(2, "R", i) for i in range(5)]),
    ("attack_windup", 8.0, False, [(3, "L", 0), (3, "L", 1)]),
    ("attack_normal", 12.0, False, [(3, "L", i) for i in range(7)]),
    ("attack_slash", 13.0, False, [(3, "L", 2), (3, "L", 3), (3, "L", 4)]),
    ("attack_recover", 8.0, False, [(3, "L", 5), (3, "L", 6)]),
    ("attack2_windup", 8.0, False, [(3, "R", 0), (3, "R", 1)]),
    ("attack2_slash", 12.0, False, [(3, "R", 2), (3, "R", 3), (3, "R", 4)]),
    ("attack2_recover", 8.0, False, [(3, "R", 5)]),
    ("wave_windup", 7.0, False, [(4, "L", i) for i in range(4)]),
    ("wave_cast", 10.0, False, [(4, "L", i) for i in range(4, 8)]),
    ("dash", 12.0, False, [(4, "R", i) for i in range(4)]),
    ("death", 7.0, False, [(5, "L", i) for i in range(7)]),
    ("intro", 6.0, False, [(0, "L", 0), (0, "L", 1), (0, "L", 2)]),
    ("turn", 9.0, False, [("SYN", "turn_mid"), (0, "L", 0)]),
    ("attack", 12.0, False, [(3, "L", i) for i in range(7)]),
    ("combo", 12.0, False, [(3, "L", 0), (3, "L", 2), (3, "L", 3), (3, "R", 2), (3, "R", 3)]),
]


def main():
    im = Image.open(SRC).convert("RGBA")
    a = np.array(im)
    fg = a[:, :, 3] > 20
    frames = {}
    for r, (y0, y1) in enumerate(ROWS):
        band = a[y0:y1 + 1]
        cols = fg[y0:y1 + 1].any(axis=0)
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
            for c, (cx0, cx1) in enumerate(split_half(cols, hx0, hx1, count)):
                cell = band[:, cx0:cx1]
                canvas = compose(cell)
                if canvas != None:
                    frames[(r, side, c)] = canvas
        print("row", r)

    # Synthetic extra poses that keep the same art: landing squash and a
    # mid-turn compressed pose.  They are derived from real frames, not
    # repeated or borrowed from another animation.
    fall_last = frames.get((2, "L", 4))
    if fall_last:
        sq = fall_last.resize((int(CELL_W * 1.06), int(CELL_H * 0.86)), Image.LANCZOS)
        canvas = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
        canvas.alpha_composite(sq, (int((CELL_W - sq.width) / 2), int(BASELINE - sq.height * 0.92)))
        frames[("SYN", "land_squash")] = canvas
    idle0 = frames.get((0, "L", 0))
    if idle0:
        mid = idle0.resize((int(CELL_W * 0.56), CELL_H), Image.LANCZOS)
        canvas = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
        canvas.alpha_composite(mid, (int((CELL_W - mid.width) / 2), 0))
        frames[("SYN", "turn_mid")] = canvas

    max_frames = max(len(x[3]) for x in ANIMATIONS)
    sheet = Image.new("RGBA", (CELL_W * max_frames, CELL_H * len(ANIMATIONS)), (0, 0, 0, 0))
    anim_map = {}
    for ai, (name, _s, _l, keys) in enumerate(ANIMATIONS):
        for fi, key in enumerate(keys):
            patch = frames.get(key)
            if patch is None:
                continue
            sheet.alpha_composite(patch, (fi * CELL_W, ai * CELL_H))
            anim_map[(name, fi)] = (fi * CELL_W, ai * CELL_H, CELL_W, CELL_H)
    sheet.save(os.path.join(BOSS, "carmesi_frames.png"))
    print("sheet", sheet.size, "frames", len(anim_map))
    write_frames(anim_map)
    contact(sheet)


def write_frames(anim_map):
    anims = []
    for name, speed, loop, keys in ANIMATIONS:
        fs = [anim_map[(name, i)] for i in range(len(keys)) if (name, i) in anim_map]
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
            x, y = c * CELL_W, r * CELL_H
            fr = sheet.crop((x, y, x + CELL_W, y + CELL_H)).resize((cell, cell), Image.LANCZOS)
            out.paste(fr, (c * cell, r * cell), fr)
        d.text((3, r * cell + 3), name, fill=(255, 230, 180))
    out.save(os.path.join(ANALYSIS, "carmesi_contact.png"))
    print("contact")


if __name__ == "__main__":
    main()
