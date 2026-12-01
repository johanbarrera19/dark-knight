"""Detect solid label banners (including ones merged with a character)."""


def banner_rects(mask, labels, comps):
    rects = []
    for c in comps:
        x0, y0, w, h = c["bbox"]
        cm = labels == c["id"]
        marked = []
        for y in range(y0, y0 + h):
            xs = mask[y, x0:x0 + w]
            row = cm[y]
            cols = row.nonzero()[0]
            if len(cols) == 0:
                marked.append(False)
                continue
            width = int(cols.max() - cols.min() + 1)
            fill = len(cols) / max(1, width)
            marked.append(width >= 120 and fill >= 0.88)
        i = 0
        while i < len(marked):
            if not marked[i]:
                i += 1
                continue
            j = i
            while j + 1 < len(marked) and marked[j + 1]:
                j += 1
            if 18 <= j - i + 1 <= 58:
                ya = y0 + i
                yb = y0 + j
                # horizontal extent of the banner rows
                xs_all = []
                for yy in range(ya, yb + 1):
                    cols = cm[yy].nonzero()[0]
                    if len(cols):
                        xs_all.extend([int(cols.min()), int(cols.max())])
                if xs_all:
                    xa = max(0, min(xs_all) - 6)
                    xb = min(mask.shape[1], max(xs_all) + 7)
                    rects.append((xa, max(0, ya - 4), xb, min(mask.shape[0], yb + 5)))
            i = j + 1
    return rects
