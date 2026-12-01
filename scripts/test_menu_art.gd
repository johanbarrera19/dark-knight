extends Node


func _ready() -> void:
	var original_has_save := GameState.has_save
	GameState.has_save = true
	var menu = preload("res://Scenes/UI/MainMenu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	var reference_plate: Texture2D = menu._buttons[0].button.get_child(0).texture
	var reference_shader: Shader = menu._buttons[0].glow.material.shader
	for viewport_size in [Vector2(640,360), Vector2(800,600), Vector2(1280,540), Vector2(1440,648)]:
		menu.size = viewport_size
		menu._layout_art()
		assert(menu._buttons.size() == 4)
		for i in menu._buttons.size():
			var item: Dictionary = menu._buttons[i]
			var button: Button = item.button
			assert(button.get_child(0).texture == reference_plate)
			assert(item.glow.material.shader == reference_shader)
			assert(item.label.texture.region.position.y == i * 112)
			assert(item.glow.size == button.size and button.size == Vector2(147, 28))
			assert(item.glow.mouse_filter == Control.MOUSE_FILTER_IGNORE)
			var center := button.position + button.size / 2
			var actual := button.get_global_rect().get_center()
			assert(actual.distance_to(menu._art.get_global_transform() * center) < 0.01)
			if i > 0:
				assert(not button.get_global_rect().intersects(menu._buttons[i - 1].button.get_global_rect()))
		assert(menu._art.position.x >= -0.01 and menu._art.position.y >= -0.01)
		var fitted: Vector2 = menu._art.size * menu._art.scale
		assert(menu._art.position.x + fitted.x <= viewport_size.x + 0.01)
		assert(menu._art.position.y + fitted.y <= viewport_size.y + 0.01)
		assert(is_equal_approx(fitted.aspect(), menu.MENU_IMAGE.get_size().aspect()))
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in menu._buttons.size():
		menu._buttons[i].button.grab_focus()
		await get_tree().create_timer(0.24).timeout
		for j in menu._buttons.size():
			assert(menu._buttons[j].glow.visible == (i == j))
			assert(is_equal_approx(menu._buttons[j].presence, float(i == j)))

	menu._buttons[2].button.grab_focus()
	if "--capture-menu" in OS.get_cmdline_user_args():
		var viewport := get_viewport()
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		assert(viewport.get_texture().get_image().save_png("res://.godot/dk-menu-focus.png") == OK)
		await get_tree().create_timer(0.24).timeout
		await RenderingServer.frame_post_draw
		assert(viewport.get_texture().get_image().save_png("res://.godot/dk-menu-motion.png") == OK)

	menu._buttons[2].button.pressed.emit()
	assert(menu._menu_locked and not menu._options_open and menu._confirming == 2)
	await get_tree().create_timer(0.085).timeout
	assert(menu._confirmation > 0.0)
	await get_tree().create_timer(0.25).timeout
	assert(menu._options_open and menu._confirming == -1)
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
	assert(without_save._buttons[1].button.get_child(0).texture == reference_plate)
	GameState.has_save = original_has_save
	without_save.queue_free()
	Sfx.stop_music()
	for channel in Sfx.find_children("*", "AudioStreamPlayer", true, false):
		channel.stop()
	await get_tree().process_frame
	print("PASS shared menu art, four focus states, confirmation, four aspect ratios, map and options")
	get_tree().quit()
