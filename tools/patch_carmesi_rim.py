import pathlib

p = pathlib.Path("scripts/boss_carmesi.gd")
s = p.read_text(encoding="utf-8")
s = s.replace("glow.modulate = Color(1.0, 0.06, 0.04, 0.22)", "glow.modulate = Color(1.0, 0.06, 0.04, 0.36)")
s = s.replace("glow.scale = Vector2(SPRITE_SCALE * 1.03, SPRITE_SCALE * 1.03)", "glow.scale = Vector2(SPRITE_SCALE * 1.04, SPRITE_SCALE * 1.04)")
s = s.replace("glow.scale = sprite.scale * 1.03", "glow.scale = sprite.scale * 1.04")
s = s.replace("light.energy = 1.35", "light.energy = 1.55")
s = s.replace("light.texture_scale = 1.35", "light.texture_scale = 1.45")
p.write_text(s, encoding="utf-8")
print("patched")
