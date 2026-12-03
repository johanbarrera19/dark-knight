extends Node

const SCREEN := preload("res://scripts/screen_layout.gd")
const PORTAL_ART := preload("res://scripts/sanctuary_art.gd")


func _ready() -> void:
	call_deferred("_verify")


func _verify() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _review_rael_frames()
	await _check_character_selection()
	for hero in [GameState.KAEL, GameState.KNIGHT]:
		GameState.selected_character = hero
		GameState.skill_loadouts.erase(hero)
		var level := (load(GameState.LEVEL_SCENES[0]) as PackedScene).instantiate()
		get_tree().root.add_child(level)
		get_tree().current_scene = level
		await get_tree().physics_frame
		await get_tree().process_frame
		var hud := level.get_node("GameUI")
		assert((hud.get_node_or_null("TouchLayer") != null) == SCREEN.mobile_hud())
		var portrait := hud._shared_hud.get_node("HeroPortrait") as TextureRect
		var path := "cael.png" if hero == GameState.KAEL else "rael.png"
		assert(portrait.texture.resource_path.ends_with(path))
		assert(portrait.modulate == Color.WHITE)
		for entry in level.exploration._targets:
			assert(not String(entry.prompt).begins_with("Retomar "))
			assert(entry.prompt != "Desbloquear atajo")
		var route = level.expansion
		var exit: Dictionary = route.main_portals[route.zones.size() - 1]
		assert(exit.marker.visible and not exit.available.call())
		for section in level.remaining:
			level.remaining[section] = 0
		assert(exit.available.call())
		var marker: Node2D = level.exploration._altars[0]
		var actions: Array = level.exploration._targets.filter(func(entry): return entry.node == marker)
		assert(actions.size() == 1)
		level.player.global_position = marker.global_position - Vector2(25, 1)
		level.player.camera.reset_smoothing()
		level.player.camera.force_update_scroll()
		await _capture("hud-" + hero)
		actions[0]["call"].call()
		var nexus: CanvasLayer = level.exploration.get_child(-1)
		assert(get_tree().paused and nexus.find_child("SaveSanctuary", true, false) == null)
		await get_tree().create_timer(0.26).timeout
		assert(Rect2(Vector2.ZERO, nexus._root.size).encloses(nexus._forge.get_global_rect()))
		await _capture("nexus-" + hero)
		nexus.find_child("UpgradeSanctuary", true, false).pressed.emit()
		assert(nexus._mode == "weapon" and nexus._ranks.visible and nexus._quote.max_rank == GameState.ECONOMY.weapon_costs.size())
		await _capture("nexus-weapon-" + hero)
		var weapon_rank := GameState.upgrade_rank()
		GameState.souls = 500
		nexus._update("")
		nexus.find_child("ConfirmUpgrade", true, false).pressed.emit()
		assert(GameState.upgrade_rank() == weapon_rank + 1 and nexus._mode == "weapon")
		nexus.find_child("UpgradeArmor", true, false).pressed.emit()
		assert(nexus._mode == "armor" and nexus._icon.texture != null)
		nexus.find_child("PotionShop", true, false).pressed.emit()
		assert(nexus._potion_panel.visible and nexus._potion_prices.size() == GameState.POTIONS.ITEMS.size())
		await get_tree().process_frame
		var outer := nexus._root.get_child(0) as Control
		assert(outer.get_global_rect().encloses(nexus._potion_panel.get_global_rect()))
		assert(outer.get_global_rect().encloses(nexus._status.get_global_rect()))
		await _capture("nexus-potions-" + hero)
		var stock: int = GameState.potions[1]
		var balance := GameState.souls
		nexus.find_child("PotionAction1", true, false).pressed.emit()
		assert(GameState.potions[1] == stock + 1 and GameState.souls == balance - GameState.POTIONS.ITEMS[1].price)
		GameState.health = 55.0
		nexus.find_child("RestoreSanctuary", true, false).pressed.emit()
		assert(GameState.health == GameState.MAX_HEALTH and GameState.sanctuary == nexus._target)
		nexus.find_child("CloseSanctuary", true, false).pressed.emit()
		assert(not get_tree().paused)
		get_tree().current_scene = self
		level.queue_free()
		await get_tree().process_frame
	await _check_campaign(GameState.KAEL)
	await _check_campaign(GameState.KNIGHT)
	await _check_pause_exit()
	print("PASS shared HUD, native portraits, integrated Nexus and all four circles with Cael and Rael (%s)" % ("touch" if SCREEN.mobile_hud() else "desktop"))
	Sfx.stop_music()
	await _until(func(): return Sfx.score.players.all(func(channel): return not channel.playing), "music fade")
	var drain_until := Time.get_ticks_msec() + 1200
	while Time.get_ticks_msec() < drain_until:
		await get_tree().process_frame
	get_tree().quit()


