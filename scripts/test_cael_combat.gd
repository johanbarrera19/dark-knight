extends Node2D

const CAEL := preload("res://Scenes/Player/Kael.tscn")
const COMBO := ["attack", "combo2", "combo3", "combo3"]
const SKILLS := ["shadow_cut", "steel_dance", "blood_moon"]

var _player: CharacterBody2D
var _failed := false


func _ready() -> void:
	GameState.selected_character = GameState.KAEL
	GameState.weapon_index = 0
	GameState.health = GameState.MAX_HEALTH
	GameState.hero_energy = 100.0
	GameState.skill_loadouts[GameState.KAEL] = SKILLS
	var floor_body := StaticBody2D.new()
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(4800, 80)
	floor_shape.shape = floor_rect
	floor_body.position = Vector2(0, 40)
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	_player = CAEL.instantiate()
	_player.position = Vector2(0, -4)
	add_child(_player)
	await _wait(0.2)
	_verify_frames()
	await _verify_guard()
	await _verify_attacks()
	await _verify_skills()
	print("PASS Cael guards, four-hit combo, aerial and charged attacks and three skills" if not _failed else "FAIL Cael combat animation")
	get_tree().quit(int(_failed))


func _verify_frames() -> void:
	var frames: SpriteFrames = _player.sprite.sprite_frames
	for clip in ["weapon_guard", "guard_hold", "guard_impact", "guard_recovery"]:
		_check(frames.get_frame_count(clip) == 16, clip)
		_check(frames.get_animation_loop(clip) == (clip == "guard_hold"), clip + " loop")
	for phase in [["windup", 24.0, [1.0, 1.0, 0.9]], ["strike", 30.0, [1.3, 1.1, 0.6]], ["recovery", 24.0, [0.8, 1.0, 1.1, 0.9]]]:
		var clip: String = "attack_" + phase[0]
		var weights: Array = phase[2]
		_check(frames.get_frame_count(clip) == weights.size(), clip + " original frame count")
		_check(frames.get_animation_speed(clip) == phase[1], clip + " original FPS")
		for index in frames.get_frame_count(clip):
			var expected := "res://Assets/kael/attack/%s_%02d.png" % [clip, index]
			_check(frames.get_frame_texture(clip, index).resource_path == expected, clip + " original sprite")
			if index < weights.size():
				_check(is_equal_approx(frames.get_frame_duration(clip, index), weights[index]), clip + " original frame duration")
	for prefix in ["combo2", "combo3"]:
		for phase in [["windup", 2], ["strike", 2], ["recovery", 4]]:
			var clip: String = prefix + "_" + phase[0]
			_check(frames.get_frame_count(clip) == phase[1], clip + " original frame count")
			for index in frames.get_frame_count(clip):
				var expected := "res://Assets/kael/combo/%s_%02d.png" % [clip, index]
				_check(frames.get_frame_texture(clip, index).resource_path == expected, clip + " original sprite")
	for phase in ["windup", "strike", "recovery"]:
		_check(not frames.has_animation("combo4_" + phase), "replacement finisher removed")
	for animation: String in ["air", "katana_charge"]:
		var strike := "active" if animation == "air" else "strike"
		var count := frames.get_frame_count(animation + "_windup") + frames.get_frame_count(animation + "_" + strike)
		count += frames.get_frame_count(animation + "_recovery")
		_check(count >= 16 and count <= 24, animation + " frame count")
	var idle_scale: float = _player.sprite.scale.x
	for clip in frames.get_animation_names():
		_player.sprite.play(clip)
		var scale: Vector2 = _player.sprite.scale
		_check(is_equal_approx(scale.x, scale.y), clip + " uniform scale")
		var texture := frames.get_frame_texture(clip, 0) as AtlasTexture
		var combat_art := texture != null and texture.atlas.resource_path.begins_with("res://Assets/kael/combat/")
		_check(scale.x < idle_scale if combat_art else is_equal_approx(scale.x, idle_scale), clip + " source scale")
		var ground_y := 72.0 if combat_art else 70.0
		_check(is_zero_approx(_player.sprite.position.y + ground_y * scale.y), clip + " ground anchor")
	_player.sprite.play("idle")


