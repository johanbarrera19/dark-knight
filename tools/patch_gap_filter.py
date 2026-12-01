import pathlib

p = pathlib.Path("tools/build_boss_nuevo.py")
s = p.read_text(encoding="utf-8")
old = '''            keep = labels == main["id"]
            for comp in comps[1:]:
                if comp["n"] < 30:
                    continue
                cx0, cy0, cw, ch = comp["bbox"]
                ccx = cx0 + cw * 0.5
                ccy = cy0 + ch * 0.5
                if abs(ccx - body_cx) <= 60.0 and abs(ccy - body_cy) <= 80.0:
                    keep |= labels == comp["id"]'''
new = '''            keep = labels == main["id"]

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
                if gx <= 8 and gy <= 8:
                    keep |= labels == comp["id"]'''
if old not in s:
    print("MISS keep2")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("patched")
