extends Control

const MENU_IMAGE := preload("res://Assets/Menu/menu_clean.png")
const BUTTON_PLATE := preload("res://Assets/Menu/buttons/selection_plate.png")
const BUTTON_LABELS := preload("res://Assets/Menu/buttons/selection_labels.png")
const SELECTION_ENERGY := preload("res://Assets/Menu/selection_energy.gdshader")
const BUTTON_SIZE := Vector2(147, 28)
const CONFIRM_TIME := 0.24
const LABEL_REST := Color.WHITE
const LABEL_LIT := Color(1.16, 1.12, 1.07)
const CHARACTER_SELECT := "res://scripts/character_select.gd"
const SCREEN_LAYOUT := preload("res://scripts/screen_layout.gd")

const BUTTONS := [
	{"id":"play", "label":"Jugar", "name":"PlayButton"},
	{"id":"continue", "label":"Continuar", "name":"ContinueButton"},
	{"id":"options", "label":"Opciones", "name":"OptionsButton"},
	{"id":"quit", "label":"Salir", "name":"QuitButton"}
]

var _art := Control.new()

var _buttons: Array[Dictionary] = []
var _menu_buttons: Array[Button] = []
var _active := -1
var _confirming := -1
var _confirmation := 0.0
var _menu_locked := false
var _last_focus := 0

var _options_root: Control
var _options_panel: Panel
var _options_back: Button
var _options_open := false
var _character_select: Control



func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_background()
	resized.connect(_layout_art)
	_layout_art()
	_build_buttons()
	_build_options()
	call_deferred("_focus_initial")
	Sfx.play_music(0.9)
	GameState.fade_to(0.0, 0.45)


func _focus_initial() -> void:
	if _menu_locked or _menu_buttons.is_empty():
		return
	_menu_buttons[0].grab_focus()


func _layout_art() -> void:
	var safe := SCREEN_LAYOUT.safe_rect(get_viewport(), Rect2(Vector2.ZERO, size))
	var ratio := minf(safe.size.x / _art.size.x, safe.size.y / _art.size.y)
	_art.scale = Vector2.ONE * ratio
	_art.position = safe.get_center() - _art.size * ratio / 2.0
	if is_instance_valid(_options_panel):
		_options_panel.position = safe.get_center() - _options_panel.size / 2.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_layout_art.call_deferred()

func _build_background() -> void:
	_art.size = MENU_IMAGE.get_size() * (550.0 / MENU_IMAGE.get_width())
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	var image := TextureRect.new()
	image.texture = MENU_IMAGE
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	for i in _buttons.size():
		var entry := _buttons[i]
		var selected := (i == _active and not _menu_locked) or i == _confirming
		var glow: ColorRect = entry.glow
		if not selected and not glow.visible:
			continue
		entry.presence = move_toward(entry.presence, float(selected), delta * (5.0 if selected else 6.0))
		entry.elapsed += delta
		var confirmation := _confirmation if i == _confirming else 0.0
		var strength := smoothstep(0.0, 1.0, entry.presence)
		glow.visible = strength > 0.0
		var effect: ShaderMaterial = glow.material
		effect.set_shader_parameter("presence", strength)
		effect.set_shader_parameter("confirmation", confirmation)
		effect.set_shader_parameter("elapsed", entry.elapsed)
		var shimmer := strength * (0.62 + 0.16 * sin(entry.elapsed * 3.3)) + confirmation * 0.20
		entry.label.modulate = LABEL_REST.lerp(LABEL_LIT, shimmer)


func _build_buttons() -> void:
	for i in BUTTONS.size():
		var definition: Dictionary = BUTTONS[i]
		var enabled: bool = definition.id != "continue" or GameState.has_save
		var button := Button.new()
		button.name = definition.name
		button.accessibility_name = definition.label
		button.flat = true
		button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
		button.disabled = not enabled
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.pressed.connect(_on_option_pressed.bind(i))
		button.focus_entered.connect(_on_focus_entered.bind(i))
		button.focus_exited.connect(_on_focus_exited.bind(i))
		button.mouse_entered.connect(_on_mouse_entered.bind(i))
		_art.add_child(button)
		button.position = Vector2(360, [124,155,185,215][i])
		button.size = BUTTON_SIZE
		_add_button_art(button, BUTTON_PLATE)

		var effect := ShaderMaterial.new()
		effect.shader = SELECTION_ENERGY
		var glow := ColorRect.new()
		glow.material = effect
		glow.hide()
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(glow)
		glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

		var title := AtlasTexture.new()
		title.atlas = BUTTON_LABELS
		title.region = Rect2(0, i * 112, 588, 112)
		title.filter_clip = true
		var label := _add_button_art(button, title)
		_buttons.append({"button": button, "enabled": enabled, "glow": glow,
			"label": label, "presence": 0.0, "elapsed": 0.0})
		if enabled:
			_menu_buttons.append(button)

	_connect_focus_neighbors()

	if _buttons[0]["enabled"]:
		_buttons[0]["button"].grab_focus()