func _review_rael_frames() -> void:
	var frames := preload("res://Assets/player_new/espada/frames.tres")
	var preview := AnimatedSprite2D.new()
	preview.sprite_frames = frames
	preview.position = Vector2(320, 180)
	preview.scale = Vector2.ONE * 0.4
	add_child(preview)
	for clip in frames.get_animation_names():
		var expected := frames.get_frame_count(clip)
		var samples: Dictionary = {}
		var regions: Dictionary = {}
		preview.stop()
		preview.play(clip)
		for tick in 200:
			var frame := preview.frame
			samples[frame] = true
			var texture := frames.get_frame_texture(clip, frame) as AtlasTexture
			assert(texture != null and texture.get_size() == Vector2(544, 264))
			assert(Rect2(Vector2.ZERO, texture.atlas.get_size()).encloses(texture.region))
			regions[texture.region] = true
			if samples.size() == expected:
				break
			await get_tree().process_frame
		assert(samples.size() == expected, clip)
		if clip in [&"walk", &"run"]:
			assert(regions.size() == expected and expected == (12 if clip == &"walk" else 16))
	preview.queue_free()
	print("PASS Godot: reproduced every frame of %d Rael clips" % frames.get_animation_names().size())


func _check_character_selection() -> void:
	var screen := preload("res://scripts/character_select.gd").new()
	add_child(screen)
	await get_tree().process_frame
	var cael := screen.find_child("SelectKael", true, false)
	var rael := screen.find_child("SelectKnight", true, false)
	assert(cael.get_parent().get_index() < rael.get_parent().get_index())
	var bodies := screen.find_children("*", "AnimatedSprite2D", true, false)
	assert(bodies.size() == 2)
	assert(screen.find_children("*", "TextureRect", true, false).is_empty())
	await _capture("rael-selection")
	screen.queue_free()


func _check_rael_gaits(level: Node2D) -> void:
	var actor = level.player
	var touch := level.get_node_or_null("GameUI/TouchLayer/TouchControls")
	for clip in [&"walk", &"run"]:
		actor.position = level.start_pos - Vector2(0, 2)
		actor.velocity = Vector2.ZERO
		if touch:
			var distance := 27.0 if clip == &"walk" else 50.0
			var at: Vector2 = touch.center() + Vector2(distance * touch._unit, 0)
			assert(touch._pointer_button(72, at, true))
		else:
			_key(KEY_SHIFT, clip == &"run")
			_key(KEY_D, true)
		await _until(func(): return actor.sprite.animation == clip, "Rael gait")
		var start_phase: float = actor._gait_phase
		var distance_travelled := 0.0
		for tick in 10:
			await get_tree().physics_frame
			distance_travelled += absf(actor.get_position_delta().x)
		var stride: float = actor.RAEL_WALK_STRIDE if clip == &"walk" else actor.RAEL_RUN_STRIDE
		assert(distance_travelled > 0 and is_equal_approx(actor._gait_phase, fposmod(start_phase + distance_travelled / stride, 1.0)))
		await _capture("rael-" + String(clip))
		if touch:
			touch._pointer_button(72, touch.center(), false)
		else:
			_key(KEY_D, false)
			_key(KEY_SHIFT, false)
		await _until(func(): return actor.sprite.animation == &"idle", "Rael stops")
	actor.position = level.start_pos - Vector2(0, 2)
	actor.velocity = Vector2.ZERO
	print("PASS Rael walk and run advance by physical distance")


