import pathlib

p = pathlib.Path("tools/build_boss_nuevo.py")
s = p.read_text(encoding="utf-8")
old = "                if gx <= 8 and gy <= 8:\n                    keep |= labels == comp[\"id\"]"
new = ("                if (comp[\"n\"] >= 250 and gx <= 35 and gy <= 35) or "
       "(gx <= 8 and gy <= 8):\n                    keep |= labels == comp[\"id\"]")
if old not in s:
    print("MISS gap large")
else:
    s = s.replace(old, new)
    p.write_text(s, encoding="utf-8")
    print("patched")
