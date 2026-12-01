import pathlib

# Boss.tscn: new script, frames, scale
p = pathlib.Path("Scenes/Boss/Boss.tscn")
s = p.read_text(encoding="utf-8")
s = s.replace('path="res://scripts/boss.gd"', 'path="res://scripts/boss_carmesi.gd"')
s = s.replace('path="res://Assets/BOSS/frames.tres"', 'path="res://Assets/BOSS/carmesi_frames.tres"')
s = s.replace("size = Vector2(42, 88)", "size = Vector2(38, 80)")
s = s.replace("scale = Vector2(1.2, 0.75)", "scale = Vector2(1.05, 0.7)")
s = s.replace("scale = Vector2(0.85, 0.85)", "scale = Vector2(0.8, 0.8)")
s = s.replace("position = Vector2(0, -44)", "position = Vector2(0, -40)")
s = s.replace("position = Vector2(0, -58)", "position = Vector2(0, -55)")
s = s.replace("energy = 1.1", "energy = 1.0")
s = s.replace("texture_scale = 1.25", "texture_scale = 1.15")
p.write_text(s, encoding="utf-8")

# Level3 embedded boss
p = pathlib.Path("Scenes/Levels/Level3.tscn")
s = p.read_text(encoding="utf-8")
s = s.replace('path="res://scripts/boss.gd"', 'path="res://scripts/boss_carmesi.gd"')
s = s.replace('path="res://Assets/BOSS/frames.tres"', 'path="res://Assets/BOSS/carmesi_frames.tres"')
s = s.replace("scale = Vector2(0.85, 0.85)", "scale = Vector2(0.8, 0.8)")
s = s.replace("position = Vector2(0, -44)", "position = Vector2(0, -40)")
p.write_text(s, encoding="utf-8")

# UI names
p = pathlib.Path("scripts/game_ui.gd")
s = p.read_text(encoding="utf-8")
s = s.replace('"EL VERDUGO"', '"GUERRERO CARMESÍ"')
s = s.replace('"EL VERDUGO HA CAÃDO"', '"GUERRERO CARMESÍ HA CAÍDO"')
s = s.replace('"EL VERDUGO HA CAÍDO"', '"GUERRERO CARMESÍ HA CAÍDO"')
p.write_text(s, encoding="utf-8")

# Bake tool must use the new boss resources if levels are baked again.
p = pathlib.Path("scripts/bake_levels.gd")
s = p.read_text(encoding="utf-8")
s = s.replace('load("res://Assets/BOSS/frames.tres")', 'load("res://Assets/BOSS/carmesi_frames.tres")')
s = s.replace('load("res://scripts/boss.gd")', 'load("res://scripts/boss_carmesi.gd")')
s = s.replace("sprite.scale = Vector2(0.85, 0.85)", "sprite.scale = Vector2(0.8, 0.8)")
s = s.replace("shape.size = Vector2(42.0, 88.0)", "shape.size = Vector2(38.0, 80.0)")
s = s.replace("body.position = Vector2(0, -44.0)", "body.position = Vector2(0, -40.0)")
p.write_text(s, encoding="utf-8")

# test_enemies_5 boss animation check
p = pathlib.Path("scripts/test_enemies_5.gd")
s = p.read_text(encoding="utf-8")
s = s.replace('["idle", "walk", "run", "jump", "fall", "attack_normal", "attack_up", "arrow_shoot", "hurt", "death"]',
              '["idle", "walk", "run", "jump", "fall", "hurt", "attack_normal", "attack2_slash", "wave_cast", "dash", "death", "combo", "turn"]')
p.write_text(s, encoding="utf-8")
print("patched")
