import pathlib

p = pathlib.Path("tools/build_boss_nuevo.py")
s = p.read_text(encoding="utf-8")
old = '''            # Pick the character body, not the biggest detached slash.  The
            # body is tall and its feet sit on the row's ground line.
            def body_score(k):
                bx, by, bw, bh = k["bbox"]
                bottom = by + bh - 1
                return bh * 2.0 - abs(row_bottom - bottom) * 4.0 + k["n"] * 0.005
            main = max(comps, key=body_score)'''
new = '''            # The boss consists of the black body + large red cape + sword.
            # Keep the whole character (cape included) and drop only distant
            # detached effects from neighbouring poses.
            comps.sort(key=lambda k: k["n"], reverse=True)
            main = comps[0]'''
if old not in s:
    print("MISS body")
s = s.replace(old, new)
s = s.replace("if abs(ccx - body_cx) <= 22.0 and abs(ccy - body_cy) <= 70.0:",
              "if abs(ccx - body_cx) <= 60.0 and abs(ccy - body_cy) <= 80.0:")
s = s.replace('("fall", 10.0, False, [(2, i) for i in range(0, 3)]),',
              '("fall", 10.0, False, [(2, i) for i in range(0, 3)]),')
s = s.replace('("land", 9.0, False, [(2, 3), (2, 4), (2, 5)]),',
              '("land", 9.0, False, [(2, 3), (2, 4), (2, 5)]),')
p.write_text(s, encoding="utf-8")
print("patched")
