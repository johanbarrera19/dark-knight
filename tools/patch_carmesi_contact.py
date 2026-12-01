import pathlib

p = pathlib.Path("tools/build_carmesi.py")
s = p.read_text(encoding="utf-8")
old = "            fr = sheet.crop(mapping[(key, idx)])\n            fr = fr.resize((cell, cell), Image.LANCZOS)"
new = ("            fr = sheet.crop(mapping[(key, idx)])\n"
       "            if fr.width <= 0 or fr.height <= 0:\n"
       "                print('empty', key, idx, mapping[(key, idx)])\n"
       "                continue\n"
       "            fr = fr.resize((cell, cell), Image.LANCZOS)")
if old not in s:
    print("MISS")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("patched")
