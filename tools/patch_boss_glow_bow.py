import pathlib

# ---------------------------------------------------------------- boss.gd
p = pathlib.Path("scripts/boss.gd")
s = p.read_text(encoding="utf-8")

s = s.replace("const SPRITE_SCALE := 0.75", "const SPRITE_SCALE := 0.85")
s = s.replace("const BODY_SIZE := Vector2(38.0, 80.0)", "const BODY_SIZE := Vector2(42.0, 88.0)")
s = s.replace("const CONTACT_RANGE := 48.0", "const CONTACT_RANGE := 52.0")
s = s.replace("return global_position + Vector2(facing * 22.0, -54.0)",
              "return global_position + Vector2(facing * 24.0, -58.0)")
s = s.replace("center = global_position + Vector2(facing * 28.0, -69.0)\n\t\t\tsize = Vector2(56.0, 58.0)",
              "center = global_position + Vector2(facing * 30.0, -70.0)\n\t\t\tsize = Vector2(58.0, 60.0)")
s = s.replace("center = Vector2(global_position.x + facing * 28.0, ground_y - 30.0)\n\t\t\tsize = Vector2(58.0, 44.0)",
              "center = Vector2(global_position.x + facing * 30.0, ground_y - 30.0)\n\t\t\tsize = Vector2(62.0, 46.0)")
s = s.replace("center = global_position + Vector2(facing * 38.0, -42.0)\n\t\t\tsize = Vector2(68.0, 44.0)",
              "center = global_position + Vector2(facing * 40.0, -42.0)\n\t\t\tsize = Vector2(72.0, 46.0)")

# ---------------------------------------------------------------- glow
s = s.replace("var aim_line: Line2D", "var aim_line: Line2D\nvar glow: AnimatedSprite2D\nvar bow: Node2D\nvar bow_arc: Line2D\nvar bow_string: Line2D")
s = s.replace("\tsprite.play(\"idle\")\n\n\tbody_shape", "\tsprite.play(\"idle\")\n\n\t# Red rim silhouette: makes the very dark black armour readable\n\t# against the night background without adding another animation.\n\tglow = AnimatedSprite2D.new()\n\tglow.name = \"Glow\"\n\tglow.sprite_frames = FRAMES\n\tglow.centered = true\n\tglow.offset = Vector2(0.0, SPRITE_OFFSET_Y)\n\tglow.position = Vector2.ZERO\n\tglow.scale = Vector2(SPRITE_SCALE * 1.06, SPRITE_SCALE * 1.06)\n\tglow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS\n\tglow.modulate = Color(1.0, 0.12, 0.08, 0.55)\n\tglow.z_index = -1\n\tadd_child(glow)\n\tglow.play(\"idle\")\n\n\tbody_shape")
s = s.replace("\t_create_aim_line()\n\t_play_anim(\"idle\", true)",
              "\t_create_aim_line()\n\t_create_bow()\n\t_play_anim(\"idle\", true)")

# bow helper after aim line creation
marker = "func _add_visual_helpers() -> void:"
bow_fn = '''func _create_bow() -> void:
\tbow = Node2D.new()
\tbow.name = "Bow"
\tbow.z_index = 6
\tbow.visible = false
\tadd_child(bow)
\tbow_arc = Line2D.new()
\tbow_arc.width = 2.6
\tbow_arc.default_color = Color(1.0, 0.25, 0.18, 0.95)
\tbow_arc.points = PackedVector2Array([
\t\tVector2(0, -22), Vector2(7, -14), Vector2(10, 0),
\t\tVector2(7, 14), Vector2(0, 22),
\t])
\tbow.add_child(bow_arc)
\tbow_string = Line2D.new()
\tbow_string.width = 1.2
\tbow_string.default_color = Color(1.0, 0.72, 0.58, 0.85)
\tbow_string.points = PackedVector2Array([Vector2(0, -22), Vector2(-6, 0), Vector2(0, 22)])
\tbow.add_child(bow_string)


'''
s = s.replace(marker, bow_fn + marker)

# light values
s = s.replace("light.energy = 0.9\n\tlight.texture_scale = 1.0",
              "light.energy = 1.15\n\tlight.texture_scale = 1.25")
s = s.replace("var target_energy := 1.15 + sin(anim_time * 5.0) * 0.1",
              "var target_energy := 1.2 + sin(anim_time * 5.0) * 0.1")
s = s.replace("target_energy = 1.35", "target_energy = 1.45")
s = s.replace("target_energy = 1.65", "target_energy = 1.75")
s = s.replace("light.position = Vector2(facing * 6.0, -55.0 + bob * 0.3)",
              "light.position = Vector2(facing * 6.0, -58.0 + bob * 0.3)")
s = s.replace("hand_light.position = Vector2(facing * 22.0, -55.0 + bob * 0.5)",
              "hand_light.position = Vector2(facing * 24.0, -58.0 + bob * 0.5)")

# brighter base
s = s.replace("var base := 1.12", "var base := 1.2")

