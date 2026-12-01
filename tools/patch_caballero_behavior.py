import pathlib

p = pathlib.Path("scripts/boss_caballero.gd")
s = p.read_text(encoding="utf-8")

s = s.replace("const LIGHT_TEX := preload(\"res://Assets/fx/light.png\")",
              "const LIGHT_TEX := preload(\"res://Assets/fx/light.png\")\nconst SWORD_TEX := preload(\"res://Assets/BOSS/caballero_sword.png\")")
s = s.replace("var body_shape: CollisionShape2D", "var body_shape: CollisionShape2D\nvar sword: Sprite2D")
s = s.replace("const FIREBALL_RANGE := 380.0", "const FIREBALL_RANGE := 680.0")
s = s.replace("var fireball_cd := 0.0", "var fireball_cd := 0.0\nvar attack_hit_timer := 0.0\nvar attack_hit_done := true\nvar fireball_spawned := true")

# Create the single sword overlay used only by the fireball poses.
s = s.replace("\tbody_shape = get_node_or_null(\"Body\") as CollisionShape2D", "\tsword = Sprite2D.new()\n\tsword.name = \"Sword\"\n\tsword.texture = SWORD_TEX\n\tsword.centered = true\n\tsword.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)\n\tsword.z_index = -1\n\tsword.visible = false\n\tadd_child(sword)\n\n\tbody_shape = get_node_or_null(\"Body\") as CollisionShape2D")

# No automatic contact damage: all damage must come from an animated attack.
s = s.replace("\tif state not in [\"hurt\", \"attack_windup\", \"attack_active\", \"fireball_windup\", \"fireball_cast\"]:\n\t\t_contact_damage()\n\n", "")
old_contact = '''func _contact_damage() -> void:
	if contact_cd > 0.0 or player == null or not is_instance_valid(player):
		return
	if absf(player.global_position.x - global_position.x) < CONTACT_RANGE and absf(player.global_position.y - global_position.y) < 76.0:
		contact_cd = 0.9
		player.take_damage(CONTACT_DAMAGE, global_position, facing * 200.0)


'''
if old_contact not in s:
    print("MISS contact")
s = s.replace(old_contact, "")

# Chase: run always; fireballs only when genuinely far.
s = s.replace('''	if attack_cd <= 0.0 and dist <= ATTACK_RANGE:
		_choose_melee(dist)
		return
	if fireball_cd <= 0.0 and dist <= FIREBALL_RANGE and dist > 110.0 and rng.randf() < 0.34:
		_start_fireball()
		return

	var speed := RUN_SPEED if dist > 150.0 else WALK_SPEED
	velocity.x = move_toward(velocity.x, facing * speed, 1100.0 * delta)''', '''	if attack_cd <= 0.0 and dist <= ATTACK_RANGE:
		_choose_melee(dist)
		return
	if fireball_cd <= 0.0 and dist >= 240.0 and dist <= FIREBALL_RANGE and rng.randf() < 0.62:
		_start_fireball()
		return

	# Persecución en carrera, como los demás enemigos.
	velocity.x = move_toward(velocity.x, facing * RUN_SPEED, 1200.0 * delta)''')

# Damage happens after the sword completes part of its swing.
s = s.replace('''		state = "attack_active"
		var data: Dictionary = ATTACK_DATA[attack_id]
		state_timer = float(data.active)
		_play("combo" if attack_id == "combo" else "attack_slash", true)
		_perform_attack()''', '''		state = "attack_active"
		var data: Dictionary = ATTACK_DATA[attack_id]
		state_timer = float(data.active)
		attack_hit_timer = 0.10
		attack_hit_done = false
		_play("combo" if attack_id == "combo" else "attack_slash", true)''')
s = s.replace('''func _state_active(delta: float) -> void:
	state_timer -= delta
	if state_timer <= 0.0:''', '''func _state_active(delta: float) -> void:
	state_timer -= delta
	if not attack_hit_done:
		attack_hit_timer -= delta
		if attack_hit_timer <= 0.0:
			attack_hit_done = true
			_perform_attack()
	if state_timer <= 0.0:''')

# Fireball release timing, after the cast animation has begun.
s = s.replace('''		state = "fireball_cast"
		state_timer = float(ATTACK_DATA.fireball.active)
		_play("fireball_cast", true)
		_spawn_fireball()''', '''		state = "fireball_cast"
		state_timer = float(ATTACK_DATA.fireball.active)
		_play("fireball_cast", true)
		fireball_spawned = false
		attack_hit_timer = 0.08''')
s = s.replace('''func _state_fireball_cast(delta: float) -> void:
	state_timer -= delta
	if state_timer <= 0.0:''', '''func _state_fireball_cast(delta: float) -> void:
	state_timer -= delta
	if not fireball_spawned:
		attack_hit_timer -= delta
		if attack_hit_timer <= 0.0:
			fireball_spawned = true
			_spawn_fireball()
	if state_timer <= 0.0:''')

# The sword is part of the character in every animation except the fireball
# cast, where the sheet omits it; show exactly one overlay there.
s = s.replace('''	sprite.position = Vector2(0.0, bob)
	sprite.rotation = lerpf(sprite.rotation, lean, 0.25)
	sprite.scale = sprite.scale.lerp(Vector2(SPRITE_SCALE * sx, SPRITE_SCALE * sy), 0.3)''', '''	sprite.position = Vector2(0.0, bob)
	sprite.rotation = lerpf(sprite.rotation, lean, 0.25)
	# Absolute constant size: no shrinking during any animation.
	sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)

	if sword != null:
		sword.visible = state in ["fireball_windup", "fireball_cast"]
		sword.flip_h = facing < 0
		sword.position = Vector2(facing * 28.0, 12.0)
		sword.rotation = 0.0
		sword.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)''')
s = s.replace('''	glow.position = sprite.position
	glow.rotation = sprite.rotation
	glow.scale = sprite.scale * 1.04''', '''	glow.position = sprite.position
	glow.rotation = sprite.rotation
	glow.scale = Vector2(SPRITE_SCALE * 1.04, SPRITE_SCALE * 1.04)''')

# Remove now-unused size variables (keep lean/bob for motion only).
s = s.replace("\tvar sx := 1.0\n\tvar sy := 1.0\n", "")
for line in ["\t\tsy = 0.985\n", "\t\tsx = 1.02\n", "\t\tsy = 0.97\n", "\t\tsx = 1.06\n", "\t\tsy = 0.91\n"]:
    s = s.replace(line, "")
p.write_text(s, encoding="utf-8")
print("patched")
