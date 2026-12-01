import pathlib

p = pathlib.Path("tools/build_boss_nuevo.py")
s = p.read_text(encoding="utf-8")

old = '''def split_frames(cols, count):
    xs = np.where(cols)[0]
    if len(xs) == 0:
        return []
    start, end = int(xs.min()), int(xs.max())
    gaps = []
    run = None
    for x in range(start, end + 1):
        if not cols[x]:
            if run is None:
                run = x
        elif run is not None:
            gaps.append((run, x - 1))
            run = None
    if run is not None:
        gaps.append((run, end))
    # Internal gaps only; choose count-1 largest if there are extra.
    gaps = [g for g in gaps if g[0] > start and g[1] < end]
    if len(gaps) >= count - 1:
        gaps = sorted(sorted(gaps, key=lambda g: g[1] - g[0], reverse=True)[:count - 1], key=lambda g: g[0])
        cuts = [start] + [((g[0] + g[1]) // 2) for g in gaps] + [end + 1]
    else:
        cuts = [int(round(start + (end + 1 - start) * i / count)) for i in range(count + 1)]
    return [(cuts[i], cuts[i + 1]) for i in range(count)]'''
new = '''def split_frames(cols, left_count, right_count):
    """Split a row into two animations using the real gap between them."""
    xs = np.where(cols)[0]
    if len(xs) == 0:
        return []
    start, end = int(xs.min()), int(xs.max())
    total = end + 1 - start
    expected = start + int(total * left_count / (left_count + right_count))
    gaps = []
    run = None
    for x in range(start, end + 1):
        if not cols[x]:
            if run is None:
                run = x
        elif run is not None:
            gaps.append((run, x - 1))
            run = None
    if run is not None:
        gaps.append((run, end))
    internal = [g for g in gaps if g[0] > start and g[1] < end]
    boundary = expected
    if internal:
        # The animation boundary is the gap nearest the expected split.
        def distance(g):
            return abs((g[0] + g[1]) * 0.5 - expected)
        near = min(internal, key=distance)
        if distance(near) < total * 0.18:
            boundary = (near[0] + near[1]) // 2
    left = [(start + int(round((boundary - start) * i / left_count)),
             start + int(round((boundary - start) * (i + 1) / left_count)))
            for i in range(left_count)]
    right = [(boundary + int(round((end + 1 - boundary) * i / right_count)),
              boundary + int(round((end + 1 - boundary) * (i + 1) / right_count)))
             for i in range(right_count)]
    return left + right'''
if old not in s:
    print("MISS split")
s = s.replace(old, new)

# Row-specific animation split.
s = s.replace("        frames = split_frames(cols, 14)",
              "        left_count = 5 if r == 5 else 7\n        frames = split_frames(cols, left_count, 14 - left_count)")
p.write_text(s, encoding="utf-8")
print("patched")