func _add_button_art(button: Button, texture: Texture2D) -> TextureRect:
	var art := TextureRect.new()
	art.texture = texture
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return art


func _connect_focus_neighbors() -> void:
	if _menu_buttons.size() <= 1:
		return
	for i in _menu_buttons.size():
		var current := _menu_buttons[i]
		var previous := _menu_buttons[(i - 1 + _menu_buttons.size()) % _menu_buttons.size()]
		var following := _menu_buttons[(i + 1) % _menu_buttons.size()]
		current.focus_neighbor_top = current.get_path_to(previous)
		current.focus_neighbor_bottom = current.get_path_to(following)
		current.focus_neighbor_left = current.get_path_to(previous)
		current.focus_neighbor_right = current.get_path_to(following)
		current.focus_previous = current.get_path_to(previous)
		current.focus_next = current.get_path_to(following)


func _on_mouse_entered(index: int) -> void:
	var entry := _buttons[index]
	if _menu_locked or not entry["enabled"]:
		return
	entry["button"].grab_focus()


func _on_focus_entered(index: int) -> void:
	if _menu_locked:
		return
	_active = index
	if not _buttons[index].glow.visible:
		_buttons[index].elapsed = 0.0
	Sfx.play("ui/select")


func _on_focus_exited(index: int) -> void:
	if _active == index:
		_active = -1


func _on_option_pressed(index: int) -> void:
	if _menu_locked or not _buttons[index].enabled:
		return
	_last_focus = index
	_confirming = index
	_lock_menu()
	Sfx.play("ui/confirm")
	var burst := create_tween()
	burst.tween_property(self, "_confirmation", 1.0, 0.055).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	burst.tween_property(self, "_confirmation", 0.0, CONFIRM_TIME - 0.055).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await burst.finished
	_confirming = -1

	match BUTTONS[index].id:
		"play":
			var selected := await GameState.open_map(true)
			if selected < 0:
				_unlock_menu()
				_menu_buttons[0].grab_focus()
				return
			_character_select = load(CHARACTER_SELECT).new()
			_character_select.circle_index = selected
			_character_select.back_requested.connect(_close_character_select)
			add_child(_character_select)
		"continue":
			GameState.continue_game()
		"options":
			_show_options()
		"quit":
			GameState.save_settings()
			Sfx.stop_music()
			for channel in Sfx.find_children("*", "AudioStreamPlayer", true, false):
				channel.stop()
			await GameState.fade_to(1.0, 0.12)
			get_tree().quit()


func _lock_menu() -> void:
	_menu_locked = true
	_active = -1
	for button in _menu_buttons:
		button.focus_mode = Control.FOCUS_NONE


func _unlock_menu() -> void:
	_menu_locked = false
	for button in _menu_buttons:
		button.focus_mode = Control.FOCUS_ALL


func _close_character_select() -> void:
	_character_select.queue_free()
	_character_select = null
	_unlock_menu()
	_menu_buttons[0].grab_focus()


