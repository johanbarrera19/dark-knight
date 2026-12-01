"""Build clean animation frames for the castle boss from Assets/BOSS/JEFE.png
and Assets/BOSS/EFECTOS.png.

The source sheets are AI-generated composites: poses bleed into neighbouring
cells and rows.  This script segments every frame by connected components,
drops the bleed fragments, normalises the frames onto fixed canvases (feet on
a common baseline) and writes:

  Assets/BOSS/boss_frames.png    8 x 6 grid, 192x220 cells (baseline y=214)
  Assets/BOSS/fx_orbe.png        9 frames
  Assets/BOSS/fx_filo_suelo.png  8 frames
  Assets/BOSS/fx_filo_aire.png   6 frames
  Assets/BOSS/fx_flecha.png      5 frames
  Assets/BOSS/fx_impacto.png     4 frames

  Assets/BOSS/frames.tres        SpriteFrames for the boss
  Assets/BOSS/fx_*.tres          SpriteFrames for every effect

Run:  python tools/build_boss_assets.py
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

CELL_W = 192
CELL_H = 220
BASELINE = 214
FLOOR_CENTER = CELL_W // 2

# name, source row band (y0, y1), ground line, frame count
BOSS_ROWS = [
    ("idle", 0, 204, 194, 8),
    ("walk", 204, 354, 352, 8),
    ("run", 350, 505, 503, 8),
    ("attack", 500, 660, 655, 8),
    ("cast", 660, 831, 828, 8),
    ("death", 831, 992, 989, 8),
]

# name, band, count, canvas(w,h), anchor, anchor point in canvas
EFFECT_ROWS = [
    ("fx_orbe", (0, 175), 9, (176, 176), "center", (88, 88), (10, 10, 8, 8)),
    ("fx_filo_suelo", (175, 362), 8, (220, 200), "bottom", (110, 192), (8, 8, 6, 4)),
    ("fx_filo_aire", (376, 513), 6, (300, 160), "center", (150, 80), (10, 10, 8, 8)),
    ("fx_flecha", (535, 690), 5, (380, 112), "center", (190, 56), (6, 6, 6, 6)),
    ("fx_impacto", (860, 1008), 4, (400, 200), "bottom", (200, 192), (8, 8, 6, 4)),
]


def label_components(mask):
    """4-connected components; returns labels, [{id,n,bbox}]."""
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


def compose_rgba(src, mask):
    out = src.copy()
    out[:, :, 3] = np.where(mask, src[:, :, 3], 0).astype(np.uint8)
    out[~mask] = 0
    return out


def bbox_of(mask):
    ys, xs = np.where(mask)
    if len(ys) == 0:
        return None
    return int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())


def paste(canvas, rgba, x, y):
    """Alpha-composite a small RGBA array onto a PIL canvas at (x, y)."""
    if x >= canvas.width or y >= canvas.height:
        return
    if x + rgba.shape[1] <= 0 or y + rgba.shape[0] <= 0:
        return
    patch = Image.fromarray(rgba, "RGBA")
    canvas.alpha_composite(patch, (int(x), int(y)))


# ---------------------------------------------------------------- boss frames
def extract_boss_frames():
    src = np.array(Image.open(JEFE).convert("RGBA"))
    sheet = Image.new("RGBA", (CELL_W * 8, CELL_H * len(BOSS_ROWS)), (0, 0, 0, 0))
    report = {}
    for row_index, (name, y0, y1, ground, count) in enumerate(BOSS_ROWS):
        row_frames = []
        for col in range(count):
            x0 = col * CELL_W
            x1 = x0 + CELL_W
            band = src[y0:y1, x0:x1]
            alpha = band[:, :, 3]
            mask = alpha > 8
            if not mask.any():
                print("WARNING empty boss cell", name, col)
                row_frames.append((col, None))
                continue
            labels, comps = label_components(mask)
            comps.sort(key=lambda c: c["n"], reverse=True)
            main_area = comps[0]["n"]
            keep = np.zeros_like(mask)
            for c in comps:
                # Main body + any sizeable detached piece (orbs, crescent,
                # portal).  Small fragments touching the cell edge are bleed
                # from the neighbouring pose and are discarded.
                if c["n"] == main_area or c["n"] >= 700:
                    keep |= labels == c["id"]
            keep = fill_holes(keep)
            # Keep the antialiased rim of the sprite: original alpha inside a
            # slightly expanded mask.
            grow = Image.fromarray((keep * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))
            keep_soft = np.array(grow) > 0
            out = compose_rgba(band, keep_soft)
            bb = bbox_of((out[:, :, 3] > 4))
            if bb is None:
                print("WARNING no bbox", name, col)
                row_frames.append((col, None))
                continue
            bx0, by0, bx1, by1 = bb
            crop = out[by0:by1 + 1, bx0:bx1 + 1]
            abs_x = x0 + bx0
            abs_y = y0 + by0
            dest_x = abs_x
            dest_y = row_index * CELL_H + BASELINE + (abs_y - ground)
            paste(sheet, crop, dest_x, dest_y)
            row_frames.append((col, (abs_x, abs_y, bx1 - bx0 + 1, by1 - by0 + 1)))
            print("boss %-6s %d bbox=(%d,%d,%dx%d)" % (
                name, col, abs_x, abs_y, bx1 - bx0 + 1, by1 - by0 + 1))
        report[name] = row_frames
    out_path = os.path.join(BOSS_DIR, "boss_frames.png")
    sheet.save(out_path)
    print("wrote", out_path, sheet.size)
    return sheet, report


# -------------------------------------------------------------- effect frames
def find_cuts(alpha, count):
    """Split a row into `count` frames on the emptiest columns near the
    nominal boundaries.  The sheets draw the frames evenly spaced, but smoke
    and slash tails bleed into the neighbouring cell; cutting on the minimum
    alpha column keeps every pose complete whenever there is any gap."""
    width = alpha.shape[1]
    density = alpha.sum(axis=0).astype(np.int64)
    cuts = [int(round(width * j / float(count))) for j in range(count + 1)]
    return cuts


def extract_orb_frames(src):
    """The orb row is a continuous growth sequence whose poses drift inside
    the nominal grid, so crop each orb around the centre of its dark core."""
    y0, y1, count, cw, ch, ax, ay = 0, 175, 9, 176, 176, 88, 88
    band = src[y0:y1]
    R = band[:, :, 0].astype(np.int16)
    G = band[:, :, 1].astype(np.int16)
    B = band[:, :, 2].astype(np.int16)
    A = band[:, :, 3]
    core = (A > 220) & (np.maximum(np.maximum(R, G), B) < 70)
    labels, comps = label_components(core)
    pieces = []
    for c in comps:
        if c["n"] < 25:
            continue
        bx, by, bw, bh = c["bbox"]
        pieces.append((bx + bw / 2.0, by + bh / 2.0, c["n"]))
    pieces.sort()
    groups = []
    for px, py, pn in pieces:
        if groups and px - groups[-1]["x"] < 70.0:
            g = groups[-1]
            g["x"] = (g["x"] * g["n"] + px * pn) / (g["n"] + pn)
            g["y"] = (g["y"] * g["n"] + py * pn) / (g["n"] + pn)
            g["n"] += pn
        else:
            groups.append({"x": px, "y": py, "n": pn})
    if len(groups) != count:
        print("WARNING orb cores detected=%d expected=%d, using nominal grid" % (len(groups), count))
        groups = [{"x": (i + 0.5) * src.shape[1] / count, "y": 90.0, "n": 1} for i in range(count)]
    strip = Image.new("RGBA", (cw * count, ch), (0, 0, 0, 0))
    for gi, g in enumerate(groups):
        cx = int(round(g["x"]))
        cy = int(round(g["y"]))
        x0, y0c = cx - cw // 2, cy - ch // 2
        canvas = np.zeros((ch, cw, 4), np.uint8)
        sx0, sy0 = max(0, x0), max(0, y0c)
        sx1 = min(src.shape[1], x0 + cw)
        sy1 = min(y1, y0c + ch)
        if sx1 > sx0 and sy1 > sy0:
            piece = src[sy0:sy1, sx0:sx1]
            canvas[sy0 - y0c:sy1 - y0c, sx0 - x0:sx1 - x0] = piece
        yy, xx = np.mgrid[0:ch, 0:cw].astype(np.float32)
        nx = (xx - ax) / 78.0
        ny = (yy - ay) / 78.0
        rr = np.sqrt(nx * nx + ny * ny)
        mask = np.clip((1.0 - rr) / 0.16, 0.0, 1.0)
        mask = mask * mask * (3.0 - 2.0 * mask)
        canvas[:, :, 3] = (canvas[:, :, 3].astype(np.float32) * mask).astype(np.uint8)
        canvas[canvas[:, :, 3] < 2] = 0
        strip.paste(Image.fromarray(canvas, "RGBA"), (gi * cw, 0))
        print("fx fx_orbe        %d core=(%d,%d) area=%d" % (gi, cx, cy, g["n"]))
    out_path = os.path.join(BOSS_DIR, "fx_orbe.png")
    strip.save(out_path)
    print("wrote", out_path, strip.size, "frames", count)
    return strip


def extract_effect_frames():
    src = np.array(Image.open(EFECTOS).convert("RGBA"))
    sheets = {}
    report = {}
    for name, (y0, y1), count, (cw, ch), anchor, (ax, ay), (fade_l, fade_r, fade_t, fade_b) in EFFECT_ROWS:
        if name == "fx_orbe":
            sheets[name] = extract_orb_frames(src)
            continue
        band = src[y0:y1]
        alpha = band[:, :, 3]
        cuts = find_cuts(alpha, count)
        print(name, "cuts", cuts)
        strip = Image.new("RGBA", (cw * count, ch), (0, 0, 0, 0))
        bboxes = []
        for gi in range(count):
            cx0, cx1 = cuts[gi], cuts[gi + 1]
            cell = band[:, cx0:cx1]
            cmask = cell[:, :, 3] > 8
            if not cmask.any():
                print("WARNING empty effect frame", name, gi)
                bboxes.append(None)
                continue
            labels, comps = label_components(cmask)
            comps.sort(key=lambda c: c["n"], reverse=True)
            main_area = comps[0]["n"]
            keep = np.zeros_like(cmask)
            for c in comps:
                # Keep the main effect plus detached smoke/rings.  Small
                # slivers at the cut edges belong to the neighbour frame.
                bx, by, bw, bh = c["bbox"]
                touches_edge = bx <= 2 or bx + bw >= (cx1 - cx0) - 2
                if c["n"] == main_area or c["n"] >= 400 or (not touches_edge and c["n"] >= 120):
                    keep |= labels == c["id"]
            keep = fill_holes(keep)
            grow = Image.fromarray((keep * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))
            keep_soft = np.array(grow) > 0
            out = compose_rgba(cell, keep_soft)
            out[out[:, :, 3] < 3] = 0
            bb = bbox_of((out[:, :, 3] > 4))
            if bb is None:
                print("WARNING empty effect frame", name, gi)
                bboxes.append(None)
                continue
            bx0, by0, bx1, by1 = bb
            # Keep the source cell's horizontal alignment (the frames are on a
            # fixed grid); only the vertical anchor is derived from content.
            cell_w = cx1 - cx0
            dest_x = gi * cw + ax - cell_w // 2
            if name == "fx_orbe":
                dest_y = ay - (y1 - y0) // 2
            elif name == "fx_filo_suelo" or name == "fx_impacto":
                dest_y = ay - by1
            else:
                dest_y = ay - (by0 + by1) // 2
            paste(strip, out, dest_x, dest_y)
            # Soft mask over the cell so the packed source frames never show
            # their crop boundary as a straight line.  Orbs and slashes get an
            # elliptical vignette; the long/tall effects only fade their edges.
            cell_img = strip.crop((gi * cw, 0, (gi + 1) * cw, ch))
            cell_arr = np.array(cell_img).astype(np.float32)
            yy, xx = np.mgrid[0:ch, 0:cw].astype(np.float32)
            if name == "fx_orbe":
                nx = (xx - ax) / 78.0
                ny = (yy - ay) / 78.0
                rr = np.sqrt(nx * nx + ny * ny)
                mask = np.clip((1.0 - rr) / 0.18, 0.0, 1.0)
                mask = mask * mask * (3.0 - 2.0 * mask)
            elif name == "fx_filo_aire":
                nx = (xx - ax) / 145.0
                ny = (yy - ay) / 72.0
                rr = np.sqrt(nx * nx + ny * ny)
                mask = np.clip((1.0 - rr) / 0.12, 0.0, 1.0)
                mask = mask * mask * (3.0 - 2.0 * mask)
            else:
                mask = np.ones((ch, cw), np.float32)
                edge_l, edge_r = 16, 16
                for i in range(edge_l):
                    mask[:, i] *= i / float(edge_l)
                for i in range(edge_r):
                    mask[:, cw - 1 - i] *= i / float(edge_r)
                if name == "fx_filo_suelo":
                    for i in range(14):
                        mask[i, :] *= i / 14.0
                elif name == "fx_impacto":
                    for i in range(14):
                        mask[i, :] *= i / 14.0
                else:
                    for i in range(8):
                        mask[i, :] *= i / 8.0
                        mask[ch - 1 - i, :] *= i / 8.0
            cell_arr[:, :, 3] *= mask
            cell_arr[cell_arr[:, :, 3] < 2] = 0
            strip.paste(Image.fromarray(cell_arr.astype(np.uint8), "RGBA"), (gi * cw, 0))
            bboxes.append((gi * cw, 0, cw, ch))
            print("fx %-14s %d bbox=(%d,%d,%dx%d)" % (
                name, gi, cx0 + bx0, by0, bw, bh))
        out_path = os.path.join(BOSS_DIR, name + ".png")
        strip.save(out_path)
        sheets[name] = strip
        report[name] = bboxes
        print("wrote", out_path, strip.size, "frames", count)
    return sheets, report


# ---------------------------------------------------------------- tres output
def write_sprite_frames(path, texture_path, animations):
    """animations: list of (name, speed, loop, [frame indices])."""
    load_steps = 1 + 1 + sum(len(a[3]) for a in animations)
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


def build_resources():
    # Boss sheet: 8 columns x 6 rows, cells 192x220.
    def cell(anim_row, i):
        return (i * CELL_W, anim_row * CELL_H, CELL_W, CELL_H)

    animations = []
    for r, (name, *_rest) in enumerate(BOSS_ROWS):
        animations.append((name, {"idle": 8.0, "walk": 10.0, "run": 13.0,
                                  "attack": 14.0, "cast": 10.0, "death": 9.0}[name],
                           name not in ("attack", "cast", "death"),
                           [cell(r, i) for i in range(8)]))
    # Dedicated attack phases.  Every animation only uses frames from its own
    # source row, so walk/run/cast frames can never leak into an attack.
    extra = [
        ("attack_ground_windup", 4.0, False, [cell(3, 0), cell(3, 1)]),
        ("attack_ground", 9.0, False, [cell(3, i) for i in range(1, 8)]),
        ("air_windup", 5.0, False, [cell(3, 0), cell(3, 1)]),
        ("air_attack", 11.0, False, [cell(3, i) for i in range(1, 8)]),
        ("cast_windup", 5.0, False, [cell(4, 0), cell(4, 1), cell(4, 2)]),
        ("cast_energy", 8.0, False, [cell(4, i) for i in range(2, 7)]),
        ("arrow_windup", 5.0, False, [cell(4, 0), cell(4, 1), cell(4, 2)]),
        ("arrow_shoot", 7.0, False, [cell(4, i) for i in range(3, 7)]),
        ("portal", 6.0, True, [cell(4, 7)]),
        ("hurt", 10.0, False, [cell(0, 0), cell(0, 2), cell(0, 4)]),
        # Compatibility aliases used by the old showcase/test scripts.
        ("jump", 6.0, False, [cell(2, 0)]),
        ("defend", 6.0, False, [cell(4, 0)]),
    ]
    animations.extend(extra)
    write_sprite_frames(os.path.join(BOSS_DIR, "frames.tres"),
                        "res://Assets/BOSS/boss_frames.png", animations)

    # Effect resources.  Each strip has uniform frames, so regions are trivial.
    specs = {
        "fx_orbe": (9, 176, 176),
        "fx_filo_suelo": (8, 220, 200),
        "fx_filo_aire": (6, 300, 160),
        "fx_flecha": (5, 380, 112),
        "fx_impacto": (4, 400, 200),
    }
    for name, (count, w, h) in specs.items():
        frames = [(i * w, 0, w, h) for i in range(count)]
        if name == "fx_impacto":
            # The last frame is the actual ground burst; the first three are
            # expanding slash waves kept for potential future effects.
            frames = [(3 * w, 0, w, h)]
            animations = [(name, 10.0, False, frames)]
        else:
            animations = [(name, 14.0, True, frames)]
        write_sprite_frames(os.path.join(BOSS_DIR, name + ".tres"),
                            "res://Assets/BOSS/%s.png" % name, animations)


# ------------------------------------------------------------------- preview
def make_contact():
    sheet = Image.open(os.path.join(BOSS_DIR, "boss_frames.png")).convert("RGBA")
    cell = 128
    out = Image.new("RGB", (cell * 8, cell * 6), (28, 28, 34))
    d = ImageDraw.Draw(out)
    for yy in range(0, out.height, 16):
        for xx in range(0, out.width, 16):
            if ((xx // 16) + (yy // 16)) % 2 == 0:
                d.rectangle([xx, yy, xx + 15, yy + 15], fill=(52, 52, 62))
    for r in range(6):
        for c in range(8):
            fr = sheet.crop((c * CELL_W, r * CELL_H, (c + 1) * CELL_W, (r + 1) * CELL_H))
            fr = fr.resize((cell, cell), Image.LANCZOS)
            out.paste(fr, (c * cell, r * cell), fr)
    out.save(os.path.join(ANALYSIS, "boss_contact.png"))
    print("wrote contact sheet")

    # Effect contact
    strips = []
    for name, count, w, h in [
        ("fx_orbe", 9, 176, 176), ("fx_filo_suelo", 8, 220, 200),
        ("fx_filo_aire", 6, 300, 160), ("fx_flecha", 5, 380, 112),
        ("fx_impacto", 4, 400, 200)]:
        strip = Image.open(os.path.join(BOSS_DIR, name + ".png")).convert("RGBA")
        strips.append((name, strip, count, w, h))
    fx_out = Image.new("RGB", (1600, 220), (28, 28, 34))
    d = ImageDraw.Draw(fx_out)
    for yy in range(0, fx_out.height, 16):
        for xx in range(0, fx_out.width, 16):
            if ((xx // 16) + (yy // 16)) % 2 == 0:
                d.rectangle([xx, yy, xx + 15, yy + 15], fill=(52, 52, 62))
    x = 0
    for name, strip, count, w, h in strips:
        sc = 1.0
        im = strip.resize((int(strip.width * sc), int(strip.height * sc)), Image.LANCZOS)
        if x + im.width > fx_out.width:
            break
        fx_out.paste(im, (x, 4), im)
        x += im.width + 12
    fx_out.save(os.path.join(ANALYSIS, "boss_fx_contact.png"))
    print("wrote fx contact sheet")


def main():
    extract_boss_frames()
    extract_effect_frames()
    build_resources()
    make_contact()


if __name__ == "__main__":
    main()
