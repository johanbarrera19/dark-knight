import pathlib

p = pathlib.Path("tools/build_boss_nuevo.py")
s = p.read_text(encoding="utf-8")

# Character-only frames: keep the main body component and only pieces that
# are immediately attached to it (sword/arm).  Detached crescents, orbs and
# portals from neighbouring poses are discarded; those are spawned as effects
# by the boss script instead.
old = '''            main = comps[0]
            mbx, mby, mbw, mbh = main["bbox"]
            body_cx = mbx + mbw * 0.5
            body_bottom = mby + mbh - 1'''
new = '''            main = comps[0]
            mbx, mby, mbw, mbh = main["bbox"]
            body_cx = mbx + mbw * 0.5
            body_cy = mby + mbh * 0.5
            body_bottom = mby + mbh - 1'''
if old not in s:
    print("MISS main")
s = s.replace(old, new)

old = '''            # The band is already an exact frame; keep all its foreground
            # (body, sword and detached slash) and only drop 1px noise.
            out = cell.copy()
            out[cell[:, :, 3] <= 8] = 0
            bb = np.where(out[:, :, 3] > 4)'''
new = '''            # Keep the character body and only pieces touching/very close to
            # it.  Detached attack effects/balls from adjacent poses are not
            # part of the character animation.
            keep = labels == main["id"]
            for comp in comps[1:]:
                if comp["n"] < 30:
                    continue
                cx0, cy0, cw, ch = comp["bbox"]
                ccx = cx0 + cw * 0.5
                ccy = cy0 + ch * 0.5
                if abs(ccx - body_cx) <= 38.0 and abs(ccy - body_cy) <= 70.0:
                    keep |= labels == comp["id"]
            out = cell.copy()
            out[cell[:, :, 3] <= 8] = 0
            out[~keep] = 0
            bb = np.where(out[:, :, 3] > 4)'''
if old not in s:
    print("MISS keep")
s = s.replace(old, new)

# Arc / arrow / energy poses: use clean standing character frames.  The bow,
# arrows, orbs and flashes are separate effects created in code.
old = '''    ("special_windup", 6.0, False, [(3, 4), (3, 5)]),
    ("special_cast", 8.0, False, [(3, 5), (3, 6), (3, 7)]),
    ("arrow_windup", 6.0, False, [(3, 4), (3, 5)]),
    ("arrow_shoot", 11.0, False, [(3, 5), (3, 6), (3, 7)]),'''
new = '''    ("special_windup", 6.0, False, [(0, 0), (0, 1)]),
    ("special_cast", 8.0, False, [(0, 1), (0, 2), (0, 3)]),
    ("arrow_windup", 6.0, False, [(0, 0), (0, 1)]),
    ("arrow_shoot", 11.0, False, [(0, 2), (0, 3), (0, 4)]),'''
if old not in s:
    print("MISS poses")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("patched")
