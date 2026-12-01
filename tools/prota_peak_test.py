from PIL import Image, ImageDraw
import numpy as np
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "tools", "sheet_analysis")

SHEETS = {
    "espada": {
        "file": "ESPADA.png",
        "bands": [(58, 220), (308, 455), (543, 708), (781, 943), (1028, 1139)],
        "counts": [(5, 6), (5, 4), (4, 5), (4, 4), (5, 0)],
    },
    "guadana": {
        "file": "GUADAÑA.png",
        "bands": [(52, 216), (276, 426), (482, 630), (660, 830), (836, 1012)],
        "counts": [(5, 6), (4, 5), (4, 5), (5, 4), (5, 4)],
    },
    "ballesta": {
        "file": "BALLESTA.png",
        "bands": [(48, 222), (279, 425), (468, 618), (672, 820), (868, 1014)],
        "counts": [(5, 6), (4, 5), (5, 5), (5, 4), (5, 5)],
    },
}


def gaussian_smooth(arr, radius=5):
    x = np.arange(-radius, radius + 1)
    k = np.exp(-(x ** 2) / (2 * (radius / 2.0) ** 2))
    k /= k.sum()
    return np.convolve(arr, k, mode="same")


def find_peaks(counts, n, x0, x1):
    seg = counts[x0:x1]
    seg = gaussian_smooth(seg, 7)
    cand = []
    for i in range(2, len(seg) - 2):
        if seg[i] >= seg[i - 1] and seg[i] >= seg[i + 1] and seg[i] > 10:
            cand.append((float(seg[i]), x0 + i))
    cand.sort(reverse=True)
    pitch = (x1 - x0) / max(1, n)
    min_dist = max(45, int(pitch * 0.50))
    picked = []
    for val, x in cand:
        if all(abs(x - p[1]) >= min_dist for p in picked):
            picked.append((val, x))
        if len(picked) >= n:
            break
    picked.sort(key=lambda p: p[1])
    return [p[1] for p in picked]


for key, spec in SHEETS.items():
    im = Image.open(os.path.join(ROOT, "Assets", "NUEVO_PROTA", spec["file"])).convert("RGBA")
    alpha = np.array(im)[:, :, 3]
    print("=" * 20, key)
    rows = []
    for ri, ((y0, y1), (nl, nr)) in enumerate(zip(spec["bands"], spec["counts"])):
        band = alpha[y0:y1]
        counts = (band > 8).sum(axis=0)
        total = nl + nr
        x0, x1 = (0, 800) if nr == 0 else (0, 1536)
        peaks = find_peaks(counts, total, x0, x1)
        left = peaks[:nl]
        right = peaks[nl:]
        print(f" row{ri} total={total} peaks={peaks} L={left} R={right}")
        rows.append((left, right))

    h = sum(b[1] - b[0] + 30 for b in spec["bands"])
    sheet = Image.new("RGBA", (1564, h), (30, 28, 36, 255))
    d = ImageDraw.Draw(sheet)
    y = 0
    for ri, ((y0, y1), (left, right)) in enumerate(zip(spec["bands"], rows)):
        lcrop = im.crop((0, y0, 768, y1))
        rcrop = im.crop((720, y0, 1536, y1))
        sheet.alpha_composite(lcrop, (0, y + 15))
        sheet.alpha_composite(rcrop, (810, y + 15))
        for x in left:
            d.line([(x, y + 15), (x, y + 15 + (y1 - y0))], fill=(255, 60, 120, 220), width=1)
        for x in right:
            xx = 810 + (x - 720)
            d.line([(xx, y + 15), (xx, y + 15 + (y1 - y0))], fill=(60, 220, 255, 220), width=1)
        d.text((4, y + 1), f"Fila {ri} izq", fill=(255, 220, 120))
        d.text((814, y + 1), f"Fila {ri} der", fill=(255, 220, 120))
        y += y1 - y0 + 30
    sheet.convert("RGB").save(os.path.join(OUT, f"peaks3_{key}.png"))
print("done")
