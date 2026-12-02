extends Control
## Shared options screen for the title and pause menus.

const PAUSE := preload("res://scripts/pause_menu.gd")
const SCREEN := preload("res://scripts/screen_layout.gd")
const AUDIO := preload("res://scripts/audio_options.gd")
const FRAME := preload("res://Assets/ui/pause/frame.png")
const BACKING := preload("res://Assets/ui/pause/backing.png")
const CROWN := preload("res://Assets/ui/pause/crown.png")
const DIVIDER := preload("res://Assets/ui/mobile/divider.png")
const SIZE := Vector2(524, 360)
const BONE := Color("#e6caa6")

var back_button: Button
var show_keyboard_hint := false
var _content: Control
var _general: Control
var _pad_panel: Control
var _pad_button: Button
var _pad_back: Button
var _capture_action := ""
var _binding_buttons: Dictionary = {}
var _device_label: Label
var _back_hint: Label
var _sensitivity: HSlider
var _deadzone: HSlider
var _sensitivity_label: Label
var _deadzone_label: Label
var _vibration: Button
var _toggles: Array[Control] = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.006, 0.015, 0.82)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	_content = Control.new()
	_content.name = "OptionsArtwork"
	_content.size = SIZE
	_content.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_content)
	_picture(BACKING, Rect2(79, 71, 366, 244))
	_picture(FRAME, Rect2(8, 19, 508, 341))
	_picture(CROWN, Rect2(201, 0, 122, 65))
	_label("OPCIONES", Rect2(146, 57, 232, 29), 29, HORIZONTAL_ALIGNMENT_CENTER)
	var fixed_count := _content.get_child_count()
	_build_controls()
	var general_items := _content.get_children().slice(fixed_count)
	_general = Control.new()
	_general.mouse_filter = MOUSE_FILTER_IGNORE
	_content.add_child(_general)
	for item in general_items:
		item.reparent(_general, false)
	_build_pad_panel()
	GameState.controller.presentation_changed.connect(_refresh_pad_panel)
	visibility_changed.connect(_options_visibility_changed)
	resized.connect(_fit)
	_fit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_fit.call_deferred()


func _fit() -> void:
	var safe := SCREEN.safe_rect(get_viewport(), Rect2(Vector2.ZERO, size)).grow(-5.0)
	var ratio := maxf(0.01, minf(safe.size.x / SIZE.x, safe.size.y / SIZE.y))
	_content.scale = Vector2.ONE * ratio
	_content.position = safe.get_center() - SIZE * ratio * 0.5


func focus_back() -> void:
	back_button.grab_focus()