# sprite shift + arrow/special motion
s = s.replace("\tsprite.flip_h = facing < 0\n\tsprite.position.x = 0.0",
              "\tsprite.flip_h = facing < 0\n\tvar shift_x := 0.0")
old = '''	elif state == "attack_windup":
		lean = -facing * 0.035
		bob = sin(anim_time * 9.0) * 0.8
		sy = 0.985
	elif state == "attack_active":
		lean = facing * (0.05 if attack_id in ["slash_h", "slash_up"] else 0.025)
		sy = 1.015'''
new = '''	elif state == "attack_windup":
		lean = -facing * 0.05
		bob = sin(anim_time * 9.0) * 0.8
		sy = 0.985
		if attack_id == "arrow":
			lean = -facing * 0.11
			shift_x = -facing * 3.0
			sy = 0.975
		elif attack_id in ["special", "energy", "ground", "air"]:
			lean = -facing * 0.07
			shift_x = -facing * 1.0
	elif state == "attack_active":
		lean = facing * (0.05 if attack_id in ["slash_h", "slash_up"] else 0.04)
		sy = 1.015
		if attack_id == "arrow":
			lean = facing * 0.15
			shift_x = facing * 4.0
			sy = 1.02
		elif attack_id == "slash_h":
			lean = facing * 0.09
			shift_x = facing * 5.0
		elif attack_id == "slash_up":
			lean = facing * 0.12
			shift_x = facing * 2.0
		elif attack_id in ["special", "energy", "ground", "air"]:
			lean = facing * 0.07
			shift_x = facing * 1.0'''
if old not in s:
    print("MISS lean")
s = s.replace(old, new)
s = s.replace("\tsprite.position = Vector2(0.0, bob) + jitter",
              "\tsprite.position = Vector2(shift_x, bob) + jitter")

# sync glow + bow after sprite visuals
marker = "\tif shadow != null:"
sync = '''	if glow != null:
		glow.position = sprite.position
		glow.rotation = sprite.rotation
		glow.scale = sprite.scale * 1.06
		glow.offset = sprite.offset
		glow.flip_h = sprite.flip_h
		if glow.animation != sprite.animation:
			glow.play(sprite.animation)
		glow.frame = sprite.frame
		glow.pause()

	if bow != null:
		var aiming := attack_id == "arrow" and state in ["attack_windup", "attack_active"]
		bow.visible = aiming
		if aiming:
			bow.position = _hand_pos() - global_position + Vector2(facing * 8.0, 0.0)
			bow.scale = Vector2(facing * 0.85, 0.85)
			bow.rotation = (-facing * 0.15) if state == "attack_windup" else (facing * 0.1)
			var pull := 7.0 if state == "attack_windup" else 0.0
			bow_string.points = PackedVector2Array([Vector2(0, -22), Vector2(-pull, 0), Vector2(0, 22)])

'''
s = s.replace(marker, sync + marker)

# spawn the slash effect for every sword swing
s = s.replace("\tvar shape := RectangleShape2D.new()\n\tshape.size = size",
              "\t_spawn_sword_fx(center, rot, kind)\n\n\tvar shape := RectangleShape2D.new()\n\tshape.size = size")
s = s.replace("slash.scale = Vector2(0.32 * flip, 0.32)", "slash.scale = Vector2(0.48 * flip, 0.48)")
p.write_text(s, encoding="utf-8")
print("boss patched")

# ---------------------------------------------------------------- scenes
p = pathlib.Path("Scenes/Boss/Boss.tscn")
s = p.read_text(encoding="utf-8")
s = s.replace("size = Vector2(38, 80)", "size = Vector2(42, 88)")
s = s.replace("scale = Vector2(1.1, 0.7)", "scale = Vector2(1.2, 0.75)")
s = s.replace("scale = Vector2(0.75, 0.75)", "scale = Vector2(0.85, 0.85)")
s = s.replace("position = Vector2(0, -40)", "position = Vector2(0, -44)")
s = s.replace("position = Vector2(0, -55)", "position = Vector2(0, -58)")
s = s.replace("texture_scale = 1.1", "texture_scale = 1.25")
p.write_text(s, encoding="utf-8")

p = pathlib.Path("Scenes/Levels/Level3.tscn")
s = p.read_text(encoding="utf-8")
s = s.replace("size = Vector2(38, 80)", "size = Vector2(42, 88)")
s = s.replace("scale = Vector2(0.75, 0.75)", "scale = Vector2(0.85, 0.85)")
s = s.replace("position = Vector2(0, -40)", "position = Vector2(0, -44)")
p.write_text(s, encoding="utf-8")

p = pathlib.Path("scripts/bake_levels.gd")
s = p.read_text(encoding="utf-8")
s = s.replace("sprite.scale = Vector2(0.75, 0.75)", "sprite.scale = Vector2(0.85, 0.85)")
s = s.replace("shape.size = Vector2(38.0, 80.0)", "shape.size = Vector2(42.0, 88.0)")
s = s.replace("body.position = Vector2(0, -40.0)", "body.position = Vector2(0, -44.0)")
p.write_text(s, encoding="utf-8")
print("scenes patched")
