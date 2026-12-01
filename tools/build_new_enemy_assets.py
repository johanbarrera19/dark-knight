"""Build the three new enemies' animation frames from the concept sheets.

Component-aware segmentation: identifies each body pose, attaches detached
weapon/effect pieces to the correct pose, splits merged poses, and normalizes
every frame onto a transparent 320x256 canvas (foot at y=240, center x=160).
"""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
import os
from collections import deque
import json

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "tools", "sheet_analysis")
os.makedirs(OUT, exist_ok=True)

CANVAS_W = 320
CANVAS_H = 256
FLOOR = 240
CENTER = 160

SPECS = {
    "skeleton": {
        "sheet": "ESQUELETOS.png", "mode": "alpha",
        "rows": {
            "idle": (33, 206), "run": (248, 413), "attack": (449, 638),
            "defend": (678, 833), "death": (864, 1002),
        },
    },
    "werewolf": {
        "sheet": "HOMBRES_LOBO.png", "mode": "key",
        "rows": {
            "idle": (16, 197), "walk": (224, 383), "run": (420, 556),
            "attack": (581, 730), "hurt": (754, 880), "death": (908, 1010),
        },
    },
    "soldier": {
        "sheet": "ZOMBIES_SOLDADOS.png", "mode": "key",
        "rows": {
            "idle": (11, 167), "walk": (189, 322), "run": (342, 468),
            "attack": (486, 624), "hurt": (648, 771),
            "death1": (784, 914), "death2": (928, 1014),
        },
    },
}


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
                comps.append({"id": cur, "n": n, "bbox": (minx, miny, maxx - minx + 1, maxy - miny + 1)})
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


def bbox_of(mask):
    ys, xs = np.where(mask)
    if len(ys) == 0:
        return None
    return (int(xs.min()), int(ys.min()), int(xs.max() - xs.min() + 1), int(ys.max() - ys.min() + 1))


def bbox_gap(a, b):
    ax, ay, aw, ah = a
    bx, by, bw, bh = b
    dx = max(0, max(bx - (ax + aw), ax - (bx + bw)))
    dy = max(0, max(by - (ay + ah), ay - (by + bh)))
    return dx, dy


def segment_row(band, mode, row_name=""):
    a = np.array(band.convert("RGBA"))
    if mode == "alpha":
        mask = a[:, :, 3] > 6
    else:
        mask = a[:, :, :3].max(axis=2) > 4
    labels, comps = label_components(mask)
    comps = [c for c in comps if c["n"] >= 6]
    if not comps:
        return a, [], {}
    areas = sorted((c["n"] for c in comps), reverse=True)
    ref = float(np.median(areas[: min(8, len(areas))]))
    # Death rows are made of small collapsed poses; keep them all as bodies.
    ratio = 0.30 if "death" in row_name else 0.60
    body_thresh = max(900.0, ref * ratio)
    body_comps = [c for c in comps if c["n"] >= body_thresh]
    effect_comps = [c for c in comps if c["n"] < body_thresh]

    # Split bodies that visibly contain two poses (very wide + heavy).
    widths = [c["bbox"][2] for c in body_comps]
    med_w = float(np.median(widths)) if widths else 1.0
    med_a = float(np.median([c["n"] for c in body_comps])) if body_comps else 1.0
    med_h = float(np.median([c["bbox"][3] for c in body_comps])) if body_comps else 1.0
    bodies = []
    for c in body_comps:
        bx, by, bw, bh = c["bbox"]
        cmask = labels == c["id"]
        if bw > med_w * 1.55 and (c["n"] > med_a * 1.35 or bh < med_h * 0.8):
            x0 = bx + int(bw * 0.30)
            x1 = bx + int(bw * 0.70)
            counts = cmask[:, x0:x1].sum(axis=0)
            sx = x0 + int(np.argmin(counts))
            left = cmask.copy(); left[:, sx:] = False
            right = cmask.copy(); right[:, :sx] = False
            for part in (left, right):
                bb = bbox_of(part)
                if bb and bb[2] * bb[3] > 500:
                    bodies.append({"mask": part, "core": part, "fx": np.zeros_like(part), "bbox": bb})
        else:
            bodies.append({"mask": cmask, "core": cmask, "fx": np.zeros_like(cmask), "bbox": c["bbox"]})

    bodies.sort(key=lambda b: b["bbox"][0])
    # Attach small detached pieces (weapons, slash arcs, sparks) to nearest body.
    for c in effect_comps:
        cmask = labels == c["id"]
        bb = c["bbox"]
        best = None
        best_score = 1e9
        for b in bodies:
            dx, dy = bbox_gap(bb, b["bbox"])
            if dx > 60 or dy > 45:
                continue
            score = dx * 3 + dy + abs((bb[0] + bb[2] / 2) - (b["bbox"][0] + b["bbox"][2] / 2)) * 0.2
            if score < best_score:
                best_score = score
                best = b
        if best is not None:
            best["fx"] |= cmask

    for b in bodies:
        b["mask"] = b["core"] | b["fx"]
        b["bbox"] = bbox_of(b["mask"])
    return a, bodies, {"raw_body_count": len(body_comps), "ref_area": ref}


