"""Final boss asset builder for the compact reference sheet in Assets/BOSS/JEFE.png.

The sheet is a labelled reference with fewer, cleaner poses.  This script
removes the labels, extracts every pose from the real sprite bounds, aligns
it on a common ground line and writes the final SpriteFrames and effect
strips.  Only the offensive + requested defensive animations are exported.
"""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
import os
from collections import deque

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BOSS_DIR = os.path.join(ROOT, "Assets", "BOSS")
ANALYSIS = os.path.join(ROOT, "tools", "sheet_analysis")
os.makedirs(ANALYSIS, exist_ok=True)

JEFE = os.path.join(BOSS_DIR, "JEFE.png")
EFECTOS = os.path.join(BOSS_DIR, "EFECTOS.png")

CELL_W = 220
CELL_H = 170
BASELINE = 160
CENTER_X = 110

GROUPS = [
    ("idle", 0, 620, 51, 174, 4, 0),
    ("walk", 840, 1335, 51, 174, 4, 0),
    ("run", 0, 700, 230, 352, 5, 0),
    ("jump", 880, 1336, 230, 352, 5, -8),
    ("fall", 0, 540, 410, 507, 3, -4),
    ("roll", 850, 1400, 410, 507, 5, 0),
    ("attack_normal", 0, 735, 545, 677, 4, 0),
    ("attack_strong", 850, 1405, 545, 677, 3, 0),
    ("special", 0, 970, 730, 833, 6, 0),
    ("block", 990, 1370, 730, 833, 3, 0),
    ("hurt", 0, 470, 896, 997, 4, 0),
    ("death", 530, 855, 896, 997, 4, 0),
    ("intro", 1070, 1420, 896, 997, 3, 0),
]

LABEL_RECTS = [
    (50, 0, 330, 50), (800, 0, 1070, 50),
    (50, 175, 330, 246), (780, 175, 1080, 246),
    (40, 350, 410, 416), (760, 350, 1120, 416),
    (50, 483, 390, 552), (790, 483, 1130, 552),
    (40, 658, 420, 728), (930, 658, 1230, 728),
    (40, 823, 330, 896), (480, 823, 690, 896), (1040, 823, 1340, 896),
]

ANIMATIONS = [
    ("idle", 6.0, True, [("idle", i) for i in range(4)]),
    ("walk", 8.0, True, [("walk", i) for i in range(4)]),
    ("run", 12.0, True, [("run", i) for i in range(5)]),
    ("jump", 10.0, False, [("jump", 0), ("jump", 1), ("jump", 4)]),
    ("fall", 10.0, False, [("fall", 0)]),
    ("land", 8.0, False, [("fall", 1), ("fall", 2)]),
    ("roll", 10.0, False, [("roll", i) for i in range(5)]),
    ("attack_normal_windup", 6.0, False, [("attack_normal", 0)]),
    ("attack_normal", 12.0, False, [("attack_normal", i) for i in range(1, 4)]),
    ("attack_up_windup", 6.0, False, [("attack_strong", 0)]),
    ("attack_up", 8.0, False, [("attack_strong", 1), ("attack_strong", 2)]),
    ("air_attack", 12.0, False, [("attack_normal", i) for i in range(1, 4)]),
    ("special_windup", 6.0, False, [("special", i) for i in range(3)]),
    ("special_cast", 8.0, False, [("special", 2), ("special", 3)]),
    ("arrow_windup", 6.0, False, [("special", 0), ("special", 1)]),
    ("arrow_shoot", 11.0, False, [("special", 2), ("special", 3)]),
    ("block", 8.0, True, [("block", i) for i in range(3)]),
    ("hurt", 12.0, False, [("hurt", i) for i in range(4)]),
    ("death", 6.0, False, [("death", i) for i in range(4)]),
    ("intro", 6.0, False, [("intro", i) for i in range(3)]),
    ("attack", 12.0, False, [("attack_normal", i) for i in range(1, 4)]),
]

