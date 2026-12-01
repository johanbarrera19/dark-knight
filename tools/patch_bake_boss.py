import pathlib

p = pathlib.Path("scripts/bake_levels.gd")
s = p.read_text(encoding="utf-8")
s = s.replace('sprite.sprite_frames = load("res://Assets/enemies/boss_abomination/frames.tres")',
              'sprite.sprite_frames = load("res://Assets/BOSS/frames.tres")')
s = s.replace("sprite.scale = Vector2(0.68, 0.68)", "sprite.scale = Vector2(0.75, 0.75)")
s = s.replace("sprite.position = Vector2(0, -112.0 * 0.68)", "sprite.offset = Vector2(0, -70.0)")
s = s.replace("shape.size = Vector2(74.0, 148.0)", "shape.size = Vector2(38.0, 80.0)")
s = s.replace("body.position = Vector2(0, -74.0)", "body.position = Vector2(0, -40.0)")
p.write_text(s, encoding="utf-8")
print("bake patched")
