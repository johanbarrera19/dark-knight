import pathlib

p = pathlib.Path("scripts/boss_carmesi.gd")
s = p.read_text(encoding="utf-8")
s = s.replace('"windup": 0.26, "active": 0.52, "recover": 0.36, "cd": 1.25,',
              '"windup": 0.26, "active": 0.62, "recover": 0.36, "cd": 1.25,')
s = s.replace("if combo_hits_left > 0 and combo_timer >= 0.16:",
              "if combo_hits_left > 0 and combo_timer >= 0.40:")
p.write_text(s, encoding="utf-8")
print("patched")
