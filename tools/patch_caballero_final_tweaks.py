import pathlib

p = pathlib.Path("scripts/boss_caballero.gd")
s = p.read_text(encoding="utf-8")

s = s.replace("const RUN_SPEED := 168.0", "const RUN_SPEED := 190.0")
s = s.replace('''const ATTACK_DATA := {
	"slash_h": {"windup": 0.28, "active": 0.16, "recover": 0.30, "cd": 0.45, "damage": 24.0},
	"slash_down": {"windup": 0.34, "active": 0.18, "recover": 0.34, "cd": 0.62, "damage": 30.0},
	"combo": {"windup": 0.24, "active": 0.46, "recover": 0.32, "cd": 1.15, "damage": 19.0},
	"fireball": {"windup": 0.42, "active": 0.32, "recover": 0.38, "cd": 2.4, "damage": 18.0},
}''', '''const ATTACK_DATA := {
	"slash_h": {"windup": 0.25, "active": 0.18, "recover": 0.10, "cd": 0.12, "damage": 22.0},
	"slash_down": {"windup": 0.25, "active": 0.18, "recover": 0.10, "cd": 0.12, "damage": 24.0},
	"combo": {"windup": 0.20, "active": 0.30, "recover": 0.10, "cd": 0.15, "damage": 20.0},
	"fireball": {"windup": 0.42, "active": 0.32, "recover": 0.38, "cd": 2.4, "damage": 18.0},
}''')
s = s.replace("var combo_cd := 0.0", "var combo_cd := 0.0\nvar attacks_left := 0")
s = s.replace("\t\tattack_hit_timer = 0.10", "\t\tattack_hit_timer = 0.08")

s = s.replace('''func _choose_melee(dist: float) -> void:
	if combo_cd <= 0.0 and dist < 88.0 and rng.randf() < 0.4:
		_start_attack("combo")
		combo_cd = 3.2
	elif rng.randf() < 0.55:
		_start_attack("slash_h")
	else:
		_start_attack("slash_down")''', '''func _choose_melee(dist: float) -> void:
	# Four consecutive sword slashes, no pause between them.
	if combo_cd <= 0.0:
		attacks_left = 4
		combo_cd = 2.0
		_start_attack("slash_h")
	elif attacks_left > 0:
		_start_attack("slash_down" if attacks_left % 2 == 0 else "slash_h")
	elif rng.randf() < 0.5:
		_start_attack("slash_h")
	else:
		_start_attack("slash_down")''')

s = s.replace('''func _state_recover(delta: float) -> void:
	state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
	if state_timer <= 0.0:
		attack_cd = float(ATTACK_DATA[attack_id].cd)
		attack_id = ""
		_enter_chase()''', '''func _state_recover(delta: float) -> void:
	state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
	if state_timer <= 0.0:
		# Continue the chain immediately if the player is still in reach.
		if attacks_left > 1 and player != null and is_instance_valid(player) and absf(player.global_position.x - global_position.x) <= ATTACK_RANGE + 16.0:
			attacks_left -= 1
			_start_attack("slash_down" if attacks_left % 2 == 0 else "slash_h")
			return
		attacks_left = 0
		attack_cd = 0.12
		attack_id = ""
		_enter_chase()''')

# Damage reaction: stay upright, no borrowed hurt/death pose.
s = s.replace('''	invuln = 0.3
	if state not in ["dead", "hurt"]:
		state = "hurt"
		state_timer = 0.26
		attack_id = ""
		attack_serial += 1
		_play("hurt", true)
		velocity.x = signf(global_position.x - from_pos.x) * 120.0''', '''	invuln = 0.3
	attacks_left = 0
	if state not in ["dead", "hurt"]:
		state = "hurt"
		state_timer = 0.18
		attack_id = ""
		attack_serial += 1
		# Keep the normal upright stance; only the hit flash changes.
		_play("idle", true)
		velocity.x = signf(global_position.x - from_pos.x) * 70.0''')
s = s.replace('''		"hurt":
			_play("hurt")''', '''		"hurt":
			_play("idle")''')

# Remove the hurt lean/crouch from the visual post-processing.
s = s.replace('''	elif state == "hurt":
		lean = -facing * 0.07
		bob = -2.0
''', "")

# Clean sword overlay, held at the side; never below the feet.
s = s.replace("sword.position = Vector2(facing * 28.0, 12.0)", "sword.position = Vector2(facing * 18.0, -28.0)")
p.write_text(s, encoding="utf-8")
print("patched")