func _verify_guard() -> void:
	Input.action_press("block")
	await _expect("weapon_guard")
	await _expect("guard_hold")
	var guard_frame: int = _player.sprite.frame
	await _wait(0.16)
	_check(_player.sprite.frame != guard_frame and _player.is_on_floor(), "guard loop remains on ground")
	await _capture("guard")
	var health_before := GameState.health
	_player.take_damage(20.0, _player.global_position + Vector2(22, -36), 0.0, false)
	_check(is_equal_approx(GameState.health, health_before - 3.0), "front block damage")
	await _expect("guard_impact")
	await _wait(0.073)
	_check(_player.sprite.animation == &"guard_impact", "impact maintains full-body recoil")
	await _capture("guard-hit")
	await _expect("guard_hold")
	Input.action_release("block")
	await _expect("guard_recovery")
	await _expect("idle")
	Input.action_press("block")
	await _expect("weapon_guard")
	Input.action_release("block")
	await _expect("guard_recovery")
	Input.action_press("block")
	await _expect("weapon_guard")
	_check(_player.sprite.frame > 0, "fast re-entry resumes the stance transition")
	Input.action_release("block")
	await _expect("idle")
	_player.facing = -1
	await _wait(0.12)
	Input.action_press("block")
	await _expect("guard_hold")
	_check(_player.sprite.flip_h, "guard mirrors when Cael faces left")
	Input.action_release("block")
	await _expect("idle")
	_player.facing = 1


func _verify_attacks() -> void:
	Input.action_press("attack")
	await _expect("attack_windup")
	Input.action_release("attack")
	for i in COMBO.size():
		var clip: String = COMBO[i]
		await _expect(clip + "_strike")
		_check(_player.attack_phase == "active", clip + " contact aligned to active phase")
		_check(_player.attack_variant == i, "combo hit %d retained" % (i + 1))
		if i == 0:
			await _capture("strike")
		await _expect(clip + "_recovery")
		if i + 1 < COMBO.size():
			Input.action_press("attack")
			await _expect(COMBO[i + 1] + "_windup")
			Input.action_release("attack")
	await _expect("idle")
	await _wait(0.11)
	Input.action_press("jump")
	await _expect("jump")
	Input.action_press("attack")
	await _expect("air_windup")
	Input.action_release("attack")
	Input.action_release("jump")
	await _expect("air_active")
	await _capture("air")
	await _expect("air_recovery")
	await _expect("idle")
	await _wait(0.12)
	Input.action_press("charge_attack")
	await _expect("katana_charge_windup")
	await _wait(0.32)
	Input.action_release("charge_attack")
	await _expect("katana_charge_strike")
	await _expect("katana_charge_recovery")
	await _expect("idle")


func _verify_skills() -> void:
	await _wait(0.11)
	for i in SKILLS.size():
		_player.skill_energy.restore(100.0)
		var action: String = GameState.SKILLS.ACTIONS[i]
		var clip: String = SKILLS[i]
		Input.action_press(action)
		await _expect(clip + "_windup")
		Input.action_release(action)
		for contact in (3 if clip == "steel_dance" else 1):
			await _expect("%s_strike_%d" % [clip, contact])
			_check(_player.attack_phase == "active", clip + " contact aligned to active phase")
		await _expect(clip + "_recovery")
		await _expect("idle")
		await _wait(0.12)


func _expect(animation: String, ticks := 100) -> void:
	for i in ticks:
		if _player.sprite.animation == animation:
			return
		await get_tree().physics_frame
	_check(false, "%s was not reached (current %s)" % [animation, _player.sprite.animation])


func _capture(label: String) -> void:
	if "--capture-cael" not in OS.get_cmdline_user_args():
		return
	var viewport := get_viewport()
	await RenderingServer.frame_post_draw
	_check(viewport.get_texture().get_image().save_png("res://.godot/dk-cael-%s.png" % label) == OK, label)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		push_error(message)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
