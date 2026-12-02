extends Node

const SCREEN := preload("res://scripts/screen_layout.gd")
const POWER := preload("res://scripts/power_sprite.gd")
const KEYS := [KEY_Z, KEY_B, KEY_N]

var _failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	tree.current_scene = null
	GameState.handheld = SCREEN.mobile_hud()
	var restore := "--restore-session" in OS.get_cmdline_user_args()
	_check(GameState.has_save == restore, "expected save at startup")
	if not restore:
		_check_legacy_saves()
	_check(InputMap.action_get_events("recharge_energy").any(
		func(event): return event is InputEventKey and event.physical_keycode == KEY_G), "G binding")
	for slot in KEYS.size():
		_check(InputMap.action_get_events(GameState.SKILLS.ACTIONS[slot]).any(
			func(event): return event is InputEventKey and event.physical_keycode == KEYS[slot]), "skill key %d" % slot)

	var cycles := 24 if "--soak" in OS.get_cmdline_user_args() else 6
	for cycle in cycles:
		var hero := GameState.selected_character if restore and cycle == 0 else (
			GameState.KAEL if cycle % 2 == 0 else GameState.KNIGHT)
		GameState.selected_character = hero
		GameState._seen_circles = 15
		if restore and cycle == 0:
			await GameState.continue_game()
		elif cycle == 2 or cycle == 5:
			GameState.save_game()
			GameState.load_all()
			await GameState.continue_game()
		else:
			await GameState.play_circle(0)
		var level := tree.current_scene
		if level == null or level.scene_file_path != GameState.LEVEL_SCENES[0]:
			_check(false, "entered a playable level")
			break
		var actor: CharacterBody2D = level.player
		var touch := level.get_node_or_null("GameUI/TouchLayer/TouchControls")
		_check((touch != null) == SCREEN.mobile_hud(), "touch visibility")
		await tree.create_timer(.34).timeout
		var loaded_chunks: int = level._terrain_chunks.filter(func(chunk): return chunk.texture != null).size()
		_check(loaded_chunks > 0 and loaded_chunks < level._terrain_chunks.size(), "only nearby terrain textures are loaded")
		actor.invuln = 60.0
		var slots := GameState.skill_slots()
		_check(slots.size() == 3 and actor.skill_energy.cooldowns.is_empty(), "fresh loadout and cooldowns")
		for slot in slots.size():
			var id: String = slots[slot]
			var texture := POWER.atlas(hero, id)
			_check(texture != null and texture.get_size() == Vector2(576, 324), id + " atlas")
			actor.skill_energy.energy = GameState.SKILLS.max_energy
			actor.facing = 1 if slot % 2 == 0 else -1
			await _press(touch, GameState.SKILLS.ACTIONS[slot])
			_check(actor.skill_energy.cooldowns.has(id) and actor.skill_energy.energy < GameState.SKILLS.max_energy, id + " consumes energy")
			if cycle < 2 and "--capture-powers" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
				var contact := 4 if id == "judgement" else 1
				while actor.state == "special" and actor._special_hit < contact:
					await tree.physics_frame
				_check(actor._special_hit >= contact, id + " animation reached the contact")
				await tree.create_timer(.09, true, true).timeout
				await _capture(id)
			await tree.create_timer(1.34).timeout
		actor.skill_energy.energy = 10.0
		await _press(touch, "recharge_energy")
		_check(actor.state == "recharge", "recharge started")
		if cycle < 2 and "--capture-powers" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
			await tree.create_timer(1.75).timeout
			await _capture(hero + "-recharge")
		await tree.create_timer(3.35).timeout
		_check(actor.skill_energy.energy >= 44.0, "recharge restored energy")
		if is_instance_valid(touch):
			_pointer(touch, "block", true)
			touch.notification(NOTIFICATION_APPLICATION_PAUSED)
			touch.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
			_check(not touch._can_interact() and not Input.is_action_pressed("block"), "suspension clears actions")
			touch.notification(NOTIFICATION_APPLICATION_RESUMED)
			await tree.process_frame
			_check(touch._can_interact(), "touch restored after application resume")
			_pointer(touch, "block", true)
		if cycle == 4:
			await GameState.restart_level(false)
			level = tree.current_scene
			var replacement: CharacterBody2D = level.player
			_check(not is_instance_valid(actor) and replacement.skill_energy.cooldowns.is_empty(), "retry creates fresh skill state")
		await GameState.go_to_menu()
		_check(not is_instance_valid(level) and tree.current_scene.scene_file_path == GameState.MENU_SCENE, "level freed on return")
		_check(not Input.is_action_pressed("block"), "leaving frees touch action")
		print("CYCLE ", cycle + 1, " ", hero, " static memory ", roundi(OS.get_static_memory_usage() / 1048576.0), " MiB")
	Sfx.stop_music()
	tree.unload_current_scene()
	if _failures == 0:
		print("PASS ", cycles, " consecutive level entries, both heroes, six skills and recharge")
	await tree.create_timer(2.0).timeout
	var drain_until := Time.get_ticks_msec() + 1600
	while Time.get_ticks_msec() < drain_until:
		await tree.process_frame
	tree.quit(0 if _failures == 0 else 1)


func _check_legacy_saves() -> void:
	var cfg := ConfigFile.new()
	for old_slots in [null, ["", "", ""]]:
		cfg.set_value("progress", "has_save", true)
		cfg.set_value("progress", "level", 0)
		if old_slots != null:
			cfg.set_value("exploration", "skill_loadouts", {GameState.KAEL: old_slots})
		_check(cfg.save(GameState.SAVE_PATH) == OK, "write legacy fixture")
		GameState.load_all()
		_check(GameState.skill_slots(GameState.KAEL) == ["shadow_cut", "steel_dance", "blood_moon"], "legacy slots restored")
	cfg.set_value("exploration", "explicit_skill_loadouts", true)
	_check(cfg.save(GameState.SAVE_PATH) == OK, "write intentional empty fixture")
	GameState.load_all()
	_check(GameState.skill_slots(GameState.KAEL) == ["", "", ""], "explicit empty slots preserved")
	GameState.skill_loadouts.clear()
	GameState.has_save = true


func _press(touch: Control, action: String) -> void:
	if touch != null:
		_pointer(touch, action, true)
	else:
		Input.action_press(action)
	await get_tree().create_timer(.09, true, true).timeout
	if touch != null:
		_pointer(touch, action, false)
	else:
		Input.action_release(action)


func _pointer(touch: Control, action: String, pressed: bool) -> void:
	var index: int = touch.KEYS.find(action)
	var point: Vector2 = touch.get_global_transform_with_canvas() * touch.button_pos(index)
	_check(touch._pointer_button(17, point, pressed), "touch accepted " + action)


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	_check(get_viewport().get_texture().get_image().save_png("user://" + name + ".png") == OK, name + " capture")


func _check(ok: bool, description: String) -> void:
	if not ok:
		_failures += 1
		push_error(description)