func _check_rael_recharge(level: Node2D) -> void:
	var actor = level.player
	var touch := level.get_node_or_null("GameUI/TouchLayer/TouchControls")
	await _until(func(): return actor.is_on_floor(), "Rael grounded")
	actor.skill_energy.energy = 20.0
	var at := Vector2.ZERO
	if touch:
		at = touch.button_pos(touch.KEYS.find("recharge_energy"))
		assert(touch._pointer_button(92, at, true))
	else:
		_key(KEY_G, true)
	await _until(func(): return actor.state == "recharge", "Rael recharge input")
	assert(actor.sprite.animation == &"recharge_entry")
	if touch:
		touch._pointer_button(92, at, false)
	else:
		_key(KEY_G, false)
	await _until(func(): return actor.sprite.animation == &"recharge_hold", "Rael recharge hold")
	assert(actor._recharge_aura.texture == actor._power_textures["recharge"])
	assert(actor.charge_light.color.r > actor.charge_light.color.b * 2.0)
	assert(not is_instance_valid(actor._flask) or not actor._flask.visible)
	if "--capture-redesign" in OS.get_cmdline_user_args():
		await _until(func(): return actor._recharge_aura.charge_progress >= 0.73, "Rael aura intensifies")
		await _capture("rael-recharge")
	await _until(func(): return actor.sprite.animation == &"recharge_release", "Rael recharge release")
	assert(is_equal_approx(actor.skill_energy.energy, 54.0))
	await _until(func(): return actor.sprite.animation == &"idle", "Rael returns to idle")
	print("PASS Rael recharge: entry, red aura, hold, exactly 34 energy and release")


func _check_campaign(character: String) -> void:
	var previous_width := 0.0
	for index in range(4):
		GameState.selected_character = character
		GameState._starting_visit = true
		var level = load(GameState.LEVEL_SCENES[index]).instantiate()
		get_tree().root.add_child(level)
		get_tree().current_scene = level
		var route = level.expansion
		var actor = level.player
		actor.invuln = 60.0
		assert(route.main_portals.size() == 3)
		_check_portal_geometry(level)
		if index == 0 and character == GameState.KNIGHT:
			await _check_pause(level)
			await _check_rael_crouch(level)
			await _check_rael_gaits(level)
			await _check_rael_recharge(level)
			await _check_rael_attacks(level)
			await _check_rael_techniques(level)
		for altar in level.exploration._altars:
			assert(altar.visual.scale == Vector2.ONE and altar.id.begins_with(str(index)))
			actor.position = altar.position - Vector2(0, 4)
			await get_tree().physics_frame
			await _until(func(): return actor.is_on_floor(), "altar support")
		await _check_crypt_portals(level)
		for phase in [-1, 0, 1]:
			var portal: Dictionary = route.main_portals[phase]
			assert(portal.marker.visible and portal.marker.visual.progression)
			actor.position = portal.marker.position - Vector2(0, 3)
			actor.velocity = Vector2.ZERO
			for frame in 4:
				await get_tree().physics_frame
			assert(not GameState.transitioning and route.current == phase)
			assert(not portal.available.call())
			await _until(func(): return actor.is_on_floor(), "progression portal support")
			assert(level.exploration.portal_touches_actor(portal.marker))
			var capture_portal: bool = ((index == 0 and phase == 0) or index == 1) \
				and "--capture-redesign" in OS.get_cmdline_user_args()
			var capture_name := "portal" if index == 0 else "village-portal-%d" % (phase + 2)
			if capture_portal:
				actor.position = portal.marker.position - Vector2(88, 3)
				actor.camera.reset_smoothing()
				actor.camera.force_update_scroll()
				await _capture(capture_name + "-locked")
			level.remaining[phase] = 0
			if capture_portal:
				await get_tree().create_timer(0.6).timeout
				await _capture(capture_name + "-active")
			actor.position = portal.marker.position - Vector2(48, 3)
			actor.velocity = Vector2.ZERO
			Input.action_press("move_right")
			if phase < 1:
				await _until(func(): return route.current == phase + 1 and not GameState.transitioning, "automatic phase portal")
				Input.action_release("move_right")
				assert(GameState.checkpoint_section == phase + 1)
				if phase == -1:
					await _check_optional(level)
			else:
				await _until(func(): return level.boss.active and not GameState.transitioning, "automatic guardian portal")
				Input.action_release("move_right")
		var hud = level.get_node("GameUI")._shared_hud
		assert(hud._boss_final and hud.boss_portrait.visible and hud.boss_portrait.texture != null)
		assert(hud._boss_health.y == level.boss.max_hp and hud._boss_energy.y == level.boss.profile.energy)
		var width: float = hud._boss_health_width(hud._safe.size.x / hud._unit)
		assert(width > previous_width and hud._boss_health_width(640) == width)
		assert(640 - hud.BOSS_FRAME_INSET - width >= hud.HERO_METER_EDGE + hud.METER_GAP)
		previous_width = width
		assert(hud.boss_portrait.position.x > hud.size.x / 2.0)
		await _until(func(): return level.boss.state != level.boss.State.INTRO, "guardian introduction")
		level.boss.take_damage(23.0, actor.global_position)
		assert(hud._boss_health.x < hud._boss_health.y)
		assert(hud._boss_fill_health > hud._boss_health.x)
		await _until(func(): return is_equal_approx(hud._boss_fill_health, hud._boss_health.x), "eased boss health fill")
		assert(is_equal_approx(hud._boss_health_width(640), width))
		print("PASS boss %.0f HP: frame %.0f, eased fill, unchanged width" % [hud._boss_health.y, width])
		var boss = level.boss
		var old_energy: float = boss.energy
		boss.phase = boss.profile.phases.size() - 1
		boss._phase_opening = true
		boss._pattern = 0
		actor.position = boss.position + Vector2(180, 0)
		boss._choose_attack()
		assert(boss.energy < old_energy and is_equal_approx(hud._boss_energy.x, boss.energy))
		await _capture("boss-%d" % index)
		boss.take_damage(100000.0, actor.global_position)
		await _until(func(): return not level._boss_ready, "guardian defeat")
		assert(GameState.encounter == GameState.Encounter.DEFEATED)
		GameState.hide_boss()
		assert(not hud._boss_final and not hud.boss_portrait.visible)
		print("PASS circle %d: altars, automatic and optional portals, guardian HUD, damage and energy" % (index + 1))
		get_tree().current_scene = self
		level.queue_free()
		await get_tree().process_frame


