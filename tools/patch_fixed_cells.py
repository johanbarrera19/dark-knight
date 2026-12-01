import pathlib

p = pathlib.Path("tools/build_boss_nuevo.py")
s = p.read_text(encoding="utf-8")
old = '''        band_fg = fg[y0:y1 + 1]
        cols = band_fg.any(axis=0)
        left_counts = {0: 7, 1: 7, 2: 6, 3: 8, 4: 7, 5: 5}
        left_count = left_counts[r]
        frames = split_frames(cols, left_count, 14 - left_count)'''
new = '''        band_fg = fg[y0:y1 + 1]
        # The sheet is generated on a regular 14-column grid; using the real
        # cell boundaries is more reliable than trying to infer animation
        # boundaries from the (sometimes touching) silhouettes.
        frames = [(int(round(c * 1536 / 14)), int(round((c + 1) * 1536 / 14)))
                  for c in range(14)]'''
if old not in s:
    print("MISS fixed")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("patched")