EFFECT_ROWS = [
    ("fx_orbe", (0, 175), 9, (176, 176), (88, 88)),
    ("fx_filo_suelo", (175, 362), 8, (220, 200), (110, 192)),
    ("fx_filo_aire", (376, 513), 6, (300, 160), (150, 80)),
    ("fx_flecha", (535, 690), 5, (380, 112), (190, 56)),
    ("fx_impacto", (860, 1008), 4, (400, 200), (200, 192)),
]


def label_components(mask):
    h, w = mask.shape
    labels = np.zeros((h, w), np.int32)
    comps = []
    cur = 0
    for y in range(h):
        row = mask[y]
        for x in range(w):
            if row[x] and labels[y, x] == 0:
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
                    if cy > 0 and mask[cy - 1, cx] and labels[cy - 1, cx] == 0:
                        labels[cy - 1, cx] = cur
                        stack.append((cy - 1, cx))
                    if cy + 1 < h and mask[cy + 1, cx] and labels[cy + 1, cx] == 0:
                        labels[cy + 1, cx] = cur
                        stack.append((cy + 1, cx))
                    if cx > 0 and mask[cy, cx - 1] and labels[cy, cx - 1] == 0:
                        labels[cy, cx - 1] = cur
                        stack.append((cy, cx - 1))
                    if cx + 1 < w and mask[cy, cx + 1] and labels[cy, cx + 1] == 0:
                        labels[cy, cx + 1] = cur
                        stack.append((cy, cx + 1))
                comps.append({"id": cur, "n": n,
                              "bbox": (minx, miny, maxx - minx + 1, maxy - miny + 1)})
    return labels, comps


def fill_holes(mask):
    h, w = mask.shape
    free = ~mask
    reach = np.zeros((h, w), bool)
    dq = deque()
    for x in range(w):
        if free[0, x]:
            reach[0, x] = True
            dq.append((0, x))
        if free[h - 1, x]:
            reach[h - 1, x] = True
            dq.append((h - 1, x))
    for y in range(h):
        if free[y, 0]:
            reach[y, 0] = True
            dq.append((y, 0))
        if free[y, w - 1]:
            reach[y, w - 1] = True
            dq.append((y, w - 1))
    while dq:
        cy, cx = dq.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < h and 0 <= nx < w and free[ny, nx] and not reach[ny, nx]:
                reach[ny, nx] = True
                dq.append((ny, nx))
    return mask | (free & ~reach)


def bbox_of(mask):
    ys, xs = np.where(mask)
    if len(ys) == 0:
        return None
    return int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())


def head_center_x(arr, bbox):
    x0, y0, x1, y1 = bbox
    if y1 <= y0:
        return (x0 + x1) * 0.5
    top = y0 + max(3, int((y1 - y0 + 1) * 0.24))
    region = arr[y0:top + 1, x0:x1 + 1]
    rgb = region[:, :, :3]
    alpha = region[:, :, 3]
    bright = rgb.max(axis=2)
    mask = (alpha > 64) & (bright < 150)
    ys, xs = np.where(mask)
    if len(xs) == 0:
        return (x0 + x1) * 0.5
    return x0 + float(xs.mean())


