import pathlib

p = pathlib.Path("tools/build_boss_final2.py")
s = p.read_text(encoding="utf-8")
old = '''            out = cell[wy0:wy1, wx0:wx1].copy()
            out[out[:, :, 3] <= 8] = 0
            bb = np.where(out[:, :, 3] > 4)'''
new = '''            out = cell[wy0:wy1, wx0:wx1].copy()
            out[out[:, :, 3] <= 8] = 0

            # Black keying can split the red cape from the black shoulder.
            # Bridge close large pieces with a thin dark-red strap so the
            # cape reads as part of the boss instead of a floating image.
            d = ImageDraw.Draw(out)
            for i in range(len(kept)):
                for j in range(i + 1, len(kept)):
                    a = kept[i]["bbox"]
                    b = kept[j]["bbox"]
                    ax, ay, aw, ah = a
                    bx, by, bw, bh = b
                    if kept[i]["n"] < 120 or kept[j]["n"] < 120:
                        continue
                    gx = max(0, bx - (ax + aw - 1), ax - (bx + bw - 1))
                    gy = max(0, by - (ay + ah - 1), ay - (by + bh - 1))
                    if gx > 32 or gy > 32:
                        continue
                    acx, acy = ax + aw * 0.5, ay + ah * 0.5
                    bcx, bcy = bx + bw * 0.5, by + bh * 0.5
                    p1 = (min(max(bcx, ax), ax + aw - 1), min(max(bcy, ay), ay + ah - 1))
                    p2 = (min(max(acx, bx), bx + bw - 1), min(max(acy, by), by + bh - 1))
                    d.line([p1, p2], fill=(24, 0, 0, 255), width=6)
            bb = np.where(out[:, :, 3] > 4)'''
if old not in s:
    print("MISS bridge")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("patched")
