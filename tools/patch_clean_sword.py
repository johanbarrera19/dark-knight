import pathlib

p = pathlib.Path("tools/build_boss_nuevo.py")
s = p.read_text(encoding="utf-8")
s = s.replace("if abs(ccx - body_cx) <= 38.0 and abs(ccy - body_cy) <= 70.0:",
              "if abs(ccx - body_cx) <= 22.0 and abs(ccy - body_cy) <= 70.0:")
old = '''    ("attack_normal_windup", 6.0, False, [(2, 6)]),
    ("attack_normal", 12.0, False, [(2, i) for i in range(7, 14)]),
    ("attack_up_windup", 6.0, False, [(3, 8)]),
    ("attack_up", 10.0, False, [(3, i) for i in range(9, 13)]),
    ("air_attack", 12.0, False, [(2, i) for i in range(7, 14)]),'''
new = '''    ("attack_normal_windup", 6.0, False, [(0, 0)]),
    ("attack_normal", 12.0, False, [(2, i) for i in range(9, 14)]),
    ("attack_up_windup", 6.0, False, [(0, 0)]),
    ("attack_up", 10.0, False, [(3, i) for i in range(10, 13)]),
    ("air_attack", 12.0, False, [(2, i) for i in range(9, 14)]),'''
if old not in s:
    print("MISS attack map")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("patched")