def make_frames(band, bodies, mode):
    """Return list of (rgba_crop, (x,y,w,h), body_bbox) preserving vertical offsets."""
    out = []
    arr = np.array(band.convert("RGBA")).copy()
    for b in bodies:
        m = b["core"] | b["fx"]
        if mode == "alpha":
            alpha = np.where(m, np.maximum(arr[:, :, 3], 18), 0)
        else:
            keep = fill_holes(b["core"]) | b["fx"]
            m8 = Image.fromarray((keep * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))
            m8 = m8.filter(ImageFilter.GaussianBlur(0.5))
            alpha = np.array(m8)
        frame = arr.copy()
        frame[:, :, 3] = alpha.astype(np.uint8)
        bb = bbox_of(m)
        x, y, w, h = bb
        crop = frame[y:y + h, x:x + w].copy()
        out.append((crop, (x, y, w, h), bb, bbox_of(b["core"])))
    return out


def place(crop, info, floor_abs, scale):
    h, w = crop.shape[:2]
    if scale != 1.0:
        nw, nh = max(1, int(round(w * scale))), max(1, int(round(h * scale)))
        crop = np.array(Image.fromarray(crop, "RGBA").resize((nw, nh), Image.LANCZOS))
        h, w = crop.shape[:2]
    alpha = crop[:, :, 3]
    ys, xs = np.where(alpha > 8)
    low = ys.max() - max(1, int((ys.max() - ys.min() + 1) * 0.22))
    foot_xs = xs[ys >= low]
    cx = float(foot_xs.mean()) if len(foot_xs) else (xs.min() + xs.max()) / 2.0
    dest_x = int(round(CENTER - cx))
    dest_y = int(round(FLOOR - (floor_abs - info[1]) * scale))
    canvas = np.zeros((CANVAS_H, CANVAS_W, 4), np.uint8)
    x1 = max(0, dest_x); y1 = max(0, dest_y)
    x2 = min(CANVAS_W, dest_x + w); y2 = min(CANVAS_H, dest_y + h)
    clipped = (dest_x < 0 or dest_y < 0 or dest_x + w > CANVAS_W or dest_y + h > CANVAS_H)
    if x1 < x2 and y1 < y2:
        canvas[y1:y2, x1:x2] = crop[y1 - dest_y:y2 - dest_y, x1 - dest_x:x2 - dest_x]
    canvas[canvas[:, :, 3] < 6] = 0
    return canvas, clipped


def contact(frames_by_row, path):
    cols = max(len(v) for v in frames_by_row.values())
    cell = 140
    rows = len(frames_by_row)
    sheet = Image.new("RGBA", (cols * cell, rows * cell), (30, 30, 34, 255))
    d = ImageDraw.Draw(sheet)
    for yy in range(0, sheet.height, 16):
        for xx in range(0, sheet.width, 16):
            if ((xx // 16) + (yy // 16)) % 2 == 0:
                d.rectangle([xx, yy, xx + 15, yy + 15], fill=(60, 60, 70, 255))
    for r, (name, frames) in enumerate(frames_by_row.items()):
        for c, fr in enumerate(frames):
            im = Image.fromarray(fr, "RGBA").resize((cell, cell), Image.LANCZOS)
            sheet.alpha_composite(im, (c * cell, r * cell))
    sheet.convert("RGB").save(path)


def main():
    report = {}
    for key, spec in SPECS.items():
        im = Image.open(os.path.join(ROOT, "Assets", "enemigos_nuevos", spec["sheet"])).convert("RGBA")
        raw = {}
        for row_name, (y0, y1) in spec["rows"].items():
            band = im.crop((0, y0, im.width, y1))
            a, bodies, meta = segment_row(band, spec["mode"], row_name)
            frames = make_frames(band, bodies, spec["mode"])
            raw[row_name] = frames
            print(key, row_name, "bodies", len(bodies), "meta", meta, "bboxes", [f[1] for f in frames])

        # First pass: compute max extents at scale 1 from foot center.
        max_h = 1
        max_left = 1
        max_right = 1
        for row_name, frames in raw.items():
            for crop, info, bb, body_bb in frames:
                alpha = crop[:, :, 3]
                ys, xs = np.where(alpha > 8)
                low = ys.max() - max(1, int((ys.max() - ys.min() + 1) * 0.22))
                foot_xs = xs[ys >= low]
                cx = float(foot_xs.mean()) if len(foot_xs) else (xs.min() + xs.max()) / 2.0
                max_left = max(max_left, cx)
                max_right = max(max_right, crop.shape[1] - cx)
                max_h = max(max_h, crop.shape[0])
        scale = min(1.0, 150.0 / max_left, 150.0 / max_right, 214.0 / max_h)
        print(key, "fit scale", round(scale, 4), "max_h", max_h, "L/R", round(max_left, 1), round(max_right, 1))
        frames_by_row = {}
        for row_name, frames in raw.items():
            floor_abs = max(body_bb[1] + body_bb[3] for _, _, _, body_bb in frames)
            placed = []
            clip_count = 0
            for crop, info, bb, body_bb in frames:
                fr, clipped = place(crop, info, floor_abs, scale)
                if clipped:
                    clip_count += 1
                placed.append(fr)
            frames_by_row[row_name] = placed
            report.setdefault(key, {})[row_name] = {
                "frames": len(placed), "floor": floor_abs, "clipped": clip_count,
                "bboxes": [list(f[1]) for f in frames],
            }
        contact(frames_by_row, os.path.join(OUT, f"final_{key}.png"))
    with open(os.path.join(OUT, "report.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=2)
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