func _build_controls() -> void:
	_label("AUDIO", Rect2(111, 100, 139, 17), 16, HORIZONTAL_ALIGNMENT_CENTER)
	_label("GENERAL", Rect2(274, 100, 139, 17), 16, HORIZONTAL_ALIGNMENT_CENTER)
	_picture(DIVIDER, Rect2(108, 118, 145, 6))
	_picture(DIVIDER, Rect2(271, 118, 145, 6))
	var sliders := AUDIO.build(_content, Vector2(111, 126), 139, _label)
	_add_toggle("MuteAudio", "Silenciar audio", "audio_muted")
	_add_toggle("ScreenShake", "Vibración de pantalla", "screen_shake")
	_add_toggle("Blood", "Sangre y decalcados", "blood_enabled")
	if not OS.has_feature("android"):
		_add_toggle("Fullscreen", "Pantalla completa", "fullscreen")

	_picture(DIVIDER, Rect2(107, 246, 310, 8))
	var guide: String = GameState.POTIONS.MOBILE_CONTROL_GUIDE if SCREEN.mobile_hud() else GameState.POTIONS.CONTROL_GUIDE
	var lines := guide.split("\n")
	for i in lines.size():
		_label(lines[i], Rect2(97, 252 + i * 12, 330, 13), 11, HORIZONTAL_ALIGNMENT_CENTER)

	back_button = Button.new()
	back_button.name = "OptionsBack"
	back_button.text = "VOLVER"
	PAUSE.style_button(back_button, PAUSE.button_style(PAUSE.BUTTON_ART), PAUSE.button_style(PAUSE.SELECTED_ART))
	_content.add_child(back_button)
	back_button.position = Vector2(169, 280)
	back_button.size = Vector2(186, 28)
	back_button.mouse_entered.connect(back_button.grab_focus)
	if show_keyboard_hint and not SCREEN.mobile_hud():
		_back_hint = _label("", Rect2(163, 344, 198, 15), 10, HORIZONTAL_ALIGNMENT_CENTER)

	_pad_button = _menu_button(_content, "CONTROLES", Rect2(281, 280, 124, 28))
	_pad_button.pressed.connect(_open_pad_panel)
	back_button.position.x = 119
	back_button.size.x = 124
	var order := sliders + _toggles + [back_button, _pad_button]
	for index in order.size():
		var item: Control = order[index]
		item.focus_previous = item.get_path_to(order[posmod(index - 1, order.size())])
		item.focus_next = item.get_path_to(order[(index + 1) % order.size()])
	for i in sliders.size():
		var slider := sliders[i]
		slider.focus_neighbor_top = slider.get_path_to(back_button if i == 0 else sliders[i - 1])
		slider.focus_neighbor_bottom = slider.get_path_to(back_button if i == sliders.size() - 1 else sliders[i + 1])
	for i in _toggles.size():
		var toggle := _toggles[i]
		toggle.focus_neighbor_top = toggle.get_path_to(_pad_button if i == 0 else _toggles[i - 1])
		toggle.focus_neighbor_bottom = toggle.get_path_to(_pad_button if i == _toggles.size() - 1 else _toggles[i + 1])
		toggle.focus_neighbor_left = toggle.get_path_to(sliders[i])
		toggle.focus_neighbor_right = toggle.get_path_to(toggle)
	back_button.focus_neighbor_top = back_button.get_path_to(sliders[-1])
	back_button.focus_neighbor_bottom = back_button.get_path_to(sliders[0])
	back_button.focus_neighbor_left = back_button.get_path_to(sliders[-1])
	back_button.focus_neighbor_right = back_button.get_path_to(_pad_button)
	_pad_button.focus_neighbor_left = _pad_button.get_path_to(back_button)
	_pad_button.focus_neighbor_top = _pad_button.get_path_to(_toggles[-1])
	_pad_button.focus_neighbor_bottom = _pad_button.get_path_to(_toggles[0])

	# Reparented siblings keep their relative focus paths.


func _build_pad_panel() -> void:
	_pad_panel = Control.new()
	_pad_panel.mouse_filter = MOUSE_FILTER_IGNORE
	_content.add_child(_pad_panel)
	_device_label = _pad_label("", Rect2(105, 88, 314, 18), 13)
	var actions := GameState.controller.DEFAULT_BINDINGS.keys()
	var columns: Array = [[], []]
	for i in actions.size():
		var action: String = actions[i]
		var column := int(i >= 8)
		var button := _menu_button(_pad_panel, "", Rect2(103 + column * 162, 108 + (i % 8) * 19, 157, 18))
		button.add_theme_font_size_override("font_size", 12)
		button.pressed.connect(_wait_for_button.bind(action))
		_binding_buttons[action] = button
		columns[column].append(button)
	_sensitivity_label = _pad_label("", Rect2(104, 265, 84, 14), 12)
	_sensitivity = _pad_slider("Sensibilidad", Rect2(190, 265, 67, 14), 0.5, 2.0, 0.1)
	_sensitivity.value_changed.connect(func(value: float):
		GameState.controller.sensitivity = value
		GameState.controller.save_preferences()
	)
	_deadzone_label = _pad_label("", Rect2(266, 265, 84, 14), 12)
	_deadzone = _pad_slider("Zona muerta", Rect2(352, 265, 67, 14), 0.08, 0.45, 0.01)
	_deadzone.value_changed.connect(GameState.controller.set_deadzone)
	_vibration = _menu_button(_pad_panel, "", Rect2(103, 287, 108, 22))
	_vibration.toggle_mode = true
	_vibration.toggled.connect(func(value: bool):
		GameState.controller.vibration = value
		GameState.controller.save_preferences()
	)
	var reset := _menu_button(_pad_panel, "Restablecer", Rect2(216, 287, 94, 22))
	reset.pressed.connect(GameState.controller.reset_preferences)
	_pad_back = _menu_button(_pad_panel, "Volver", Rect2(315, 287, 109, 22))
	_pad_back.pressed.connect(_close_pad_panel)
	for column in 2:
		var entries: Array = columns[column]
		var slider := _sensitivity if column == 0 else _deadzone
		var bottom := _vibration if column == 0 else _pad_back
		for i in entries.size():
			var button: Button = entries[i]
			button.focus_neighbor_top = button.get_path_to(bottom if i == 0 else entries[i - 1])
			button.focus_neighbor_bottom = button.get_path_to(slider if i == entries.size() - 1 else entries[i + 1])
			button.set_focus_neighbor(SIDE_RIGHT if column == 0 else SIDE_LEFT, button.get_path_to(columns[1 - column][i]))
		slider.focus_neighbor_top = slider.get_path_to(entries.back())
		slider.focus_neighbor_bottom = slider.get_path_to(bottom)
		bottom.focus_neighbor_top = bottom.get_path_to(slider)
		bottom.focus_neighbor_bottom = bottom.get_path_to(entries.front())
	reset.focus_neighbor_top = reset.get_path_to(_sensitivity)
	reset.focus_neighbor_bottom = reset.get_path_to(columns[0][0])
	_refresh_pad_panel()
	_pad_panel.hide()


