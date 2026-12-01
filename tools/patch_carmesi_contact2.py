import pathlib

p = pathlib.Path("tools/build_carmesi.py")
s = p.read_text(encoding="utf-8")
old = '''            fr = sheet.crop(mapping[(key, idx)])
            if fr.width <= 0 or fr.height <= 0:
                print('empty', key, idx, mapping[(key, idx)])
                continue
            fr = fr.resize((cell, cell), Image.LANCZOS)'''
new = '''            rx, ry, rw, rh = mapping[(key, idx)]
            fr = sheet.crop((rx, ry, rx + rw, ry + rh))
            if fr.width <= 0 or fr.height <= 0:
                print('empty', key, idx, mapping[(key, idx)])
                continue
            fr = fr.resize((cell, cell), Image.LANCZOS)'''
if old not in s:
    print("MISS")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("patched")
