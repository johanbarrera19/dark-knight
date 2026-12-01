import pathlib

p = pathlib.Path("tools/build_caballero.py")
s = p.read_text(encoding="utf-8")
s = s.replace('lines += ["],", "\\"loop\\": false,", "\\"name\\": &\\"slash\\",", "\\"speed\\": 14.0", "},", "]"]',
              'lines += ["]],", "\\"loop\\": false,", "\\"name\\": &\\"slash\\",", "\\"speed\\": 14.0", "}", "]"]')
s = s.replace('lines += ["],", "\\"loop\\": true,", "\\"name\\": &\\"fly\\",", "\\"speed\\": 12.0", "},", "]"]',
              'lines += ["]],", "\\"loop\\": true,", "\\"name\\": &\\"fly\\",", "\\"speed\\": 12.0", "}", "]"]')
p.write_text(s, encoding="utf-8")
print("patched")
