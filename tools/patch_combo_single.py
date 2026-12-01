import pathlib

p = pathlib.Path("scripts/boss_carmesi.gd")
s = p.read_text(encoding="utf-8")
s = s.replace("combo_hits_left = 2 if id == \"combo\" else 0", "combo_hits_left = 0")
s = s.replace("_melee(Vector2(facing * 38.0, -44.0), Vector2(72.0, 52.0), float(data.damage), 240.0)",
              "_melee(Vector2(facing * 38.0, -44.0), Vector2(84.0, 58.0), float(data.damage) * 2.0, 240.0)")
p.write_text(s, encoding="utf-8")
print("patched")