# ---------------------------------------------------------------- options
func _build_options() -> void:
	_options_root = Control.new()
	_options_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_options_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_options_root.visible = false
	_options_root.modulate = Color(1, 1, 1, 1)
	_options_root.theme = _options_theme()
	add_child(_options_root)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.003, 0.012, 0.74)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_options_root.add_child(dim)

	_options_panel = Panel.new()
	_options_panel.position = Vector2(94, 29)
	_options_panel.size = Vector2(452, 302)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.020, 0.060, 0.97)
	panel_style.border_color = Color(0.48, 0.25, 0.82, 0.85)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(4)
	panel_style.shadow_color = Color(0.38, 0.10, 0.75, 0.25)
	panel_style.shadow_size = 16
	_options_panel.add_theme_stylebox_override("panel", panel_style)
	_options_root.add_child(_options_panel)
	_layout_art()

	var title := _label("OPCIONES", 18, Color(0.90, 0.82, 1.0))
	title.position = Vector2(20, 12)
	title.size = Vector2(412, 24)
	_options_panel.add_child(title)

	var line := ColorRect.new()
	line.color = Color(0.55, 0.30, 0.90, 0.45)
	line.position = Vector2(20, 38)
	line.size = Vector2(412, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_options_panel.add_child(line)

	preload("res://scripts/audio_options.gd").build(_options_panel, Color("#c5b8d3"))
	_add_check(_options_panel, 88, "VIBRACIÓN DE PANTALLA", GameState.screen_shake, func(v: bool) -> void:
		GameState.screen_shake = v
		GameState.save_settings()
	)
	_add_check(_options_panel, 120, "SANGRE Y DECALCADOS", GameState.blood_enabled, func(v: bool) -> void:
		GameState.blood_enabled = v
		GameState.save_settings()
	)
	if not OS.has_feature("android"):
		_add_check(_options_panel, 152, "PANTALLA COMPLETA", GameState.fullscreen, func(v: bool) -> void:
			GameState.fullscreen = v
			GameState.save_settings()
		)

	var flask_guide := UIStyle.label(GameState.POTIONS.CONTROL_GUIDE, 9, Color("#c5b8d3"), HORIZONTAL_ALIGNMENT_CENTER)
	flask_guide.position = Vector2(20, 207)
	flask_guide.size = Vector2(412, 26)
	_options_panel.add_child(flask_guide)

	_options_back = Button.new()
	_options_back.name = "OptionsBack"
	_options_back.text = "VOLVER"
	_options_back.position = Vector2(20, 246)
	_options_back.size = Vector2(412, 30)
	_options_back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_options_back.pressed.connect(_hide_options)
	_options_panel.add_child(_options_back)

	var hint := _label("ESC PARA VOLVER", 8, Color(0.52, 0.46, 0.62), HORIZONTAL_ALIGNMENT_CENTER)
	hint.position = Vector2(20, 280)
	hint.size = Vector2(412, 14)
	_options_panel.add_child(hint)


func _options_theme() -> Theme:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Cinzel", "Trajan Pro", "Georgia", "Times New Roman", "serif"])
	font.font_weight = 500

	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 10
	theme.set_color("font_color", "Label", Color(0.78, 0.75, 0.86))
	theme.set_color("font_color", "Button", Color(0.86, 0.80, 0.97))
	theme.set_color("font_hover_color", "Button", Color(1.0, 0.93, 1.0))
	theme.set_color("font_pressed_color", "Button", Color(1, 1, 1))
	theme.set_color("font_focus_color", "Button", Color(1.0, 0.93, 1.0))
	theme.set_font_size("font_size", "Button", 11)
	theme.set_color("font_color", "CheckButton", Color(0.78, 0.75, 0.86))
	theme.set_font_size("font_size", "CheckButton", 9)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		theme.set_stylebox(state, "CheckButton", StyleBoxEmpty.new())

	var normal := _stylebox(Color(0.055, 0.032, 0.085, 0.95), Color(0.38, 0.22, 0.62, 0.8), 1)
	var hover := _stylebox(Color(0.11, 0.055, 0.17, 0.98), Color(0.70, 0.42, 1.0, 0.95), 1)
	var pressed := _stylebox(Color(0.16, 0.07, 0.23, 1.0), Color(0.85, 0.60, 1.0, 1.0), 1)
	var focus := _stylebox(Color(0.08, 0.04, 0.12, 0.35), Color(0.80, 0.55, 1.0, 0.9), 2)
	theme.set_stylebox("normal", "Button", normal)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("focus", "Button", focus)
	return theme


func _stylebox(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(3)
	box.set_content_margin_all(6)
	return box


func _label(text: String, size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.03))
	label.add_theme_constant_override("outline_size", maxi(2, size / 7))
	return label


func _add_check(parent: Control, y: float, text: String, value: bool, callback: Callable) -> void:
	var check := CheckButton.new()
	check.text = text
	check.position = Vector2(275, y)
	check.button_pressed = value
	check.add_theme_font_size_override("font_size", 9)
	check.toggled.connect(callback)
	parent.add_child(check)
	check.size = Vector2(153, 22)


func _show_options() -> void:
	if _options_open:
		return
	_options_open = true
	_options_root.visible = true
	_options_root.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_options_root, "modulate:a", 1.0, 0.18)
	_options_back.grab_focus()


func _hide_options() -> void:
	if not _options_open:
		return
	Sfx.play("ui/cancel")
	_options_open = false
	var tween := create_tween()
	tween.tween_property(_options_root, "modulate:a", 0.0, 0.15)
	await tween.finished
	_options_root.visible = false
	_options_root.modulate.a = 1.0
	_unlock_menu()
	var index := _last_focus
	if index < 0 or index >= _buttons.size() or not _buttons[index]["enabled"]:
		index = 0
	_buttons[index]["button"].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _options_open and event.is_action_pressed("pause"):
		_hide_options()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- helpers
