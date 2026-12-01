"""Extract and normalize the new protagonist frames from the three weapon sheets."""
from PIL import Image, ImageDraw
import numpy as np
import os
import sys
import json

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_new_enemy_assets import label_components, bbox_of

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "tools", "sheet_analysis")
os.makedirs(OUT, exist_ok=True)

CANVAS_W = 384
CANVAS_H = 320
FLOOR = 280
CENTER = 192
TARGET_IDLE_H = 180.0

# Absolute (y0, x0, y1, x1) label boxes that are merged with a character in
# the scythe sheet.  Measured from the solid banner rows.
MANUAL_LABEL_RECTS = {
    "guadana": [
        (626, 260, 678, 506),    # Ataque Cargado
        (630, 1058, 686, 1274),  # Recibir Daño
        (828, 262, 879, 500),    # Muerte
        (828, 1050, 878, 1346),  # Cambio de Arma (Guadaña)
    ],
    "ballesta": [
        (466, 0, 474, 760),      # stray underline above the fall row
    ],
}

SHEETS = {
    "espada": {
        "file": "ESPADA.png",
        "sections": [
            ("idle", "walk", 58, 220, 6, 6),
            ("run", "jump", 308, 455, 5, 4),
            ("fall", "attack", 543, 708, 4, 5),
            ("charged", "hurt", 781, 943, 4, 4),
            ("death", None, 1028, 1139, 5, 0),
        ],
    },
    "guadana": {
        "file": "GUADAÑA.png",
        "sections": [
            ("idle", "walk", 52, 216, 5, 6),
            ("run", "jump", 276, 426, 4, 5),
            ("fall", "attack", 482, 630, 4, 5),
            ("charged", "hurt", 660, 830, 5, 4),
            ("death", "weapon_switch", 836, 1012, 5, 4),
        ],
    },
    "ballesta": {
        "file": "BALLESTA.png",
        "sections": [
            ("idle", "walk", 48, 222, 5, 6),
            ("run", "jump", 279, 425, 4, 5),
            ("fall", "attack", 468, 618, 5, 5),
            ("charged", "hurt", 672, 820, 5, 4),
            ("death", "weapon_switch", 868, 1014, 5, 5),
        ],
    },
}


def is_label(c):
    x, y, w, h = c["bbox"]
    return w >= 180 and h <= 55 and (w / max(1, h)) >= 4.3 and c["n"] >= 4000


def is_line(c):
    x, y, w, h = c["bbox"]
    return h <= 12 or (w >= 200 and h <= 15)


def split_mask_into(mask, bbox, k):
    x0, y0, w, h = bbox
    if k <= 1:
        return [mask]
    counts = mask.sum(axis=0).astype(np.float32)
    cuts = []
    for j in range(1, k):
        nominal = x0 + int(round(w * j / k))
        half = max(18, int(round(w / k * 0.38)))
        a = max(x0 + 4, nominal - half)
        b = min(x0 + w - 4, nominal + half)
        if b <= a:
            a, b = max(x0, nominal - 4), min(x0 + w, nominal + 4)
        seg = counts[a:b]
        cut = a + int(np.argmin(seg)) if len(seg) else nominal
        cuts.append(cut)
    cuts = sorted(set(cuts))
    while len(cuts) < k - 1:
        cuts.append(x0 + int(round(w * (len(cuts) + 1) / k)))
        cuts = sorted(set(cuts))
    cuts = cuts[: k - 1]
    parts = []
    prev = 0
    for cut in cuts + [mask.shape[1]]:
        part = mask.copy()
        part[:, :prev] = False
        part[:, cut:] = False
        parts.append(part)
        prev = cut
    return [p for p in parts if p.any()]