func _check_portal_geometry(level: Node2D) -> void:
	var surfaces: Array[Rect2] = []
	for body in level.find_children("*", "StaticBody2D", true, false):
		if not body.has_meta("audio_surface") or body.collision_layer != 1:
			continue
		for child in body.get_children():
			var collider := child as CollisionShape2D
			if collider == null or collider.disabled or not collider.shape is RectangleShape2D:
				continue
			var size: Vector2 = collider.shape.size
			surfaces.append(Rect2(collider.global_position - size * 0.5, size))
	var markers := get_tree().get_nodes_in_group("world_portals")
	assert(markers.size() == 10)
	for marker: Node2D in markers:
		var frame := marker.global_transform * PORTAL_ART.PORTAL_FRAME
		var supported := false
		for surface in surfaces:
			assert(not frame.grow(-0.01).intersects(surface), "portal at %s intersects %s" % [marker.position, surface])
			if is_equal_approx(frame.end.y, surface.position.y) and frame.position.x >= surface.position.x and frame.end.x <= surface.end.x:
				supported = true
		assert(supported, "unsupported portal at %s" % marker.position)
		assert(not marker.z_as_relative and marker.visual.scale == Vector2.ONE)
		assert(marker.z_index < level.player.z_index, "portal at %s covers the player" % marker.position)
		assert(marker.z_index < 0, "portal at %s covers combat visuals at the default depth" % marker.position)
		for enemy: Node2D in get_tree().get_nodes_in_group("enemies"):
			assert(marker.z_index < enemy.z_index, "portal at %s covers an enemy" % marker.position)
	for portal in level.expansion.main_portals.values():
		var collider: CollisionShape2D = portal.area.get_child(0)
		var aperture: Rect2 = portal.marker.global_transform * PORTAL_ART.PORTAL_APERTURE
		assert(collider.global_position.is_equal_approx(aperture.get_center()) and collider.shape.size == aperture.size)
	if not level._arena_gate:
		assert(level.exit_portal == level.expansion.main_portals[-1].marker)


