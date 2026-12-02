extends Node


func _ready() -> void:
	var original_has_save := GameState.has_save
	GameState.has_save = true
	var menu = preload("res://Scenes/UI/MainMenu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	var mobile := "--preview-mobile-hud" in OS.get_cmdline_user_args()
	var plates: Array[Texture2D] = []
	for i in menu._buttons.size():
		var plate: Texture2D = menu._buttons[i].button.get_child(0).texture
		assert(plate.get_size() == Vector2(654, 174) and plate not in plates)
		assert(plate.get_image().get_pixel(0, 0).a == 0.0)
		plates.append(plate)
	for viewport_size in [Vector2(640, 360), Vector2(800, 600), Vector2(1280, 540), Vector2(1440, 648)]:
		menu.size = viewport_size
		menu._layout_art()
		var bounds := Rect2(Vector2.ZERO, viewport_size)
		for i in menu._buttons.size():
			var button: Button = menu._buttons[i].button
			assert(bounds.grow(0.01).encloses(button.get_global_rect()))
			if i > 0:
				assert(not button.get_global_rect().intersects(menu._buttons[i - 1].button.get_global_rect()))
		var fitted: Vector2 = menu._art.size * menu._art.scale
		assert(is_equal_approx(fitted.aspect(), menu.MENU_IMAGE.get_size().aspect()))
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var selection: Control = menu._selection
	assert(selection.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	assert(menu._art.find_children("CrimsonSelection", "ColorRect", false, false).size() == 1)
	for i in menu._buttons.size():
		menu._buttons[i].button.grab_focus()
		assert(selection.visible)
		assert(selection.get_global_rect().get_center().distance_to(menu._buttons[i].button.get_global_rect().get_center()) < 0.01)
		await get_tree().create_timer(0.24).timeout
		assert(is_equal_approx(selection.material.get_shader_parameter("presence"), 1.0))

	menu._buttons[0].button.grab_focus()
	_push_key(KEY_DOWN)
	assert(menu._buttons[1].button.has_focus())
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_DOWN
	pad.pressed = true
	get_viewport().push_input(pad)
	assert(menu._buttons[2].button.has_focus())
	pad.pressed = false
	get_viewport().push_input(pad)

	var motion := InputEventMouseMotion.new()
	motion.position = menu._buttons[3].button.get_global_rect().get_center()
	get_viewport().push_input(motion, true)
	await get_tree().process_frame
	assert(menu._buttons[3].button.has_focus())
	menu._buttons[2].button.grab_focus()
	if "--capture-menu" in OS.get_cmdline_user_args():
		var viewport := get_viewport()
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		assert(viewport.get_texture().get_image().save_png("res://.godot/gothic-menu-focus.png") == OK)
		await get_tree().create_timer(0.24).timeout
		await RenderingServer.frame_post_draw
		assert(viewport.get_texture().get_image().save_png("res://.godot/gothic-menu-motion.png") == OK)

	await _activate(menu._buttons[2].button, mobile)
	assert(menu._menu_locked and not menu._options_open and menu._confirming == 2)
	assert(selection.visible)
	await get_tree().create_timer(0.34).timeout
	assert(menu._options_open and menu._confirming == -1)
	assert(not selection.visible)
	var options: Control = menu._options_root
	assert(options.back_button.has_focus())
	var volume := options.find_child("master_volume", true, false) as HSlider
	var mute := options.find_child("MuteAudio", true, false) as Button
	var old_volume := volume.value
	var old_mute := mute.button_pressed
	volume.grab_focus()
	_push_key(KEY_RIGHT if old_volume < 1.0 else KEY_LEFT)
	assert(volume.value != old_volume and volume.value == GameState.master_volume)
	volume.value = old_volume
	mute.grab_focus()
	_push_key(KEY_ENTER)
	assert(mute.button_pressed != old_mute and mute.button_pressed == GameState.audio_muted)
	_push_key(KEY_ENTER)
	assert(mute.button_pressed == old_mute)
	if "--capture-menu" in OS.get_cmdline_user_args():
		options.focus_back()
		await get_tree().create_timer(0.16).timeout
		await RenderingServer.frame_post_draw
		var platform := "touch" if "--preview-mobile-hud" in OS.get_cmdline_user_args() else "desktop"
		assert(get_viewport().get_texture().get_image().save_png("res://.godot/gothic-options-" + platform + ".png") == OK)
	await menu._hide_options()
	assert(menu._buttons[2].button.has_focus())

	menu._buttons[0].button.grab_focus()
	menu._buttons[0].button.pressed.emit()
	assert(menu._confirming == 0 and GameState._map == null)
	await get_tree().create_timer(0.32).timeout
	assert(is_instance_valid(GameState._map))
	var atlas = GameState._map
	assert(atlas._map_buttons.size() == 9)
	var sealed := atlas.find_child("Circle9", true, false) as Button
	sealed.grab_focus()
	assert(atlas._heading.text == "IX — TRAICIÓN")
	assert(atlas._status.text == "Sellado — En desarrollo")
	assert(not atlas._entry_button.visible)
	sealed.pressed.emit()
	assert(atlas.selected_index == -1)
	await GameState._map._close()
	await get_tree().process_frame
	assert(menu._buttons[0].button.has_focus())

	menu.queue_free()
	await get_tree().process_frame

	GameState.has_save = false
	var without_save = preload("res://Scenes/UI/MainMenu.tscn").instantiate()
	add_child(without_save)
	await get_tree().process_frame
	assert(without_save._buttons[1].button.disabled and without_save._menu_buttons.size() == 3)
	assert(without_save._buttons[1].button.get_child(0).texture == plates[1])
	GameState.has_save = original_has_save
	without_save.queue_free()
	Sfx.stop_music()
	for channel in Sfx.find_children("*", "AudioStreamPlayer", true, false):
		channel.stop()
	await get_tree().process_frame
	await _verify_pause_options()
	print("PASS four transparent plates, one animated selection, input, layout, volume, mute, map and options")
	get_tree().quit()


func _push_key(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		get_viewport().push_input(event)


func _verify_pause_options() -> void:
	var level := (load(GameState.LEVEL_SCENES[0]) as PackedScene).instantiate()
	add_child(level)
	var hud := level.get_node("GameUI")
	await get_tree().process_frame
	hud._pause()
	hud.pause_options_button.grab_focus()
	await _activate(get_viewport().gui_get_focus_owner(), "--preview-mobile-hud" in OS.get_cmdline_user_args())
	assert(get_tree().paused and hud.options_panel.visible and not hud.pause_panel.visible)
	var panel: Control = hud.options_panel._content
	assert(Rect2(Vector2.ZERO, hud.options_panel.size).encloses(panel.get_global_rect()))
	assert(hud.options_back.has_focus())
	if "--capture-menu" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var platform := "touch" if "--preview-mobile-hud" in OS.get_cmdline_user_args() else "desktop"
		assert(get_viewport().get_texture().get_image().save_png("res://.godot/gothic-pause-options-" + platform + ".png") == OK)
	await _activate(get_viewport().gui_get_focus_owner(), "--preview-mobile-hud" in OS.get_cmdline_user_args())
	assert(get_tree().paused and hud.pause_panel.visible and not hud.options_panel.visible)
	assert(hud.pause_options_button.has_focus())
	_push_key(KEY_ESCAPE)
	assert(not get_tree().paused and not hud.pause_panel.visible)
	level.queue_free()
	await get_tree().process_frame
	print("PASS in-game pause, shared options, return focus and resume")

func _activate(button: Button, mobile: bool) -> void:
	if not mobile:
		_push_key(KEY_ENTER)
		return
	var point := button.get_global_rect().get_center()
	for down in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = get_viewport().get_screen_transform() * point
		touch.pressed = down
		Input.parse_input_event(touch)
		await get_tree().process_frame