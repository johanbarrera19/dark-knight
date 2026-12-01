import pathlib

p = pathlib.Path("tools/build_boss_nuevo.py")
s = p.read_text(encoding="utf-8")

# Row-specific animation boundary counts.
s = s.replace("        left_count = 5 if r == 5 else 7\n        frames = split_frames(cols, left_count, 14 - left_count)",
              "        left_counts = {0: 7, 1: 7, 2: 6, 3: 8, 4: 7, 5: 5}\n        left_count = left_counts[r]\n        frames = split_frames(cols, left_count, 14 - left_count)")

old_anims = s[s.index("ANIMATIONS = ["):s.index("\n]\n", s.index("ANIMATIONS = [")) + 3]
new_anims = '''ANIMATIONS = [
    ("idle", 7.0, True, [(0, i) for i in range(7)]),
    ("walk", 9.0, True, [(0, i) for i in range(7, 14)]),
    ("run", 12.0, True, [(1, i) for i in range(7)]),
    ("jump", 10.0, False, [(1, i) for i in range(7, 14)]),
    ("fall", 10.0, False, [(2, i) for i in range(0, 4)]),
    ("land", 9.0, False, [(2, 4), (2, 5)]),
    ("roll", 10.0, False, [(2, i) for i in range(0, 4)]),
    ("attack_normal_windup", 6.0, False, [(2, 6)]),
    ("attack_normal", 12.0, False, [(2, i) for i in range(7, 14)]),
    ("attack_up_windup", 6.0, False, [(3, 8)]),
    ("attack_up", 10.0, False, [(3, i) for i in range(9, 14)]),
    ("air_attack", 12.0, False, [(2, i) for i in range(7, 14)]),
    ("special_windup", 6.0, False, [(3, i) for i in range(0, 4)]),
    ("special_cast", 8.0, False, [(3, i) for i in range(4, 8)]),
    ("arrow_windup", 6.0, False, [(3, i) for i in range(0, 4)]),
    ("arrow_shoot", 11.0, False, [(3, i) for i in range(4, 8)]),
    ("block", 8.0, True, [(5, i) for i in range(0, 5)]),
    ("ground_windup", 8.0, False, [(5, 5), (5, 6)]),
    ("ground_cast", 10.0, False, [(5, i) for i in range(7, 14)]),
    ("hurt", 12.0, False, [(4, i) for i in range(0, 7)]),
    ("death", 6.0, False, [(4, i) for i in range(7, 14)]),
    ("intro", 6.0, False, [(0, i) for i in range(0, 4)]),
    ("attack", 12.0, False, [(2, i) for i in range(7, 14)]),
]
'''
s = s.replace(old_anims, new_anims)
p.write_text(s, encoding="utf-8")
print("patched")
