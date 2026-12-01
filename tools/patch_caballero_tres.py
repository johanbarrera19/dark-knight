import pathlib

p = pathlib.Path("tools/build_caballero.py")
s = p.read_text(encoding="utf-8")
old = '''    lines += ["resource]", "animations = [", "{", "\\"frames\\": ["]
    for i in range(3):
        lines += ["{", "\\"duration\\": 1.0,", "\\"texture\\": ExtResource(\\"1_s%d\\")" % i, "},"]
    lines += ["]", "\\"loop\\": false,", "\\"name\\": &\\"slash\\",", "\\"speed\\": 14.0", "},", "]"]'''
new = '''    lines += ["resource]", "animations = [", "{", "\\"frames\\": ["]
    for i in range(3):
        lines += ["{", "\\"duration\\": 1.0,", "\\"texture\\": ExtResource(\\"1_s%d\\")" % i, "},"]
    lines += ["]],", "\\"loop\\": false,", "\\"name\\": &\\"slash\\",", "\\"speed\\": 14.0", "}", "]"]'''
if old not in s:
    print("MISS slash builder")
s = s.replace(old, new)
old = '''    lines += ["resource]", "animations = [", "{", "\\"frames\\": ["]
    for i in range(2):
        lines += ["{", "\\"duration\\": 1.0,", "\\"texture\\": ExtResource(\\"1_f%d\\")" % i, "},"]
    lines += ["]", "\\"loop\\": true,", "\\"name\\": &\\"fly\\",", "\\"speed\\": 12.0", "},", "]"]'''
new = '''    lines += ["resource]", "animations = [", "{", "\\"frames\\": ["]
    for i in range(2):
        lines += ["{", "\\"duration\\": 1.0,", "\\"texture\\": ExtResource(\\"1_f%d\\")" % i, "},"]
    lines += ["]],", "\\"loop\\": true,", "\\"name\\": &\\"fly\\",", "\\"speed\\": 12.0", "}", "]"]'''
if old not in s:
    print("MISS fireball builder")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("patched")
