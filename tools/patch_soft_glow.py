import pathlib

p = pathlib.Path("scripts/boss_carmesi.gd")
s = p.read_text(encoding="utf-8")
old = "\tsprite.play(\"idle\")\n\n\tbody = get_node_or_null(\"Body\")"
new = '''\tsprite.play("idle")

	glow = AnimatedSprite2D.new()
	glow.name = "Glow"
	glow.sprite_frames = FRAMES
	glow.centered = true
	glow.offset = Vector2(0.0, SPRITE_OFFSET_Y)
	glow.scale = Vector2(SPRITE_SCALE * 1.03, SPRITE_SCALE * 1.03)
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	glow.modulate = Color(1.0, 0.06, 0.04, 0.22)
	glow.z_index = -1
	glow.play("idle")
	add_child(glow)

	body = get_node_or_null("Body")'''
if old not in s:
    print("MISS glow create")
s = s.replace(old, new)
s = s.replace("\tsprite.modulate = tint\n\n\tif shadow != null:",
              '''\tsprite.modulate = tint

	if glow != null:
		glow.position = sprite.position
		glow.rotation = sprite.rotation
		glow.scale = sprite.scale * 1.03
		glow.offset = sprite.offset
		glow.flip_h = sprite.flip_h
		if String(glow.animation) != String(sprite.animation):
			glow.play(sprite.animation)
		glow.frame = sprite.frame
		glow.pause()

	if shadow != null:''')
s = s.replace("light.energy = 0.9", "light.energy = 1.35")
s = s.replace("light.texture_scale = 1.15", "light.texture_scale = 1.35")
p.write_text(s, encoding="utf-8")
print("patched")