def extract_boss():
    src = np.array(Image.open(JEFE).convert("RGBA")).astype(np.uint8)
    for x0, y0, x1, y1 in LABEL_RECTS:
        src[y0:y1, x0:x1, 3] = 0
    max_cols = max(len(a[3]) for a in ANIMATIONS)
    rows = len(GROUPS)
    sheet = Image.new("RGBA", (CELL_W * max_cols, CELL_H * rows), (0, 0, 0, 0))
    cell_map = {}

    for row_index, (gname, gx0, gx1, y0, y1, count, voffset) in enumerate(GROUPS):
        band = src[y0:y1, gx0:gx1]
        alpha = band[:, :, 3]
        cols = (alpha > 8).any(axis=0)
        xs = np.where(cols)[0]
        if len(xs) == 0:
            print("WARNING empty group", gname)
            continue
        cx0, cx1 = int(xs.min()), int(xs.max())
        width = cx1 - cx0 + 1
        prepared = []
        for ci in range(count):
            a0 = gx0 + cx0 + int(round(width * ci / count))
            a1 = gx0 + cx0 + int(round(width * (ci + 1) / count))
            cell = src[y0:y1, a0:a1]
            mask = cell[:, :, 3] > 8
            if not mask.any():
                print("WARNING empty cell", gname, ci)
                continue
            labels, comps = label_components(mask)
            comps.sort(key=lambda c: c["n"], reverse=True)
            main_area = comps[0]["n"]
            keep = np.zeros_like(mask)
            for c in comps:
                if c["n"] == main_area or c["n"] >= 200:
                    keep |= labels == c["id"]
            keep = fill_holes(keep)
            grow = Image.fromarray((keep * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))
            keep_soft = np.array(grow) > 0
            out = cell.copy()
            out[:, :, 3] = np.where(keep_soft, cell[:, :, 3], 0)
            out[~keep_soft] = 0
            bb = bbox_of((out[:, :, 3] > 4))
            if bb is None:
                continue
            prepared.append((ci, a0, a1, out, bb))
        if not prepared:
            continue
        anchors = sorted(head_center_x(p[3], p[4]) for p in prepared)
        anchor = anchors[len(anchors) // 2]
        for ci, a0, a1, out, bb in prepared:
            bx0, by0, bx1, by1 = bb
            dest_x = int(round(CENTER_X - anchor))
            dest_y = int(round(BASELINE - by1 + voffset))
            patch = out[by0:by1 + 1, bx0:bx1 + 1]
            patch_x = dest_x + bx0
            sheet.alpha_composite(Image.fromarray(patch, "RGBA"),
                                  (ci * CELL_W + patch_x, row_index * CELL_H + dest_y))
            cell_map[(gname, ci)] = (ci * CELL_W, row_index * CELL_H, CELL_W, CELL_H)
            print("boss %-14s %d bbox=(%d,%d,%dx%d) anchor=%.1f dest=(%d,%d)" % (
                gname, ci, bx0, by0, bx1 - bx0 + 1, by1 - by0 + 1, anchor, dest_x, dest_y))

    out_path = os.path.join(BOSS_DIR, "boss_frames.png")
    sheet.save(out_path)
    print("wrote", out_path, sheet.size)
    return cell_map


def write_sprite_frames(path, texture_path, animations):
    load_steps = 2 + sum(len(a[3]) for a in animations)
    lines = ["[gd_resource type=\"SpriteFrames\" load_steps=%d format=3]" % load_steps, ""]
    lines.append("[ext_resource type=\"Texture2D\" path=\"%s\" id=\"1_sheet\"]" % texture_path)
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
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines))
    print("wrote", path)


def build_boss_resource(cell_map):
    animations = []
    for name, speed, loop, frames in ANIMATIONS:
        regions = [cell_map[key] for key in frames if key in cell_map]
        if regions:
            animations.append((name, speed, loop, regions))
    write_sprite_frames(os.path.join(BOSS_DIR, "frames.tres"),
                        "res://Assets/BOSS/boss_frames.png", animations)