def extract_section(arr, y0, y1, x0, x1, count, key):
    sub = arr[y0:y1, x0:x1]
    alpha = sub[:, :, 3]
    mask0 = alpha > 8

    # Labels that touch/overlap a character in the source sheet.  These
    # rectangles are in absolute sheet coordinates and were measured from
    # the scythe sheet's connected components.
    mask = mask0.copy()
    for ry0, rx0, ry1, rx1 in MANUAL_LABEL_RECTS.get(key, []):
        ya, yb = max(0, ry0 - y0), min(y1 - y0, ry1 - y0)
        xa, xb = max(0, rx0 - x0), min(x1 - x0, rx1 - x0)
        if xa < xb and ya < yb:
            mask[ya:yb, xa:xb] = False

    labels0, comps0 = label_components(mask0)
    for c in comps0:
        if is_label(c):
            x, y, w, h = c["bbox"]
            xa, ya = max(0, x - 2), max(0, y - 2)
            xb, yb = min(mask.shape[1], x + w + 2), min(mask.shape[0], y + h + 2)
            mask[ya:yb, xa:xb] = False

    labels, comps = label_components(mask)
    comps = [c for c in comps if c["n"] >= 120 and not is_label(c) and not is_line(c)]
    if not comps:
        return []
    areas = sorted((c["n"] for c in comps), reverse=True)
    ref = float(np.median(areas[: min(count + 2, len(areas))]))
    body_thresh = max(900.0, ref * 0.42)
    bodies = []
    effects = []
    for c in comps:
        cm = labels == c["id"]
        if c["n"] >= body_thresh and c["bbox"][3] >= 25:
            bodies.append({"mask": cm, "bbox": c["bbox"], "n": c["n"]})
        else:
            effects.append({"mask": cm, "bbox": c["bbox"], "n": c["n"]})
    if not bodies:
        bodies = [{"mask": e["mask"], "bbox": e["bbox"], "n": e["n"]} for e in effects]
        effects = []

    med_w = float(np.median([b["bbox"][2] for b in bodies])) if bodies else 1.0
    med_a = float(np.median([b["n"] for b in bodies])) if bodies else 1.0

    split_bodies = []
    for b in bodies:
        x, y, w, h = b["bbox"]
        k = int(round(w / max(1.0, med_w)))
        ka = int(round(b["n"] / max(1.0, med_a)))
        k = max(1, min(max(1, k), max(1, ka)))
        if k > 1 and w > med_w * 1.45:
            for part in split_mask_into(b["mask"], b["bbox"], k):
                bb = bbox_of(part)
                if bb and bb[2] * bb[3] > 350:
                    split_bodies.append({"mask": part, "bbox": bb, "n": int(part.sum())})
        else:
            split_bodies.append(b)
    bodies = split_bodies

    guard = 0
    while len(bodies) < count and guard < 30:
        guard += 1
        bodies.sort(key=lambda b: b["bbox"][2], reverse=True)
        b = bodies[0]
        parts = split_mask_into(b["mask"], b["bbox"], 2)
        new_parts = []
        for part in parts:
            pb = bbox_of(part)
            if pb and pb[2] * pb[3] > 250:
                new_parts.append({"mask": part, "bbox": pb, "n": int(part.sum())})
        if len(new_parts) < 2:
            break
        bodies = bodies[1:] + new_parts
    if len(bodies) > count:
        bodies.sort(key=lambda b: b["n"], reverse=True)
        bodies = bodies[:count]
    bodies.sort(key=lambda b: b["bbox"][0] + b["bbox"][2] / 2.0)
    bodies = bodies[:count]

    for e in effects:
        best = None
        best_score = 1e9
        for b in bodies:
            dx = max(0, max(e["bbox"][0] - (b["bbox"][0] + b["bbox"][2]),
                            b["bbox"][0] - (e["bbox"][0] + e["bbox"][2])))
            dy = max(0, max(e["bbox"][1] - (b["bbox"][1] + b["bbox"][3]),
                            b["bbox"][1] - (e["bbox"][1] + e["bbox"][3])))
            if dx > 90 or dy > 60:
                continue
            score = dx * 2 + dy + abs((e["bbox"][0] + e["bbox"][2] / 2) -
                                      (b["bbox"][0] + b["bbox"][2] / 2)) * 0.1
            if score < best_score:
                best_score = score
                best = b
        if best is not None:
            best["mask"] |= e["mask"]

    frames = []
    for b in bodies:
        union = b["mask"]
        bb = bbox_of(union)
        if bb is None:
            continue
        bx, by, bw, bh = bb
        crop = sub[by:by + bh, bx:bx + bw].copy()
        m = union[by:by + bh, bx:bx + bw]
        crop[:, :, 3] = np.where(m, crop[:, :, 3], 0)
        body_abs = (
            x0 + b["bbox"][0], y0 + b["bbox"][1],
            b["bbox"][2], b["bbox"][3],
        )
        frames.append((crop, (x0 + bx, y0 + by, bw, bh), body_abs))
    return frames


