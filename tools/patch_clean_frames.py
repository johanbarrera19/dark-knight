import pathlib

p = pathlib.Path("tools/build_boss_final2.py")
s = p.read_text(encoding="utf-8")
repl = {
    '("idle", 7.0, True, [(0, i) for i in range(7)]),': '("idle", 7.0, True, [(0, 4), (0, 5), (0, 6)]),',
    '("walk", 9.0, True, [(0, i) for i in range(7, 14)]),': '("walk", 9.0, True, [(0, i) for i in range(10, 14)]),',
    '("run", 12.0, True, [(1, i) for i in range(7)]),': '("run", 12.0, True, [(1, i) for i in range(2, 7)]),',
    '("jump", 10.0, False, [(1, i) for i in range(7, 14)]),': '("jump", 10.0, False, [(1, i) for i in range(9, 14)]),',
    '("fall", 10.0, False, [(2, 0), (2, 1), (2, 2)]),': '("fall", 10.0, False, [(2, 0), (2, 1)]),',
    '("land", 9.0, False, [(2, 3), (2, 4), (2, 5)]),': '("land", 9.0, False, [(2, 4), (2, 5)]),',
    '("roll", 10.0, False, [(2, 0), (2, 1), (2, 2)]),': '("roll", 10.0, False, [(2, 0), (2, 1)]),',
    '("special_windup", 6.0, False, [(0, 0), (0, 1)]),': '("special_windup", 6.0, False, [(0, 4), (0, 5)]),',
    '("special_cast", 8.0, False, [(0, 1), (0, 2), (0, 3)]),': '("special_cast", 8.0, False, [(0, 5), (0, 6)]),',
    '("arrow_windup", 6.0, False, [(0, 0), (0, 1)]),': '("arrow_windup", 6.0, False, [(0, 4), (0, 5)]),',
    '("arrow_shoot", 11.0, False, [(0, 2), (0, 3), (0, 4)]),': '("arrow_shoot", 11.0, False, [(0, 5), (0, 6)]),',
    '("hurt", 12.0, False, [(4, i) for i in range(7)]),': '("hurt", 12.0, False, [(4, i) for i in range(1, 7)]),',
    '("death", 6.0, False, [(4, i) for i in range(7, 14)]),': '("death", 6.0, False, [(4, i) for i in range(9, 14)]),',
    '("intro", 6.0, False, [(0, i) for i in range(4)]),': '("intro", 6.0, False, [(0, 4), (0, 5), (0, 6)]),',
}
for a, b in repl.items():
    if a not in s:
        print("MISS", a[:50])
    s = s.replace(a, b)
p.write_text(s, encoding="utf-8")
print("patched")
