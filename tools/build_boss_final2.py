"""Clean boss builder v2.

The source sheet is a 14-column collage.  For every pose we locate the boss
silhouette (tall component close to the row ground line), crop a fixed window
around that silhouette and drop everything outside it.  That keeps the body,
red cape and sword together and excludes effects bleeding in from neighbouring
poses.
"""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
import os
from collections import deque

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BOSS_DIR = os.path.join(ROOT, "Assets", "BOSS")
ANALYSIS = os.path.join(ROOT, "tools", "sheet_analysis")
os.makedirs(ANALYSIS, exist_ok=True)
SOURCE = os.path.join(BOSS_DIR, "NUEVOSEFECTOS.png")

CELL_W, CELL_H = 220, 170
BASELINE, CENTER_X = 155, 110
ROW_BANDS = [(24, 119), (154, 269), (306, 403), (449, 556), (591, 683), (709, 800)]
COL_W = 1536 / 14

ANIMATIONS = [
    ("idle", 7.0, True, [(0, i) for i in range(0, 7)]),
    ("walk", 9.0, True, [(0, i) for i in range(7, 14)]),
    ("run", 12.0, True, [(1, i) for i in range(0, 7)]),
    ("jump", 10.0, False, [(1, i) for i in range(7, 14)]),
    ("fall", 10.0, False, [(2, 0), (2, 1), (2, 2)]),
    ("land", 9.0, False, [(2, 3), (2, 4), (2, 5)]),
    ("roll", 10.0, False, [(2, 0), (2, 1), (2, 2)]),
    ("attack_normal_windup", 6.0, False, [(0, 0)]),
    ("attack_normal", 12.0, False, [(2, i) for i in range(9, 14)]),
    ("attack_up_windup", 6.0, False, [(0, 0)]),
    ("attack_up", 10.0, False, [(3, i) for i in range(10, 13)]),
    ("air_attack", 12.0, False, [(2, i) for i in range(9, 14)]),
    ("special_windup", 6.0, False, [(0, 0), (0, 1)]),
    ("special_cast", 8.0, False, [(0, 1), (0, 2)]),
    ("arrow_windup", 6.0, False, [(0, 0), (0, 1)]),
    ("arrow_shoot", 11.0, False, [(0, 1), (0, 2)]),
    ("block", 8.0, True, [(5, i) for i in range(5)]),
    ("hurt", 12.0, False, [(4, i) for i in range(0, 7)]),
    ("death", 6.0, False, [(4, i) for i in range(7, 14)]),
    ("intro", 6.0, False, [(0, 0), (0, 1), (0, 2), (0, 3)]),
    ("attack", 12.0, False, [(2, i) for i in range(9, 14)]),
]


def remove_background(img):
    a = np.array(img.convert("RGBA")).astype(np.uint8)
    bright = a[:, :, :3].max(axis=2)
    bg = bright <= 12
    h, w = bg.shape
    reach = np.zeros_like(bg)
    dq = deque()
    for x in range(w):
        if bg[0, x]:
            reach[0, x] = True
            dq.append((0, x))
        if bg[h - 1, x]:
            reach[h - 1, x] = True
            dq.append((h - 1, x))
    for y in range(h):
        if bg[y, 0]:
            reach[y, 0] = True
            dq.append((y, 0))
        if bg[y, w - 1]:
            reach[y, w - 1] = True
            dq.append((y, w - 1))
    while dq:
        cy, cx = dq.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < h and 0 <= nx < w and bg[ny, nx] and not reach[ny, nx]:
                reach[ny, nx] = True
                dq.append((ny, nx))
    out = a.copy()
    out[reach, 3] = 0
    out[~reach, 3] = 255
    alpha = Image.fromarray(out[:, :, 3]).filter(ImageFilter.GaussianBlur(0.6))
    out[:, :, 3] = np.array(alpha)
    out[out[:, :, 3] < 8, 3] = 0
    return out


def label_components(mask):
    h, w = mask.shape
    labels = np.zeros((h, w), np.int32)
    comps = []
    cur = 0
    for y in range(h):
        for x in range(w):
            if mask[y, x] and labels[y, x] == 0:
                cur += 1
                stack = [(y, x)]
                labels[y, x] = cur
                n = 0
                minx = maxx = x
                miny = maxy = y
                while stack:
                    cy, cx = stack.pop()
                    n += 1
                    minx = min(minx, cx)
                    maxx = max(maxx, cx)
                    miny = min(miny, cy)
                    maxy = max(maxy, cy)
                    for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                        if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and labels[ny, nx] == 0:
                            labels[ny, nx] = cur
                            stack.append((ny, nx))
                comps.append({"id": cur, "n": n,
                              "bbox": (minx, miny, maxx - minx + 1, maxy - miny + 1)})
    return labels, comps