def extract_effects():
    src = np.array(Image.open(EFECTOS).convert("RGBA"))
    for name, (y0, y1), count, (cw, ch), (ax, ay) in EFFECT_ROWS:
        band = src[y0:y1]
        cuts = [int(round(band.shape[1] * j / count)) for j in range(count + 1)]
        strip = Image.new("RGBA", (cw * count, ch), (0, 0, 0, 0))
        for gi in range(count):
            cx0, cx1 = cuts[gi], cuts[gi + 1]
            cell = band[:, cx0:cx1]
            cmask = cell[:, :, 3] > 8
            if not cmask.any():
                continue
            labels, comps = label_components(cmask)
            comps.sort(key=lambda c: c["n"], reverse=True)
            main_area = comps[0]["n"]
            keep = np.zeros_like(cmask)
            for c in comps:
                bx, by, bw, bh = c["bbox"]
                edge = bx <= 2 or bx + bw >= (cx1 - cx0) - 2
                if c["n"] == main_area or c["n"] >= 400 or (not edge and c["n"] >= 120):
                    keep |= labels == c["id"]
            keep = fill_holes(keep)
            grow = Image.fromarray((keep * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))
            keep_soft = np.array(grow) > 0
            out = cell.copy()
            out[:, :, 3] = np.where(keep_soft, cell[:, :, 3], 0)
            out[~keep_soft] = 0
            bb = bbox_of((out[:, :, 3] > 4))
            if bb is None:
                continue
            bx0, by0, bx1, by1 = bb
            cell_w = cx1 - cx0
            dest_x = gi * cw + ax - cell_w // 2
            if name == "fx_orbe":
                dest_y = ay - (y1 - y0) // 2
            elif name in ("fx_filo_suelo", "fx_impacto"):
                dest_y = ay - by1
            else:
                dest_y = ay - (by0 + by1) // 2
            patch = out[by0:by1 + 1, bx0:bx1 + 1]
            strip.alpha_composite(Image.fromarray(patch, "RGBA"), (dest_x + bx0, dest_y + by0))
            cell_img = strip.crop((gi * cw, 0, (gi + 1) * cw, ch))
            arr = np.array(cell_img).astype(np.float32)
            yy, xx = np.mgrid[0:ch, 0:cw].astype(np.float32)
            if name == "fx_orbe":
                nx = (xx - ax) / 78.0
                ny = (yy - ay) / 78.0
                rr = np.sqrt(nx * nx + ny * ny)
                m = np.clip((1.0 - rr) / 0.16, 0.0, 1.0)
                m = m * m * (3.0 - 2.0 * m)
            elif name == "fx_filo_aire":
                nx = (xx - ax) / 145.0
                ny = (yy - ay) / 72.0
                rr = np.sqrt(nx * nx + ny * ny)
                m = np.clip((1.0 - rr) / 0.12, 0.0, 1.0)
                m = m * m * (3.0 - 2.0 * m)
            else:
                m = np.ones((ch, cw), np.float32)
                for i in range(16):
                    m[:, i] *= i / 16.0
                    m[:, cw - 1 - i] *= i / 16.0
                for i in range(12):
                    m[i, :] *= i / 12.0
            arr[:, :, 3] *= m
            arr[arr[:, :, 3] < 2] = 0
            strip.paste(Image.fromarray(arr.astype(np.uint8), "RGBA"), (gi * cw, 0))
        out_path = os.path.join(BOSS_DIR, name + ".png")
        strip.save(out_path)
        print("wrote", out_path, strip.size)


def build_effect_resources():
    specs = {
        "fx_orbe": (9, 176, 176),
        "fx_filo_suelo": (8, 220, 200),
        "fx_filo_aire": (6, 300, 160),
        "fx_flecha": (5, 380, 112),
        "fx_impacto": (4, 400, 200),
    }
    for name, (count, w, h) in specs.items():
        if name == "fx_impacto":
            frames = [(3 * w, 0, w, h)]
            animations = [(name, 10.0, False, frames)]
        else:
            frames = [(i * w, 0, w, h) for i in range(count)]
            animations = [(name, 14.0, True, frames)]
        write_sprite_frames(os.path.join(BOSS_DIR, name + ".tres"),
                            "res://Assets/BOSS/%s.png" % name, animations)


def contact_sheet():
    sheet = Image.open(os.path.join(BOSS_DIR, "boss_frames.png")).convert("RGBA")
    cell = 120
    out = Image.new("RGB", (cell * 9, cell * len(ANIMATIONS)), (28, 28, 34))
    d = ImageDraw.Draw(out)
    for r, (name, _speed, _loop, frames) in enumerate(ANIMATIONS):
        for c, (gname, idx) in enumerate(frames[:9]):
            row = next(i for i, g in enumerate(GROUPS) if g[0] == gname)
            fr = sheet.crop((idx * CELL_W, row * CELL_H, (idx + 1) * CELL_W, (row + 1) * CELL_H))
            fr = fr.resize((cell, cell), Image.LANCZOS)
            out.paste(fr, (c * cell, r * cell), fr)
        d.text((3, r * cell + 3), name, fill=(255, 230, 180))
    out.save(os.path.join(ANALYSIS, "boss_final_contact.png"))
    print("wrote contact sheet")


def main():
    cell_map = extract_boss()
    build_boss_resource(cell_map)
    extract_effects()
    build_effect_resources()
    contact_sheet()


if __name__ == "__main__":
    main()