func _check_crypt_portals(level: Node2D) -> void:
	var exploration: Node2D = level.exploration
	var actor: CharacterBody2D = level.player
	var back: Node2D
	for target in exploration._targets:
		if target.prompt == "Regresar a la entrada":
			back = target.node
			break
	assert(is_instance_valid(back))
	assert(not exploration._shortcut.visible and not exploration._inner_exit.visible)
	if exploration._spec.access != "veiled":
		assert(not exploration._entrance_node.visible)
		if exploration._spec.access == "lever":
			await _use_exploration_target(level, "Accionar la palanca")
		else:
			for prop in exploration.get_children():
				if prop is AnimatableBody2D and prop.get("id") == exploration._id("entrance"):
					prop.take_damage(100, actor.position)
					break
	assert(exploration._entrance_node.visible)
	actor.position = exploration._entrance_node.position + Vector2(0, 30)
	assert(not exploration.portal_touches_actor(exploration._entrance_node))
	for portal in [exploration._entrance_node, back, exploration._shortcut, exploration._inner_exit]:
		if portal == back:
			await _use_exploration_target(level, "Bajar puente y levantar reja")
			assert(exploration._shortcut.visible and exploration._inner_exit.visible)
		actor.position = portal.position - Vector2(0, 2)
		actor.velocity = Vector2.ZERO
		await _until(func(): return actor.is_on_floor() and exploration._target.get("node") == portal, "crypt portal on foot")
		if level.level_index == 1 and portal == exploration._entrance_node:
			actor.camera.reset_smoothing()
			actor.camera.force_update_scroll()
			await _capture("village-crypt-portal")
		var was_underground: bool = exploration.underground
		_interact(level)
		await _until(func(): return exploration.underground != was_underground and not GameState.transitioning, "crypt portal travel")


func _use_exploration_target(level: Node2D, prompt: String) -> void:
	var exploration: Node2D = level.exploration
	for target in exploration._targets:
		if target.prompt == prompt:
			level.player.position = target.node.position - Vector2(0, 2)
			level.player.velocity = Vector2.ZERO
			await _until(func(): return exploration._target.get("node") == target.node, prompt)
			_interact(level)
			await get_tree().physics_frame
			return
	assert(false, prompt)


func _check_pause(level: Node2D) -> void:
	var hud := level.get_node("GameUI")
	var touch := hud.get_node_or_null("TouchLayer/TouchControls")
	if touch:
		var at: Vector2 = touch.button_pos(touch.PAUSE_BUTTON)
		assert(touch._pointer_button(64, at, true))
		await get_tree().process_frame
	else:
		_key(KEY_ESCAPE, true)
		_key(KEY_ESCAPE, false)
	await _until(func(): return hud.pause_panel.visible and get_tree().paused, "pause open")
	var panel: Control = hud.pause_panel._content
	var units := panel.scale
	var bounds := Rect2(panel.position, panel.size * units)
	assert(Rect2(Vector2.ZERO, hud.ui.size).encloses(bounds))
	var buttons: Array[Button] = hud.pause_panel.buttons
	assert(buttons.size() == 4 and buttons[0].has_focus())
	assert(buttons.all(func(button): return button.get_theme_stylebox("normal") == buttons[0].get_theme_stylebox("normal")))
	await _capture("pause-" + ("touch" if touch else "desktop"))
	await _activate_button(buttons[1], touch != null)
	await _until(func(): return GameState.modal_active() and not hud.pause_panel.visible, "Inferno map opens")
	await _activate_button(GameState._map.find_child("CloseInfernoMap", true, false), touch != null)
	await _until(func(): return not GameState.modal_active() and hud.pause_panel.visible, "Inferno map closes")
	assert(buttons[1].has_focus())
	await _activate_button(buttons[2], touch != null)
	await _until(func(): return hud.options_panel.visible, "pause options open")
	await _activate_button(hud.options_back, touch != null)
	await _until(func(): return hud.pause_panel.visible and not hud.options_panel.visible, "back from options")
	await _activate_button(buttons[0], touch != null)
	await _until(func(): return not hud.pause_panel.visible and not get_tree().paused, "resume")
	if touch:
		await _until(func(): return touch.is_visible_in_tree() and touch._can_interact(), "touch controls return")
	print("PASS pause: safe bounds, shared button art, map, options and resume")


