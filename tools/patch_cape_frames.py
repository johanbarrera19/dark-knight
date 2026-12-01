import pathlib

p = pathlib.Path("tools/build_boss_final2.py")
s = p.read_text(encoding="utf-8")
repl = {
    '("idle", 7.0, True, [(0, 4), (0, 5), (0, 6)]),': '("idle", 7.0, True, [(0, i) for i in range(0, 7)]),',
    '("walk", 9.0, True, [(0, i) for i in range(10, 14)]),': '("walk", 9.0, True, [(0, i) for i in range(7, 14)]),',
    '("run", 12.0, True, [(1, i) for i in range(2, 7)]),': '("run", 12.0, True, [(1, i) for i in range(0, 7)]),',
    '("jump", 10.0, False, [(1, i) for i in range(9, 14)]),': '("jump", 10.0, False, [(1, i) for i in range(7, 14)]),',
    '("fall", 10.0, False, [(2, 0), (2, 1)]),': '("fall", 10.0, False, [(2, 0), (2, 1), (2, 2)]),',
    '("land", 9.0, False, [(2, 4), (2, 5)]),': '("land", 9.0, False, [(2, 3), (2, 4), (2, 5)]),',
    '("roll", 10.0, False, [(2, 0), (2, 1)]),': '("roll", 10.0, False, [(2, 0), (2, 1), (2, 2)]),',
    '("special_windup", 6.0, False, [(0, 4), (0, 5)]),': '("special_windup", 6.0, False, [(0, 0), (0, 1)]),',
    '("special_cast", 8.0, False, [(0, 5), (0, 6)]),': '("special_cast", 8.0, False, [(0, 1), (0, 2)]),',
    '("arrow_windup", 6.0, False, [(0, 4), (0, 5)]),': '("arrow_windup", 6.0, False, [(0, 0), (0, 1)]),',
    '("arrow_shoot", 11.0, False, [(0, 5), (0, 6)]),': '("arrow_shoot", 11.0, False, [(0, 1), (0, 2)]),',
    '("hurt", 12.0, False, [(4, i) for i in range(1, 7)]),': '("hurt", 12.0, False, [(4, i) for i in range(0, 7)]),',
    '("death", 6.0, False, [(4, i) for i in range(9, 14)]),': '("death", 6.0, False, [(4, i) for i in range(7, 14)]),',
    '("intro", 6.0, False, [(0, 4), (0, 5), (0, 6)]),': '("intro", 6.0, False, [(0, 0), (0, 1), (0, 2), (0, 3)]),',
}
for a, b in repl.items():
    if a not in s:
        print("MISS", a[:50])
    s = s.replace(a, b)
s = s.replace("                    pass", "                    d.line([p1, p2], fill=(24, 0, 0, 255), width=8)")
p.write_text(s, encoding="utf-8")
print("patched")
