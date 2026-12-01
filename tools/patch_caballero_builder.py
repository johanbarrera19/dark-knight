import pathlib

p = pathlib.Path("tools/build_caballero.py")
s = p.read_text(encoding="utf-8")

# Land: add a real squash frame derived from the landing pose.
s = s.replace('''    # Synthetic recovery / hurt to avoid borrowing a completely different row.
    base = frames.get((0, 0))
    if base is not None:
        hurt = place(base)
        hurt = hurt.rotate(-4, resample=Image.BICUBIC, center=(CENTER_X, 110))
        row = [x for x in anim_keys if x[0] == "hurt"][0][0]
        # already placed; leave the real death-row hurt frame
''', '''    # Extra landing frame: compression of the real landing pose.
    land_patch = frames.get((3, 6))
    if land_patch is not None:
        img = Image.fromarray(land_patch, "RGBA")
        img = img.resize((max(1, int(img.width * 1.05)), max(1, int(img.height * 0.9))), Image.LANCZOS)
        canvas = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
        canvas.alpha_composite(img, (int((CELL_W - img.width) / 2), int(BASELINE - img.height)))
        frames[(99, 0)] = None
''')
# Adjust the animation list for the extra land frame and clean slash effects.
s = s.replace('("land", 9.0, False, [(3, 6)]),', '("land", 9.0, False, [(99, 0), (3, 6)]),')
# The extra land frame needs to be inserted into the sheet; place cannot use None,
# so add it to a side dict below and handle in the loop.
s = s.replace('''            patch = frames.get(key)
            if patch is None:
                continue
            canvas = place(patch)''', '''            patch = frames.get(key)
            if key == (99, 0):
                lp = frames.get((3, 6))
                if lp is None:
                    continue
                img = Image.fromarray(lp, "RGBA")
                img = img.resize((max(1, int(img.width * 1.05)), max(1, int(img.height * 0.9))), Image.LANCZOS)
                canvas = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
                canvas.alpha_composite(img, (int((CELL_W - img.width) / 2), int(BASELINE - img.height)))
            else:
                if patch is None:
                    continue
                canvas = place(patch)''')
# The original land_patch block is now redundant; remove its write to frames(99,0)
s = s.replace('''        canvas = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
        canvas.alpha_composite(img, (int((CELL_W - img.width) / 2), int(BASELINE - img.height)))
        frames[(99, 0)] = None
''', '''        pass
''')

# Slash effects must be the red crescent only, not the boss + crescent.
s = s.replace('''    effects = {}
    for c in (5, 6, 7):
        effects[("slash", c - 5)] = frames.get((4, c))''', '''    effects = {}
    for c in (5, 6, 7):
        patch = frames.get((4, c))
        if patch is None:
            continue
        arr = patch.copy()
        r = arr[:, :, 0].astype(np.int16)
        g = arr[:, :, 1].astype(np.int16)
        b = arr[:, :, 2].astype(np.int16)
        a = arr[:, :, 3]
        keep = (a > 20) & (r > 115) & (r > g * 1.7) & (r > b * 1.15)
        arr[~keep] = 0
        ys, xs = np.where(arr[:, :, 3] > 8)
        if len(ys) == 0:
            continue
        crop = arr[int(ys.min()):int(ys.max()) + 1, int(xs.min()):int(xs.max()) + 1]
        pad = 8
        out = np.zeros((crop.shape[0] + pad * 2, crop.shape[1] + pad * 2, 4), np.uint8)
        out[pad:pad + crop.shape[0], pad:pad + crop.shape[1]] = crop
        effects[("slash", c - 5)] = out''')
p.write_text(s, encoding="utf-8")
print("patched")