func _activate_button(button: Button, mobile: bool) -> void:
	if mobile:
		var point := button.get_global_transform_with_canvas() * (button.size * 0.5)
		for down in [true, false]:
			var event := InputEventScreenTouch.new()
			event.index = 2
			event.position = get_viewport().get_screen_transform() * point
			event.pressed = down
			Input.parse_input_event(event)
			await get_tree().process_frame
		return
	button.grab_focus()
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.physical_keycode = KEY_ENTER
		event.pressed = down
		Input.parse_input_event(event)


func _check_pause_exit() -> void:
	GameState._starting_visit = true
	var scene := load(GameState.LEVEL_SCENES[0]) as PackedScene
	var level := scene.instantiate()
	get_tree().root.add_child(level)
	get_tree().current_scene = level
	var hud := level.get_node("GameUI")
	hud._pause()
	await _activate_button(hud.pause_panel.buttons[3], SCREEN.mobile_hud())
	await _until(func(): return (is_instance_valid(get_tree().current_scene)
		and get_tree().current_scene.scene_file_path.ends_with("MainMenu.tscn")
		and not GameState.transitioning), "pause to main menu")
	assert(not get_tree().paused)
	var main_menu := get_tree().current_scene
	get_tree().current_scene = self
	main_menu.queue_free()
	await get_tree().process_frame
	print("PASS pause: main menu")


func _check_rael_crouch(level: Node2D) -> void:
	var actor = level.player
	var touch := level.get_node_or_null("GameUI/TouchLayer/TouchControls")
	await _until(func(): return actor.is_on_floor(), "Rael crouches on floor")
	var at := Vector2.ZERO
	if touch:
		at = touch.button_pos(touch.KEYS.find("crouch"))
		assert(touch._pointer_button(65, at, true))
	else:
		_key(KEY_S, true)
	await _until(func(): return actor.crouching and actor.sprite.animation == &"crouch" and actor.sprite.frame == 2,
		"Rael reaches drawn crouch pose")
	assert(actor.sprite.rotation == 0.0 and actor.sprite.scale == Vector2.ONE * 0.4)
	assert(is_equal_approx(actor.sprite.position.y, actor.SPRITE_BASE_Y))
	await _capture("rael-crouch")
	if touch:
		touch._pointer_button(65, at, false)
	else:
		_key(KEY_S, false)
	await _until(func(): return not actor.crouching and actor.sprite.animation == &"crouch_release", "Rael rises")
	await _until(func(): return actor.sprite.animation == &"idle", "Rael crouch returns to idle")
	print("PASS Rael crouch: original crouch frames, stable anchor and release")


func _check_rael_attacks(level: Node2D) -> void:
	var actor = level.player
	var touch := level.get_node_or_null("GameUI/TouchLayer/TouchControls")
	for index in 2:
		var action := "attack" if index == 0 else "charge_attack"
		var key := KEY_J if index == 0 else KEY_L
		var at := Vector2.ZERO
		if touch:
			at = touch.button_pos(touch.KEYS.find(action))
			assert(touch._pointer_button(93, at, true))
		else:
			_key(key, true)
		var startup := "attack" if index == 0 else "charge"
		await _until(func(): return actor.state == startup, "Rael attack input")
		if index == 1:
			assert(actor.charge_light.color.r > actor.charge_light.color.b)
			await get_tree().create_timer(0.55).timeout
		if touch:
			touch._pointer_button(93, at, false)
		else:
			_key(key, false)
		var clip := &"attack_strike" if index == 0 else &"charged_strike"
		await _until(func(): return actor.sprite.animation == clip and actor.attack_phase == "active", "Rael blade contact")
		await _until(func(): return actor.state == "normal" and actor.attack_cooldown <= 0.0, "Rael attack recovery")
	print("PASS Rael J/L: basic and charged blade contact and recovery")


