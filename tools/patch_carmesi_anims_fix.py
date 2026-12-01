import pathlib

p = pathlib.Path("tools/build_carmesi3.py")
s = p.read_text(encoding="utf-8")
repl = {
    '("attack_windup", 8.0, False, [(3, "L", 0), (3, "L", 1)]),':
        '("attack_windup", 8.0, False, [(3, "L", 0)]),',
    '("attack2_windup", 8.0, False, [(3, "R", 0), (3, "R", 1)]),':
        '("attack2_windup", 8.0, False, [(3, "R", 1)]),',
    '("attack2_recover", 8.0, False, [(3, "R", 5)]),':
        '("attack2_recover", 8.0, False, [(3, "L", 6)]),',
    '("combo", 12.0, False, [(3, "L", 2), (3, "L", 3), (3, "L", 4), (3, "R", 2), (3, "R", 3)]),':
        '("combo", 12.0, False, [(3, "L", 0), (3, "L", 2), (3, "L", 3), (3, "R", 2), (3, "R", 3)]),',
}
for a, b in repl.items():
    if a not in s:
        print("MISS", a[:40])
    s = s.replace(a, b)
p.write_text(s, encoding="utf-8")
print("patched")
