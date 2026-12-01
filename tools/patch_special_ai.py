import pathlib

p = pathlib.Path("scripts/boss_carmesi.gd")
s = p.read_text(encoding="utf-8")
s = s.replace("var wave_cd := 0.0", "var wave_cd := 0.0\nvar special_cd := 0.0")
s = s.replace("\twave_cd = maxf(0.0, wave_cd - delta)", "\twave_cd = maxf(0.0, wave_cd - delta)\n\tspecial_cd = maxf(0.0, special_cd - delta)")
s = s.replace("\tif wave_cd <= 0.0 and dist <= WAVE_RANGE and dist > 80.0:\n\t\t_start_attack(\"wave\")\n\t\treturn",
              "\tif special_cd <= 0.0 and dist <= WAVE_RANGE * 0.9 and rng.randf() < 0.28:\n\t\t_start_attack(\"special\")\n\t\tspecial_cd = 6.0\n\t\treturn\n\tif wave_cd <= 0.0 and dist <= WAVE_RANGE and dist > 80.0:\n\t\t_start_attack(\"wave\")\n\t\treturn")
p.write_text(s, encoding="utf-8")
print("patched")