func _check_rael_techniques(level: Node2D) -> void:
	var actor = level.player
	var keys := [KEY_Z, KEY_B, KEY_N]
	var clips := [&"spectral_strike", &"abyss_strike", &"storm_finisher"]
	var hits := [1, 1, 4]
	var hud := level.get_node("GameUI")
	var touch := hud.get_node_or_null("TouchLayer/TouchControls")
	await _until(func(): return actor.is_on_floor(), "Rael lands before techniques")
	for slot in keys.size():
		var at := Vector2.ZERO
		actor.skill_energy.energy = GameState.SKILLS.max_energy
		if touch:
			at = touch.button_pos(touch.KEYS.find(GameState.SKILLS.ACTIONS[slot]))
			assert(touch._pointer_button(91, at, true))
		else:
			_key(keys[slot], true)
		await _until(func(): return actor.state == "special", "Rael technique input")
		if touch:
			touch._pointer_button(91, at, false)
		else:
			_key(keys[slot], false)
		assert(actor.skill_energy.energy < GameState.SKILLS.max_energy)
		await _until(func(): return actor.sprite.animation == clips[slot] and actor._special_hit == hits[slot],
			"Rael contact frames and hit count")
		assert(actor._special.color.r > actor._special.color.b)
		await _capture("rael-technique-%d" % slot)
		await _until(func(): return actor.state == "normal" and actor.attack_cooldown <= 0, "Rael technique recovery")
	print("PASS Rael Z/B/N: energy, contact frames, hit count and recovery")


func _check_optional(level: Node2D) -> void:
	var route = level.expansion
	var actor = level.player
	var entrance: Dictionary
	var exit: Dictionary
	var exterior: Dictionary
	for target in level.exploration._targets:
		if target.prompt.begins_with("Descender a "):
			entrance = target
		elif target.prompt == "Regresar al sendero":
			exterior = target
		elif target.prompt.begins_with("Regresar a ") and route.side_bounds.has_point(target.node.position):
			exit = target
	assert(not entrance.is_empty() and not exit.is_empty() and not exterior.is_empty())
	assert(not entrance.node.visible)
	var wall_id: String = level.exploration._id(route.zones[0].niche_tag(0) + "_wall")
	for prop in level.exploration.get_children():
		if prop is AnimatableBody2D and prop.get("id") == wall_id:
			prop.take_damage(100, prop.position)
			break
	assert(entrance.node.visible)
	actor.position = entrance.node.position - Vector2(0, 2)
	actor.velocity = Vector2.ZERO
	for frame in 4:
		await get_tree().physics_frame
	assert(not GameState.transitioning and route.current == 0)
	assert(level.exploration._target.get("node") == entrance.node)
	_interact(level)
	await _until(func(): return route.current == route.zones.size() and not GameState.transitioning, "optional entry")
	assert(GameState.checkpoint_section == 0)
	await _until(func(): return level.exploration._target.get("node") == exit.node, "optional return prompt")
	_interact(level)
	await _until(func(): return route.current == 0 and not GameState.transitioning, "optional return")
	await _use_exploration_target(level, exterior.prompt)
	await _until(func(): return route.current == -1 and not GameState.transitioning, "return to exterior")
	actor.position = route.entry - Vector2(48, 3)
	Input.action_press("move_right")
	await _until(func(): return route.current == 0 and not GameState.transitioning, "walk back into the district")
	Input.action_release("move_right")


func _interact(level: Node2D) -> void:
	var hud := level.get_node("GameUI")
	if SCREEN.mobile_hud():
		var touch := hud.get_node("TouchLayer/TouchControls")
		var at: Vector2 = touch.button_pos(touch.KEYS.find("explore_interact"))
		assert(touch._pointer_button(90, at, true))
		touch._pointer_button(90, at, false)
	else:
		_key(KEY_F, true)
		_key(KEY_F, false)


func _key(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = down
	Input.parse_input_event(event)


func _until(predicate: Callable, context: String) -> void:
	for frame in 200:
		if predicate.call():
			return
		await get_tree().physics_frame
	assert(false, context)


func _capture(stem: String) -> void:
	if "--capture-redesign" in OS.get_cmdline_user_args():
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		assert(get_viewport().get_texture().get_image().save_png("res://.godot/redesign-%s.png" % stem) == OK)
