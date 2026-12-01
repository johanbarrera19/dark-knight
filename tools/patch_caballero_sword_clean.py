import pathlib

p = pathlib.Path("tools/build_caballero.py")
s = p.read_text(encoding="utf-8")
old = '''    # Sword overlay for the fireball poses (the sheet's cast frames omit it).
    idle_patch = frames.get((0, 0))
    if idle_patch is not None:
        sw = Image.fromarray(idle_patch, "RGBA")
        # right-side weapon region of the idle pose
        crop = sw.crop((int(sw.width * 0.52), int(sw.height * 0.20),
                        sw.width, int(sw.height * 0.95)))
        canvas = Image.new("RGBA", (crop.width + 16, crop.height + 16), (0, 0, 0, 0))
        canvas.alpha_composite(crop, (8, 8))
        canvas.save(os.path.join(BOSS, "caballero_sword.png"))
'''
new = '''    # Sword overlay for the fireball poses (the sheet's cast frames omit it).
    # Keep only the red blade: do not drag a copy of the leg/cape under the boss.
    idle_patch = frames.get((0, 0))
    if idle_patch is not None:
        arr = idle_patch.copy()
        h, w = arr.shape[:2]
        r = arr[:, :, 0].astype(np.int16)
        g = arr[:, :, 1].astype(np.int16)
        b = arr[:, :, 2].astype(np.int16)
        a = arr[:, :, 3]
        yy, xx = np.indices((h, w))
        keep = (a > 20) & (r > 100) & (r > g * 1.7) & (r > b * 1.15) & (xx > w * 0.48)
        arr[~keep] = 0
        ys, xs = np.where(arr[:, :, 3] > 8)
        if len(ys):
            crop = arr[int(ys.min()):int(ys.max()) + 1, int(xs.min()):int(xs.max()) + 1]
            out = np.zeros((crop.shape[0] + 12, crop.shape[1] + 12, 4), np.uint8)
            out[6:6 + crop.shape[0], 6:6 + crop.shape[1]] = crop
            Image.fromarray(out, "RGBA").save(os.path.join(BOSS, "caballero_sword.png"))
'''
if old not in s:
    print("MISS sword block")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("patched")
