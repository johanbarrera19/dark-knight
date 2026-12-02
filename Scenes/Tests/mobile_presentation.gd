extends Node

const MENU := preload("res://Scenes/UI/MainMenu.tscn")
const SCREEN_LAYOUT := preload("res://scripts/screen_layout.gd")


func _ready() -> void:
	call_deferred("_verify")


func _verify() -> void:
	assert(SCREEN_LAYOUT.mobile_hud())
	var capture := "--capture-mobile-ui" in OS.get_cmdline_user_args()
	var menu := MENU.instantiate()
	add_child(menu)
	await get_tree().process_frame
	assert(menu._edge_fill.get_rect().size.is_equal_approx(menu.size))
	for dimensions in [Vector2(640, 360), Vector2(840, 360), Vector2(640, 480), Vector2(1280, 360)]:
		menu.size = dimensions
		menu._layout_art()
		var bounds := Rect2(Vector2.ZERO, dimensions).grow(0.01)
		for item in menu._buttons:
			assert(bounds.encloses(item.button.get_global_rect()))
		assert(bounds.encloses(menu._art.get_global_transform() * menu.MENU_FOCUS))
		var covers_screen := Rect2(menu._art.position, menu._art.size * menu._art.scale).grow(0.01).encloses(Rect2(Vector2.ZERO, dimensions))
		assert(covers_screen or menu._edge_fill.visible)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu._layout_art()
	if capture:
		await get_tree().create_timer(0.5).timeout
	await _capture("mobile-menu", capture)
	menu.queue_free()
	await get_tree().process_frame

	GameState.handheld = true
	for hero in [GameState.KAEL, GameState.KNIGHT]:
		GameState.selected_character = hero
		GameState.skill_loadouts.erase(hero)
		var level = load(GameState.LEVEL_SCENES[0]).instantiate()
		add_child(level)
		await get_tree().physics_frame
		await get_tree().process_frame
		var hud = level.get_node("GameUI")
		var pad = hud.get_node("TouchLayer/TouchControls")
		assert(hud.ui.get_node_or_null("MobileHUD") != null)
		for screen in [Vector2(640,360), Vector2(840,360), Vector2(640,480)]:
			pad.size = screen
			pad._layout()
			_check_spacing(pad)
		pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pad._layout()
		level.exploration._set_prompt("Descansar")
		assert(level.exploration._prompt.text == "Descansar" and level.exploration._touch_caption.visible)
		level.exploration._set_prompt("")
		var slots := GameState.skill_slots()
		for id: String in slots:
			assert(pad._textures[id] != null)
		var first: String = slots[0]
		GameState.hero_energy = 0
		pad._refresh_indicators()
		assert(pad._powers[0].x == 0.0)
		GameState.hero_energy = GameState.SKILLS.max_energy
		level.player.skill_energy.cooldowns[first] = 2.0
		pad._refresh_indicators()
		assert(pad._powers[0].x == 0.0 and pad._powers[0].y == 2.0)
		level.player.skill_energy.cooldowns.erase(first)
		pad._refresh_indicators()
		assert(pad._powers[0].x == 1.0)
		var altar: Node2D = level.exploration._altars[0]
		level.player.global_position = altar.global_position + Vector2(-28, 0)
		level.player.camera.reset_smoothing()
		level.player.camera.force_update_scroll()
		await get_tree().physics_frame
		await _capture("mobile-hud-" + hero, capture)
		level.queue_free()
		await get_tree().process_frame

	for index in GameState.LEVEL_SCENES.size():
		var level = load(GameState.LEVEL_SCENES[index]).instantiate()
		add_child(level)
		await get_tree().process_frame
		await get_tree().process_frame
		var hud = level.get_node("GameUI")
		var viewport_size: Vector2 = hud.ui.size
		assert(hud.ui.get_node("ScreenVignette").size.is_equal_approx(viewport_size))
		assert(hud.damage_flash.size.is_equal_approx(viewport_size))
		for panel in [hud.pause_panel, hud.options_panel, hud.gameover_panel, hud.victory_panel]:
			assert(panel.get_child(0).size.is_equal_approx(viewport_size))
		var sky := level._art._panorama as Sprite2D
		assert((sky.global_transform * sky.get_rect()).encloses(Rect2(Vector2.ZERO, viewport_size)))
		await _capture("mobile-level-%d" % (index + 1), capture)
		level.queue_free()
		await get_tree().process_frame

	print("PASS Android menu extension, safe-area touch packing, both portraits, skilled states, interaction and continuous coverage in four levels")
	Sfx.stop_music()
	for audio: AudioStreamPlayer in Sfx.find_children("*", "AudioStreamPlayer", true, false):
		audio.stop()
	await get_tree().create_timer(0.35).timeout
	get_tree().quit()


func _check_spacing(pad: Control) -> void:
	for i in pad.KEYS.size():
		var radius: float = pad.button_radius(i)
		assert(Rect2(Vector2.ZERO, pad.size).grow(-radius).has_point(pad.button_pos(i)))
		assert(pad.button_pos(i).distance_to(pad.center()) >= radius + pad.STICK_RADIUS * pad._unit)
		for j in i:
			assert(pad.button_pos(i).distance_to(pad.button_pos(j)) >= radius + pad.button_radius(j))


func _capture(stem: String, enabled: bool) -> void:
	if enabled:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		assert(get_viewport().get_texture().get_image().save_png("res://.godot/%s.png" % stem) == OK)

