"""Extract and normalize animation frames from the three new enemy sketches.

Prototype for visual inspection. Produces contact sheets under tools/sheet_analysis.
"""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
import os
from collections import deque

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "tools", "sheet_analysis")
os.makedirs(OUT, exist_ok=True)

CANVAS = 256
FLOOR = 240
CENTER = 128

SPECS = {
    "skeleton": {
        "sheet": "ESQUELETOS.png",
        "mode": "alpha",
        "rows": {
            "idle": (33, 206),
            "run": (248, 413),
            "attack": (449, 638),
            "defend": (678, 833),
            "death": (864, 1002),
        },
    },
    "werewolf": {
        "sheet": "HOMBRES_LOBO.png",
        "mode": "key",
        "rows": {
            "idle": (16, 197),
            "walk": (224, 383),
            "run": (420, 556),
            "attack": (581, 730),
            "hurt": (754, 880),
            "death": (908, 1010),
        },
    },
    "soldier": {
        "sheet": "ZOMBIES_SOLDADOS.png",
        "mode": "key",
        "rows": {
            "idle": (11, 167),
            "walk": (189, 322),
            "run": (342, 468),
            "attack": (486, 624),
            "hurt": (648, 771),
            "death1": (784, 914),
            "death2": (928, 1014),
        },
    },
}

CELL_W = 192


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
                    if cx < minx: minx = cx
                    if cx > maxx: maxx = cx
                    if cy < miny: miny = cy
                    if cy > maxy: maxy = cy
                    if cy > 0 and mask[cy - 1, cx] and labels[cy - 1, cx] == 0:
                        labels[cy - 1, cx] = cur; stack.append((cy - 1, cx))
                    if cy + 1 < h and mask[cy + 1, cx] and labels[cy + 1, cx] == 0:
                        labels[cy + 1, cx] = cur; stack.append((cy + 1, cx))
                    if cx > 0 and mask[cy, cx - 1] and labels[cy, cx - 1] == 0:
                        labels[cy, cx - 1] = cur; stack.append((cy, cx - 1))
                    if cx + 1 < w and mask[cy, cx + 1] and labels[cy, cx + 1] == 0:
                        labels[cy, cx + 1] = cur; stack.append((cy, cx + 1))
                comps.append({"n": n, "bbox": (minx, miny, maxx - minx + 1, maxy - miny + 1)})
    return labels, comps


def fill_holes(mask):
    h, w = mask.shape
    free = ~mask
    reach = np.zeros((h, w), bool)
    dq = deque()
    for x in range(w):
        if free[0, x]: reach[0, x] = True; dq.append((0, x))
        if free[h - 1, x]: reach[h - 1, x] = True; dq.append((h - 1, x))
    for y in range(h):
        if free[y, 0]: reach[y, 0] = True; dq.append((y, 0))
        if free[y, w - 1]: reach[y, w - 1] = True; dq.append((y, w - 1))
    while dq:
        cy, cx = dq.popleft()
        if cy > 0 and free[cy - 1, cx] and not reach[cy - 1, cx]:
            reach[cy - 1, cx] = True; dq.append((cy - 1, cx))
        if cy + 1 < h and free[cy + 1, cx] and not reach[cy + 1, cx]:
            reach[cy + 1, cx] = True; dq.append((cy + 1, cx))
        if cx > 0 and free[cy, cx - 1] and not reach[cy, cx - 1]:
            reach[cy, cx - 1] = True; dq.append((cy, cx - 1))
        if cx + 1 < w and free[cy, cx + 1] and not reach[cy, cx + 1]:
            reach[cy, cx + 1] = True; dq.append((cy, cx + 1))
    return mask | (free & ~reach)