func _menu_button(parent: Control, title: String, area: Rect2) -> Button:
	var button := Button.new()
	button.text = title
	PAUSE.style_button(button, PAUSE.button_style(PAUSE.BUTTON_ART), PAUSE.button_style(PAUSE.SELECTED_ART))
	button.add_theme_font_size_override("font_size", 14)
	parent.add_child(button)
	button.position = area.position
	button.size = area.size
	return button


func _pad_label(title: String, area: Rect2, font_size: int) -> Label:
	var label := _label(title, area, font_size, HORIZONTAL_ALIGNMENT_CENTER)
	label.reparent(_pad_panel, false)
	return label


func _pad_slider(title: String, area: Rect2, low: float, high: float, steps: float) -> HSlider:
	var slider := HSlider.new()
	AUDIO.style_slider(slider)
	slider.accessibility_name = title
	slider.min_value = low
	slider.max_value = high
	slider.step = steps
	_pad_panel.add_child(slider)
	slider.position = area.position
	slider.size = area.size
	return slider


func _open_pad_panel() -> void:
	_general.hide()
	_refresh_pad_panel()
	_pad_panel.show()
	_binding_buttons.values().front().grab_focus()


func _close_pad_panel() -> void:
	_capture_action = ""
	_pad_panel.hide()
	_general.show()
	_pad_button.grab_focus()


func _options_visibility_changed() -> void:
	if not is_visible_in_tree() and _pad_panel != null:
		_capture_action = ""
		_pad_panel.hide()
		_general.show()


func _wait_for_button(action: String) -> void:
	_capture_action = action
	_refresh_pad_panel()


func _refresh_pad_panel() -> void:
	var controller := GameState.controller
	if _back_hint:
		var back := controller.button_name(JOY_BUTTON_B) if controller.active_device >= 0 else "Esc"
		_back_hint.text = back + " para volver"
	var device := controller.display_device()
	var title := Input.get_joy_name(device) if device >= 0 else "Sin mando conectado"
	_device_label.text = title + "  ·  Stick izquierdo: mover / correr"
	var actions := _binding_buttons.keys()
	for i in actions.size():
		var action: String = actions[i]
		var button: Button = _binding_buttons[action]
		button.text = controller.ACTION_NAMES[i] + "   " + controller.hint(action)
		if action == _capture_action:
			button.text = "Pulsa el nuevo botón…"
	_sensitivity.set_value_no_signal(controller.sensitivity)
	_deadzone.set_value_no_signal(controller.deadzone)
	_sensitivity_label.text = "Sensibilidad %.1f" % controller.sensitivity
	_deadzone_label.text = "Zona muerta %d%%" % roundi(controller.deadzone * 100.0)
	_vibration.set_pressed_no_signal(controller.vibration)
	_vibration.text = "Vibración " + ("sí" if controller.vibration else "no")


