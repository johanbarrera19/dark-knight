import pathlib

p = pathlib.Path("scripts/boss.gd")
s = p.read_text(encoding="utf-8")
s = s.replace('\t\t"ground":\n\t\t\treturn "ground_windup"\n\t\t"energy", "air":',
              '\t\t"energy", "ground", "air":')
s = s.replace('\t\t"ground":\n\t\t\treturn "ground_cast"\n\t\t"energy", "air":',
              '\t\t"energy", "ground", "air":')
s = s.replace("var target_energy := 0.85 + sin(anim_time * 5.0) * 0.08",
              "var target_energy := 1.0 + sin(anim_time * 5.0) * 0.1")
p.write_text(s, encoding="utf-8")
print("ok")