def extract_cell(img, x0, x1, y0, y1, mode):
    """Extract a frame centered in the nominal [x0,x1) cell, allowing 24px bleed."""
    pad = 24
    rx0 = max(0, x0 - pad)
    rx1 = min(img.width, x1 + pad)
    ry0 = max(0, y0)
    ry1 = min(img.height, y1)
    reg = img.crop((rx0, ry0, rx1, ry1)).convert("RGBA")
    a = np.array(reg)
    if mode == "alpha":
        alpha = a[:, :, 3]
        mask = alpha > 6
        if not mask.any():
            return None, None
        # use original alpha but restrict to the dominant sprite area
        labels, comps = label_components(mask)
        keep = np.zeros_like(mask)
        for idx, c in enumerate(comps, start=1):
            bx, by, bw, bh = c["bbox"]
            cx = rx0 + bx + bw / 2.0
            if c["n"] < 40:
                continue
            if x0 - 14 <= cx < x1 + 14:
                keep |= labels == idx
        keep = fill_holes(keep)
        # keep soft original alpha inside the sprite silhouette
        out_alpha = np.where(keep, np.maximum(alpha, 24), 0).astype(np.uint8)
        out = a.copy()
        out[:, :, 3] = out_alpha
        rgb = a[:, :, :3]
    else:
        maxc = a[:, :, :3].max(axis=2)
        mask = maxc > 4
        labels, comps = label_components(mask)
        keep = np.zeros_like(mask)
        for idx, c in enumerate(comps, start=1):
            bx, by, bw, bh = c["bbox"]
            cx = rx0 + bx + bw / 2.0
            if c["n"] < 60 or bw < 4 or bh < 4:
                continue
            if x0 - 14 <= cx < x1 + 14:
                keep |= labels == idx
        keep = fill_holes(keep)
        # dilate 1px then feather
        m8 = Image.fromarray((keep * 255).astype(np.uint8))
        m8 = m8.filter(ImageFilter.MaxFilter(3))
        m8 = m8.filter(ImageFilter.GaussianBlur(0.5))
        alpha = np.array(m8)
        out = a.copy()
        out[:, :, 3] = alpha
        rgb = a[:, :, :3]

    # tight bbox from alpha
    ys, xs = np.where(out[:, :, 3] > 4)
    if len(ys) == 0:
        return None, None
    bx0, bx1 = xs.min(), xs.max() + 1
    by0, by1 = ys.min(), ys.max() + 1
    crop = out[by0:by1, bx0:bx1].copy().astype(np.uint8)
    return crop, {"bbox_abs": (rx0 + bx0, ry0 + by0, bx1 - bx0, by1 - by0)}


def normalize(crop, scale=1.0, align="foot"):
    h, w = crop.shape[:2]
    if scale != 1.0:
        nw, nh = max(1, int(round(w * scale))), max(1, int(round(h * scale)))
        ci = Image.fromarray(crop, "RGBA").resize((nw, nh), Image.LANCZOS)
        crop = np.array(ci)
        h, w = crop.shape[:2]
    alpha = crop[:, :, 3]
    ys, xs = np.where(alpha > 8)
    if len(ys) == 0:
        return np.zeros((CANVAS, CANVAS, 4), np.uint8)
    if align == "center":
        cx = (xs.min() + xs.max()) / 2.0
    else:
        low = ys.max() - max(1, int((ys.max() - ys.min() + 1) * 0.22))
        foot_xs = xs[ys >= low]
        cx = float(foot_xs.mean()) if len(foot_xs) else (xs.min() + xs.max()) / 2.0
    foot_y = int(ys.max())
    dest_x = int(round(CENTER - cx))
    dest_y = int(round(FLOOR - foot_y))
    canvas = np.zeros((CANVAS, CANVAS, 4), np.uint8)
    x1 = max(0, dest_x); y1 = max(0, dest_y)
    x2 = min(CANVAS, dest_x + w); y2 = min(CANVAS, dest_y + h)
    if x1 < x2 and y1 < y2:
        canvas[y1:y2, x1:x2] = crop[y1 - dest_y:y2 - dest_y, x1 - dest_x:x2 - dest_x]
    canvas[canvas[:, :, 3] < 6] = 0
    return canvas


def contact(frames_by_row, path):
    cols = 8
    cell = 128
    rows = len(frames_by_row)
    sheet = Image.new("RGBA", (cols * cell, rows * cell), (30, 30, 34, 255))
    d = ImageDraw.Draw(sheet)
    for yy in range(0, sheet.height, 16):
        for xx in range(0, sheet.width, 16):
            if ((xx // 16) + (yy // 16)) % 2 == 0:
                d.rectangle([xx, yy, xx + 15, yy + 15], fill=(60, 60, 70, 255))
    for r, (name, frames) in enumerate(frames_by_row.items()):
        for c, fr in enumerate(frames[:cols]):
            im = Image.fromarray(fr, "RGBA").resize((cell, cell), Image.LANCZOS)
            sheet.alpha_composite(im, (c * cell, r * cell))
    sheet.convert("RGB").save(path)


def main():
    all_rows = {}
    for key, spec in SPECS.items():
        im = Image.open(os.path.join(ROOT, "Assets", "enemigos_nuevos", spec["sheet"]))
        if spec["mode"] == "key":
            im = im.convert("RGB")
        else:
            im = im.convert("RGBA")
        frames_by_row = {}
        for row_name, (y0, y1) in spec["rows"].items():
            frames = []
            for i in range(8):
                x0 = i * CELL_W
                crop, info = extract_cell(im, x0, x0 + CELL_W, y0, y1 + 1, spec["mode"])
                if crop is None:
                    print(key, row_name, i, "EMPTY")
                    continue
                # scale so max dimension fits comfortably
                h, w = crop.shape[:2]
                s = min(1.0, 238.0 / max(1, w), 226.0 / max(1, h))
                fr = normalize(crop, s, align="center" if "death" in row_name else "foot")
                frames.append(fr)
            frames_by_row[row_name] = frames
            print(key, row_name, len(frames), [f.shape[:2] for f in []])
        contact(frames_by_row, os.path.join(OUT, f"contact_{key}.png"))


if __name__ == "__main__":
    main()
