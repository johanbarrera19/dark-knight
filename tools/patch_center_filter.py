import pathlib

p = pathlib.Path("tools/build_boss_nuevo.py")
s = p.read_text(encoding="utf-8")

# Replace the body/gap filtering with a simple, reliable rule: a component
# belongs to this cell only if its centre is inside the cell.  This keeps the
# whole boss (body + red cape + sword) and drops effects bled from neighbours.
start = s.index("            # The boss consists of the black body")
end = s.index("            # Keep the character body and only pieces", start)
new = '''            # A component belongs to this cell only when its centre is in
            # the cell.  This retains the complete character (body, red cape,
            # sword) while rejecting pieces that bleed in from the next pose.
            comps = [k for k in comps if k["n"] >= 25]
            cell_w = cell.shape[1]
            keep = np.zeros_like(mask)
            kept = []
            for k in comps:
                kx, ky, kw, kh = k["bbox"]
                if 0 <= kx + kw * 0.5 <= cell_w:
                    keep |= labels == k["id"]
                    kept.append(k)
            if not kept:
                continue
            kept.sort(key=lambda k: k["n"], reverse=True)
            main = kept[0]
            mbx, mby, mbw, mbh = main["bbox"]
            body_cx = mbx + mbw * 0.5
            body_cy = mby + mbh * 0.5
            body_bottom = mby + mbh - 1
'''
s = s[:start] + new + s[end:]

# Remove the now-dead second "keep" block and its gap helper.
old = '''            # Keep the character body and only pieces touching/very close to
            # it.  Detached attack effects/balls from adjacent poses are not
            # part of the character animation.
            keep = labels == main["id"]

            def bbox_gap(a, b):
                ax, ay, aw, ah = a
                bx, by, bw, bh = b
                gx = max(0, bx - (ax + aw - 1), ax - (bx + bw - 1))
                gy = max(0, by - (ay + ah - 1), ay - (by + bh - 1))
                return gx, gy

            for comp in comps[1:]:
                if comp["n"] < 25:
                    continue
                gx, gy = bbox_gap(comp["bbox"], main["bbox"])
                # Cape/sword pieces touch or overlap the body; detached
                # effects from a neighbouring pose are separated by a gap.
                if (comp["n"] >= 250 and gx <= 35 and gy <= 35) or (gx <= 8 and gy <= 8):
                    keep |= labels == comp["id"]
            out = cell.copy()
            out[cell[:, :, 3] <= 8] = 0
            out[~keep] = 0
            bb = np.where(out[:, :, 3] > 4)'''
new = '''            out = cell.copy()
            out[cell[:, :, 3] <= 8] = 0
            out[~keep] = 0
            bb = np.where(out[:, :, 3] > 4)'''
if old not in s:
    print("MISS dead block")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("patched")