func _input(event: InputEvent) -> void:
	if _pad_panel == null or not _pad_panel.is_visible_in_tree() or event.is_echo():
		return
	if not _capture_action.is_empty():
		var code := GameState.controller.capture_code(event)
		if code >= 0:
			GameState.controller.bind_button(_capture_action, code)
			_capture_action = ""
			_refresh_pad_panel()
		elif event is InputEventKey and event.is_action_pressed("ui_cancel"):
			_capture_action = ""
			_refresh_pad_panel()
		elif not (event is InputEventJoypadButton or event is InputEventJoypadMotion):
			return
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or GameState.controller.action_pressed(event, "pause"):
		_close_pad_panel()
		get_viewport().set_input_as_handled()


func _add_toggle(id: String, title: String, setting: String) -> void:
	var toggle := Button.new()
	toggle.name = id
	toggle.accessibility_name = title
	toggle.toggle_mode = true
	toggle.button_pressed = GameState.get(setting)
	toggle.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
		toggle.add_theme_stylebox_override(state, empty)
	_content.add_child(toggle)
	toggle.position = Vector2(274, 126 + 29 * _toggles.size())
	toggle.size = Vector2(139, 26)
	toggle.draw.connect(_draw_toggle.bind(toggle))
	toggle.focus_entered.connect(toggle.queue_redraw)
	toggle.focus_exited.connect(toggle.queue_redraw)
	toggle.mouse_entered.connect(toggle.queue_redraw)
	toggle.mouse_exited.connect(toggle.queue_redraw)
	toggle.toggled.connect(func(value: bool):
		GameState.set(setting, value)
		GameState.save_settings()
		Sfx.play("ui/setting")
		toggle.queue_redraw()
	)
	_label(title, Rect2(toggle.position + Vector2(3, 0), Vector2(97, 26)), 12)
	_toggles.append(toggle)


func _draw_toggle(toggle: Button) -> void:
	var active := toggle.has_focus() or toggle.is_hovered()
	var enabled := toggle.button_pressed
	var track := Rect2(101, 5, 37, 16)
	var metal := Color("#edbd7f") if active else Color("#aa8358")
	if active:
		toggle.draw_rect(Rect2(Vector2.ZERO, toggle.size), Color("#31171c"))
		toggle.draw_line(Vector2(0, 25), Vector2(138, 25), metal)
	toggle.draw_rect(track.grow(1), Color("#130b0e"))
	toggle.draw_rect(track, Color("#511521") if enabled else Color("#241a1d"))
	toggle.draw_rect(track, metal, false)
	var knob_x := 130.0 if enabled else 109.0
	AUDIO.draw_diamond(toggle, Vector2(knob_x, 13), 6,
		Color("#c52c46") if enabled else Color("#554045"), metal)
	var glyph_x := 109.0 if enabled else 130.0
	if enabled:
		toggle.draw_polyline(PackedVector2Array([Vector2(glyph_x - 3, 13),
			Vector2(glyph_x - 1, 15), Vector2(glyph_x + 3, 10)]), BONE, 1.0, true)
	else:
		toggle.draw_line(Vector2(glyph_x - 3, 13), Vector2(glyph_x + 3, 13), BONE, 1.0, true)


func _label(value: String, area: Rect2, font_size: int, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := styled_label(value, font_size, align)
	_content.add_child(label)
	label.position = area.position
	label.size = area.size
	return label


static func styled_label(value: String, font_size: int, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", PAUSE.FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", PAUSE.GOLD if font_size >= 16 else BONE)
	label.add_theme_color_override("font_outline_color", Color("#160c10"))
	label.add_theme_constant_override("outline_size", 2 if font_size >= 16 else 1)
	return label


func _picture(texture: Texture2D, area: Rect2) -> void:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	_content.add_child(picture)
	picture.position = area.position
	picture.size = area.size