def place_frame(crop, info, body_abs, floor_abs, scale):
    ch, cw = crop.shape[:2]
    nw, nh = max(1, int(round(cw * scale))), max(1, int(round(ch * scale)))
    resized = np.array(Image.fromarray(crop, "RGBA").resize((nw, nh), Image.LANCZOS))
    bx, by, bw, bh = body_abs
    # body bbox relative to crop
    rx = bx - info[0]
    ry = by - info[1]
    body_alpha = crop[max(0, ry):max(0, ry + bh), max(0, rx):max(0, rx + bw), 3]
    if body_alpha.size == 0:
        return np.zeros((CANVAS_H, CANVAS_W, 4), np.uint8), False
    ys, xs = np.where(body_alpha > 8)
    if len(ys) == 0:
        foot_x = rx + bw / 2.0
    elif bw > 1.8 * max(1, bh):
        foot_x = rx + bw / 2.0
    else:
        low = ys.max() - max(1, int((ys.max() - ys.min() + 1) * 0.20))
        foot_xs = xs[ys >= low]
        foot_x = rx + (float(foot_xs.mean()) if len(foot_xs) else bw / 2.0)
    body_bottom = by + bh
    dest_x = int(round(CENTER - foot_x * scale))
    dest_y = int(round(FLOOR - (floor_abs - info[1]) * scale))
    canvas = np.zeros((CANVAS_H, CANVAS_W, 4), np.uint8)
    x1, y1 = max(0, dest_x), max(0, dest_y)
    x2, y2 = min(CANVAS_W, dest_x + nw), min(CANVAS_H, dest_y + nh)
    clipped = (dest_x < 0 or dest_y < 0 or dest_x + nw > CANVAS_W or dest_y + nh > CANVAS_H)
    if x1 < x2 and y1 < y2:
        canvas[y1:y2, x1:x2] = resized[y1 - dest_y:y2 - dest_y, x1 - dest_x:x2 - dest_x]
    canvas[canvas[:, :, 3] < 6] = 0
    return canvas, clipped


def contact(rows, path):
    cols = max(len(v) for v in rows.values())
    cell = 160
    sheet = Image.new("RGBA", (cols * cell, len(rows) * cell), (28, 26, 34, 255))
    d = ImageDraw.Draw(sheet)
    for yy in range(0, sheet.height, 16):
        for xx in range(0, sheet.width, 16):
            if ((xx // 16) + (yy // 16)) % 2 == 0:
                d.rectangle([xx, yy, xx + 15, yy + 15], fill=(55, 52, 65, 255))
    for r, (name, frames) in enumerate(rows.items()):
        for c, fr in enumerate(frames):
            im = Image.fromarray(fr, "RGBA").resize((cell, cell), Image.LANCZOS)
            sheet.alpha_composite(im, (c * cell, r * cell))
    sheet.convert("RGB").save(path)


def build_sheet(key, spec):
    im = Image.open(os.path.join(ROOT, "Assets", "NUEVO_PROTA", spec["file"])).convert("RGBA")
    arr = np.array(im)
    raw = {}
    for left_name, right_name, y0, y1, nl, nr in spec["sections"]:
        total = nl + nr
        x0, x1 = (0, 800) if nr == 0 else (0, 1536)
        frames = extract_section(arr, y0, y1, x0, x1, total, key)
        left = frames[:nl]
        right = frames[nl:nl + nr]
        raw[left_name] = left
        if right_name is not None:
            raw[right_name] = right
        print(f"{key:9s} {left_name:14s} {len(left):2d}/{nl}  "
              f"{str(right_name):14s} {len(right):2d}/{nr}")
    # scale based on idle body height
    idle_heights = [f[2][3] for f in raw.get("idle", [])]
    idle_h = float(np.median(idle_heights)) if idle_heights else 160.0
    scale = TARGET_IDLE_H / max(1.0, idle_h)
    placed = {}
    clip_total = 0
    for name, frames in raw.items():
        if not frames:
            placed[name] = []
            continue
        floor_abs = max(f[2][1] + f[2][3] for f in frames)
        row = []
        for crop, info, body in frames:
            canvas, clipped = place_frame(crop, info, body, floor_abs, scale)
            if clipped:
                clip_total += 1
            row.append(canvas)
        placed[name] = row
    contact(placed, os.path.join(OUT, f"player_{key}_contact.png"))
    print(f"{key:9s} idle_h={idle_h:.1f} scale={scale:.4f} clip={clip_total}")
    return placed, scale, clip_total


if __name__ == "__main__":
    for key, spec in SHEETS.items():
        build_sheet(key, spec)