def main():
    raw = Image.open(SOURCE)
    arr = remove_background(raw)
    fg = arr[:, :, 3] > 8
    sheet = Image.new("RGBA", (CELL_W * 14, CELL_H * len(ROW_BANDS)), (0, 0, 0, 0))
    cell_map = {}
    for r, (y0, y1) in enumerate(ROW_BANDS):
        band = arr[y0:y1 + 1]
        band_fg = fg[y0:y1 + 1]
        all_ys, _ = np.where(band_fg)
        row_bottom = int(all_ys.max())
        for c in range(14):
            x0 = int(round(c * COL_W))
            x1 = int(round((c + 1) * COL_W))
            cell = band[:, x0:x1]
            mask = cell[:, :, 3] > 8
            if not mask.any():
                continue
            labels, comps = label_components(mask)
            comps = [k for k in comps if k["n"] >= 40]
            if not comps:
                continue

            def score(k):
                bx, by, bw, bh = k["bbox"]
                bottom = by + bh - 1
                # Tall narrow silhouette near the ground is the boss; wide
                # flat shapes are slashes/portals.
                ratio = bh * bh / max(1.0, float(bw))
                ground = max(0, 25 - abs(row_bottom - bottom))
                return ratio + ground * 3.0 + min(k["n"], 4000) * 0.01

            main = max(comps, key=score)
            bx, by, bw, bh = main["bbox"]
            body_cx = bx + bw * 0.5
            body_bottom = by + bh - 1
            # Fixed window around the character; excludes neighbouring poses.
            wx0 = max(0, int(round(body_cx - 58)))
            wx1 = min(cell.shape[1], int(round(body_cx + 58)))
            wy0 = max(0, body_bottom - 125)
            wy1 = min(cell.shape[0], body_bottom + 9)
            out = cell[wy0:wy1, wx0:wx1].copy()
            out[out[:, :, 3] <= 8] = 0

            # Black keying can split the red cape from the black shoulder.
            # Bridge close large pieces with a thin dark-red strap so the
            # cape reads as part of the boss instead of a floating image.
            out_img = Image.fromarray(out, "RGBA")
            d = ImageDraw.Draw(out_img)
            for i in range(len(comps)):
                for j in range(i + 1, len(comps)):
                    a = comps[i]["bbox"]
                    b = comps[j]["bbox"]
                    ax, ay, aw, ah = a
                    bx, by, bw, bh = b
                    if comps[i]["n"] < 120 or comps[j]["n"] < 120:
                        continue
                    gx = max(0, bx - (ax + aw - 1), ax - (bx + bw - 1))
                    gy = max(0, by - (ay + ah - 1), ay - (by + bh - 1))
                    if gx > 32 or gy > 32:
                        continue
                    acx, acy = ax + aw * 0.5, ay + ah * 0.5
                    bcx, bcy = bx + bw * 0.5, by + bh * 0.5
                    p1 = (min(max(bcx, ax), ax + aw - 1), min(max(bcy, ay), ay + ah - 1))
                    p2 = (min(max(acx, bx), bx + bw - 1), min(max(acy, by), by + bh - 1))
                    d.line([p1, p2], fill=(24, 0, 0, 255), width=8)
            out = np.array(out_img)
            bb = np.where(out[:, :, 3] > 4)
            if len(bb[0]) == 0:
                continue
            by0, by1 = int(bb[0].min()), int(bb[0].max())
            bx0, bx1 = int(bb[1].min()), int(bb[1].max())
            patch = out[by0:by1 + 1, bx0:bx1 + 1]
            dest_x = int(round(CENTER_X - body_cx)) + wx0
            dest_y = int(round(BASELINE - body_bottom)) + wy0
            sheet.alpha_composite(Image.fromarray(patch, "RGBA"),
                                  (c * CELL_W + dest_x + bx0, r * CELL_H + dest_y + by0))
            cell_map[(r, c)] = (c * CELL_W, r * CELL_H, CELL_W, CELL_H)
        print("row", r, "ok")
    sheet.save(os.path.join(BOSS_DIR, "boss_frames.png"))
    print("sheet", sheet.size)
    write_frames(cell_map)
    contact_sheet()


def write_frames(cell_map):
    animations = []
    for name, speed, loop, keys in ANIMATIONS:
        regions = [cell_map[k] for k in keys if k in cell_map]
        if regions:
            animations.append((name, speed, loop, regions))
    lines = ["[gd_resource type=\"SpriteFrames\" load_steps=%d format=3]" % (2 + sum(len(a[3]) for a in animations)), ""]
    lines.append("[ext_resource type=\"Texture2D\" path=\"res://Assets/BOSS/boss_frames.png\" id=\"1_sheet\"]")
    lines.append("")
    for ai, (_n, _s, _l, frames) in enumerate(animations):
        for fi, fr in enumerate(frames):
            lines += ["[sub_resource type=\"AtlasTexture\" id=\"Atlas_%d_%d\"]" % (ai, fi),
                      "atlas = ExtResource(\"1_sheet\")",
                      "region = Rect2(%d, %d, %d, %d)" % fr, ""]
    lines.append("[resource]")
    lines.append("animations = [")
    for ai, (name, speed, loop, frames) in enumerate(animations):
        lines.append("{")
        lines.append("\"frames\": [")
        for fi in range(len(frames)):
            lines += ["{", "\"duration\": 1.0,", "\"texture\": SubResource(\"Atlas_%d_%d\")" % (ai, fi), "},"]
        lines += ["],", "\"loop\": %s," % ("true" if loop else "false"),
                  "\"name\": &\"%s\"," % name, "\"speed\": %.1f" % speed, "},"]
    lines += ["]", ""]
    with open(os.path.join(BOSS_DIR, "frames.tres"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines))
    print("frames.tres", len(animations))


def contact_sheet():
    sheet = Image.open(os.path.join(BOSS_DIR, "boss_frames.png")).convert("RGBA")
    cell = 130
    out = Image.new("RGB", (cell * 14, cell * len(ANIMATIONS)), (28, 28, 34))
    d = ImageDraw.Draw(out)
    for r, (name, _s, _l, keys) in enumerate(ANIMATIONS):
        for c, (row, col) in enumerate(keys):
            fr = sheet.crop((col * CELL_W, row * CELL_H, (col + 1) * CELL_W, (row + 1) * CELL_H))
            fr = fr.resize((cell, cell), Image.LANCZOS)
            out.paste(fr, (c * cell, r * cell), fr)
        d.text((3, r * cell + 3), name, fill=(255, 230, 180))
    out.save(os.path.join(ANALYSIS, "boss_nuevo_contact.png"))
    print("contact")


if __name__ == "__main__":
    main()
