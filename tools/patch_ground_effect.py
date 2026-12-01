import pathlib

# Offset: frame baseline is row 190 of a 200 px cell.  At scale 0.8 the
# baseline must land exactly on the node origin: -(190-100)*0.8 = -72.
p = pathlib.Path("scripts/boss_carmesi.gd")
s = p.read_text(encoding="utf-8")
s = s.replace("const SPRITE_OFFSET_Y := -70.0", "const SPRITE_OFFSET_Y := -72.0")
s = s.replace('preload("res://Assets/BOSS/carmesi_fx_4.png")', 'preload("res://Assets/BOSS/carmesi_slash_fx.png")')
s = s.replace("spr.scale = Vector2(0.34 * (1.0 if facing > 0 else -1.0), 0.34)",
              "spr.scale = Vector2(0.20 * (1.0 if facing > 0 else -1.0), 0.20)")
p.write_text(s, encoding="utf-8")

p = pathlib.Path("Scenes/Boss/Boss.tscn")
s = p.read_text(encoding="utf-8")
s = s.replace("offset = Vector2(0, -70)", "offset = Vector2(0, -72)")
p.write_text(s, encoding="utf-8")

p = pathlib.Path("scripts/carmesi_wave.gd")
s = p.read_text(encoding="utf-8")
s = s.replace('const TEX := preload("res://Assets/BOSS/carmesi_fx_4.png")',
              'const TEX := preload("res://Assets/BOSS/carmesi_slash_fx.png")')
s = s.replace("sprite.scale = Vector2(0.52 * scale_mult, 0.52 * scale_mult)",
              "sprite.scale = Vector2(0.28 * scale_mult, 0.28 * scale_mult)")
s = s.replace("sprite.scale = Vector2(0.52 * scale_mult * pulse, 0.52 * scale_mult * pulse)",
              "sprite.scale = Vector2(0.28 * scale_mult * pulse, 0.28 * scale_mult * pulse)")
s = s.replace("trail.scale = Vector2(0.38 * scale_mult, 0.38 * scale_mult)",
              "trail.scale = Vector2(0.20 * scale_mult, 0.20 * scale_mult)")
p.write_text(s, encoding="utf-8")

p = pathlib.Path("Scenes/Boss/CarmesiWave.tscn")
s = p.read_text(encoding="utf-8")
s = s.replace('path="res://Assets/BOSS/carmesi_fx_4.png"', 'path="res://Assets/BOSS/carmesi_slash_fx.png"')
p.write_text(s, encoding="utf-8")
print("patched")
