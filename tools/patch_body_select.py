import pathlib

p = pathlib.Path("tools/build_boss_nuevo.py")
s = p.read_text(encoding="utf-8")
old = '''            comps.sort(key=lambda k: k["n"], reverse=True)
            main = comps[0]
            mbx, mby, mbw, mbh = main["bbox"]'''
new = '''            # Pick the character body, not the biggest detached slash.  The
            # body is tall and its feet sit on the row's ground line.
            def body_score(k):
                bx, by, bw, bh = k["bbox"]
                bottom = by + bh - 1
                return bh * 2.0 - abs(row_bottom - bottom) * 4.0 + k["n"] * 0.005
            main = max(comps, key=body_score)
            mbx, mby, mbw, mbh = main["bbox"]'''
if old not in s:
    print("MISS main sort")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("patched")
