"""Build the final boss from Assets/BOSS/NUEVOSEFECTOS.png.

The new sheet has a black background and 6 rows of 14 boss poses plus effect
rows.  This script removes the border-connected black background, splits each
row into its 14 real poses using the actual gaps, normalises every pose on a
common baseline and writes boss_frames.png + frames.tres.

Animations are rebuilt from scratch; no frames from the previous boss sheet
are reused.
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

CELL_W = 220
CELL_H = 170
BASELINE = 155
CENTER_X = 110

ROW_BANDS = [
    (24, 119),   # idle / walk
    (154, 269),  # run / jump
    (306, 403),  # fall-land / attack normal
    (449, 556),  # special / attack strong
    (591, 683),  # hurt / death
    (709, 800),  # block / ground special
]

# name, speed, loop, [(row, col), ...]
ANIMATIONS = [
    ("idle", 7.0, True, [(0, i) for i in range(7)]),
    ("walk", 9.0, True, [(0, i) for i in range(7, 14)]),
    ("run", 12.0, True, [(1, i) for i in range(7)]),
    ("jump", 10.0, False, [(1, i) for i in range(7, 14)]),
    ("fall", 10.0, False, [(2, i) for i in range(0, 3)]),
    ("land", 9.0, False, [(2, 3), (2, 4), (2, 5)]),
    ("roll", 10.0, False, [(2, i) for i in range(0, 4)]),
    ("attack_normal_windup", 6.0, False, [(0, 0)]),
    ("attack_normal", 12.0, False, [(2, i) for i in range(9, 14)]),
    ("attack_up_windup", 6.0, False, [(0, 0)]),
    ("attack_up", 10.0, False, [(3, i) for i in range(10, 13)]),
    ("air_attack", 12.0, False, [(2, i) for i in range(9, 14)]),
    ("special_windup", 6.0, False, [(0, 0), (0, 1)]),
    ("special_cast", 8.0, False, [(0, 1), (0, 2), (0, 3)]),
    ("arrow_windup", 6.0, False, [(0, 0), (0, 1)]),
    ("arrow_shoot", 11.0, False, [(0, 2), (0, 3), (0, 4)]),
    ("block", 8.0, True, [(5, i) for i in range(0, 5)]),
    ("ground_windup", 8.0, False, [(5, 5)]),
    ("ground_cast", 10.0, False, [(5, 5), (5, 6)]),
    ("hurt", 12.0, False, [(4, i) for i in range(0, 7)]),
    ("death", 6.0, False, [(4, i) for i in range(7, 14)]),
    ("intro", 6.0, False, [(0, i) for i in range(0, 4)]),
    ("attack", 12.0, False, [(2, i) for i in range(7, 14)]),
]


def remove_background(img):
    a = np.array(img.convert("RGBA")).astype(np.uint8)
    rgb = a[:, :, :3]
    bright = rgb.max(axis=2)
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
                    if cx < minx:
                        minx = cx
                    if cx > maxx:
                        maxx = cx
                    if cy < miny:
                        miny = cy
                    if cy > maxy:
                        maxy = cy
                    for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                        if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and labels[ny, nx] == 0:
                            labels[ny, nx] = cur
                            stack.append((ny, nx))
                comps.append({"id": cur, "n": n,
                              "bbox": (minx, miny, maxx - minx + 1, maxy - miny + 1)})
    return labels, comps


def segment_row_groups(band_fg):
    """Group connected sprite pieces into the 14 real frames of a row."""
    mask = band_fg.copy()
    labels, comps = label_components(mask)
    comps = [c for c in comps if c["n"] >= 25]
    groups = []
    for c in sorted(comps, key=lambda k: k["bbox"][0]):
        x0, y0, w, h = c["bbox"]
        x1 = x0 + w - 1
        placed = False
        for g in groups:
            if x0 <= g["x1"] + 12 and x1 >= g["x0"] - 12:
                g["x0"] = min(g["x0"], x0)
                g["x1"] = max(g["x1"], x1)
                g["ids"].append(c["id"])
                placed = True
                break
        if not placed:
            groups.append({"x0": x0, "x1": x1, "ids": [c["id"]]})
    groups.sort(key=lambda g: g["x0"])
    # Detached pieces can create extra groups, and touching poses can merge.
    while len(groups) > 14:
        best = None
        best_gap = 1e9
        for i in range(len(groups) - 1):
            gap = groups[i + 1]["x0"] - groups[i]["x1"]
            if gap < best_gap:
                best_gap = gap
                best = i
        g = groups[best]
        g["x1"] = groups[best + 1]["x1"]
        g["ids"] += groups[best + 1]["ids"]
        del groups[best + 1]
    while len(groups) < 14:
        widest = max(groups, key=lambda g: g["x1"] - g["x0"])
        x0, x1 = widest["x0"], widest["x1"]
        cols = band_fg[:, x0:x1 + 1].any(axis=0)
        run = None
        gaps = []
        for i, v in enumerate(cols):
            if not v:
                if run is None:
                    run = i
            elif run is not None:
                gaps.append((run, i - 1))
                run = None
        if gaps:
            gap = max(gaps, key=lambda g: g[1] - g[0])
            cut = x0 + (gap[0] + gap[1]) // 2
        else:
            cut = (x0 + x1) // 2
        if cut <= x0 or cut >= x1:
            cut = (x0 + x1) // 2
        new_group = {"x0": cut, "x1": x1, "ids": []}
        widest["x1"] = cut - 1
        groups.append(new_group)
        groups.sort(key=lambda g: g["x0"])
    return [(max(0, g["x0"]), min(1535, g["x1"])) for g in groups]


def main():
    raw = Image.open(SOURCE)
    arr = remove_background(raw)
    fg = arr[:, :, 3] > 8
    max_cols = 14
    sheet = Image.new("RGBA", (CELL_W * max_cols, CELL_H * len(ROW_BANDS)), (0, 0, 0, 0))
    cell_map = {}

    for r, (y0, y1) in enumerate(ROW_BANDS):
        band_fg = fg[y0:y1 + 1]
        # The sheet is generated on a regular 14-column grid; using the real
        # cell boundaries is more reliable than trying to infer animation
        # boundaries from the (sometimes touching) silhouettes.
        frames = [(int(round(c * 1536 / 14)), int(round((c + 1) * 1536 / 14))) for c in range(14)]
        # Largest component of the row gives the ground/body reference.
        all_ys, all_xs = np.where(band_fg)
        row_bottom = int(all_ys.max())
        for c, (x0, x1) in enumerate(frames):
            cell = arr[y0:y1 + 1, x0:x1]
            mask = cell[:, :, 3] > 8
            if not mask.any():
                continue
            labels, comps = label_components(mask)
            # A component belongs to this cell only when its centre is in
            # the cell.  This retains the complete character (body, red cape,
            # sword) while rejecting pieces that bleed in from the next pose.
            comps = [k for k in comps if k["n"] >= 25]
            cell_w = cell.shape[1]
            keep = np.zeros_like(mask)
            kept = []
            for k in comps:
                kx, ky, kw, kh = k["bbox"]
                if 0 <= kx + kw * 0.5 <= cell_w:
                    keep |= labels == k["id"]
                    kept.append(k)
            if not kept:
                continue
            kept.sort(key=lambda k: k["n"], reverse=True)
            main = kept[0]
            mbx, mby, mbw, mbh = main["bbox"]
            body_cx = mbx + mbw * 0.5
            body_cy = mby + mbh * 0.5
            body_bottom = mby + mbh - 1
            # For jump frames keep the row's ground line so the artist's
            # airborne placement survives; the physics body provides the leap.
            if r == 1 and c >= 7:
                anchor_bottom = row_bottom
            else:
                anchor_bottom = body_bottom
            out = cell.copy()
            out[cell[:, :, 3] <= 8] = 0
            out[~keep] = 0
            bb = np.where(out[:, :, 3] > 4)
            if len(bb[0]) == 0:
                continue
            by0, by1 = int(bb[0].min()), int(bb[0].max())
            bx0, bx1 = int(bb[1].min()), int(bb[1].max())
            patch = out[by0:by1 + 1, bx0:bx1 + 1]
            dest_x = int(round(CENTER_X - body_cx))
            dest_y = int(round(BASELINE - anchor_bottom))
            sheet.alpha_composite(Image.fromarray(patch, "RGBA"),
                                  (c * CELL_W + dest_x + bx0, r * CELL_H + dest_y + by0))
            cell_map[(r, c)] = (c * CELL_W, r * CELL_H, CELL_W, CELL_H)
        print("row", r, "frames", len(frames))

    out_path = os.path.join(BOSS_DIR, "boss_frames.png")
    sheet.save(out_path)
    print("wrote", out_path, sheet.size)

    write_frames(cell_map)
    contact_sheet()


def write_frames(cell_map):
    animations = []
    for name, speed, loop, keys in ANIMATIONS:
        regions = [cell_map[k] for k in keys if k in cell_map]
        if regions:
            animations.append((name, speed, loop, regions))
    load_steps = 2 + sum(len(a[3]) for a in animations)
    lines = ["[gd_resource type=\"SpriteFrames\" load_steps=%d format=3]" % load_steps, ""]
    lines.append("[ext_resource type=\"Texture2D\" path=\"res://Assets/BOSS/boss_frames.png\" id=\"1_sheet\"]")
    lines.append("")
    for ai, (name, speed, loop, frames) in enumerate(animations):
        for fi, frame in enumerate(frames):
            lines.append("[sub_resource type=\"AtlasTexture\" id=\"Atlas_%d_%d\"]" % (ai, fi))
            lines.append("atlas = ExtResource(\"1_sheet\")")
            lines.append("region = Rect2(%d, %d, %d, %d)" % frame)
            lines.append("")
    lines.append("[resource]")
    lines.append("animations = [")
    for ai, (name, speed, loop, frames) in enumerate(animations):
        lines.append("{")
        lines.append("\"frames\": [")
        for fi in range(len(frames)):
            lines.append("{")
            lines.append("\"duration\": 1.0,")
            lines.append("\"texture\": SubResource(\"Atlas_%d_%d\")" % (ai, fi))
            lines.append("},")
        lines.append("],")
        lines.append("\"loop\": %s," % ("true" if loop else "false"))
        lines.append("\"name\": &\"%s\"," % name)
        lines.append("\"speed\": %.1f" % speed)
        lines.append("},")
    lines.append("]")
    lines.append("")
    with open(os.path.join(BOSS_DIR, "frames.tres"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines))
    print("wrote frames.tres")


def contact_sheet():
    sheet = Image.open(os.path.join(BOSS_DIR, "boss_frames.png")).convert("RGBA")
    cell = 130
    out = Image.new("RGB", (cell * 14, cell * len(ANIMATIONS)), (28, 28, 34))
    d = ImageDraw.Draw(out)
    for r, (name, _speed, _loop, keys) in enumerate(ANIMATIONS):
        for c, (row, col) in enumerate(keys):
            fr = sheet.crop((col * CELL_W, row * CELL_H, (col + 1) * CELL_W, (row + 1) * CELL_H))
            fr = fr.resize((cell, cell), Image.LANCZOS)
            out.paste(fr, (c * cell, r * cell), fr)
        d.text((3, r * cell + 3), name, fill=(255, 230, 180))
    out.save(os.path.join(ANALYSIS, "boss_nuevo_contact.png"))
    print("wrote contact")


if __name__ == "__main__":
    main()
