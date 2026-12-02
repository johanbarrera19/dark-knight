extends Control

const MENU_IMAGE := preload("res://Assets/Menu/menu_clean.png")
const OPTIONS_MENU := "res://scripts/options_menu.gd"
const SELECTION_ENERGY := preload("res://Assets/Menu/selection_energy.gdshader")
const SELECTION_MASK := preload("res://Assets/Menu/gothic_buttons/selection_mask.png")
const BUTTON_SIZE := Vector2(164, 31)
const GRAPHIC_SIZE := Vector2(164, 43.63) # 654 × 174 in the reference crops.
# Bounds of the existing title and the reconstructed buttons.
const MENU_FOCUS := Rect2(343, 38, 185, 220)
const CONFIRM_TIME := 0.24
const CHARACTER_SELECT := "res://scripts/character_select.gd"
const SCREEN_LAYOUT := preload("res://scripts/screen_layout.gd")

const BUTTONS := [
	{"id": "play", "label": "Jugar", "name": "PlayButton",
		"art": preload("res://Assets/Menu/gothic_buttons/jugar.png")},
	{"id": "continue", "label": "Continuar", "name": "ContinueButton",
		"art": preload("res://Assets/Menu/gothic_buttons/continuar.png")},
	{"id": "options", "label": "Opciones", "name": "OptionsButton",
		"art": preload("res://Assets/Menu/gothic_buttons/opciones.png")},
	{"id": "quit", "label": "Salir", "name": "QuitButton",
		"art": preload("res://Assets/Menu/gothic_buttons/salir.png")},
]

var _art := Control.new()
var _edge_fill: TextureRect

var _buttons: Array[Dictionary] = []
var _menu_buttons: Array[Button] = []
var _active := -1
var _confirming := -1
var _confirmation := 0.0
var _menu_locked := false
var _last_focus := 0

var _options_root: Control
var _selection: ColorRect
var _selection_material: ShaderMaterial
var _selection_elapsed := 0.0
var _options_open := false
var _character_select: Control



func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_background()
	resized.connect(_layout_art)
	_layout_art()
	_build_buttons()
	call_deferred("_focus_initial")
	Sfx.play_music()
	GameState.fade_to(0.0, 0.45)


func _focus_initial() -> void:
	if _menu_locked or _menu_buttons.is_empty():
		return
	_menu_buttons[0].grab_focus()


func _layout_art() -> void:
	var safe := SCREEN_LAYOUT.safe_rect(get_viewport(), Rect2(Vector2.ZERO, size))
	var ratio := minf(safe.size.x / _art.size.x, safe.size.y / _art.size.y)
	var origin := safe.get_center()
	if is_instance_valid(_edge_fill):
		var cover := maxf(size.x / _art.size.x, size.y / _art.size.y)
		var fit_focus := minf(safe.size.x / MENU_FOCUS.size.x, safe.size.y / MENU_FOCUS.size.y)
		ratio = minf(cover, fit_focus)
		origin = size * 0.5
	_art.scale = Vector2.ONE * ratio
	_art.position = origin - _art.size * ratio / 2.0
	if is_instance_valid(_edge_fill) and size.x > 0.0 and size.y > 0.0:
		_art.position = _art.position.clamp(safe.position - MENU_FOCUS.position * ratio, safe.end - MENU_FOCUS.end * ratio)
		_edge_fill.visible = not Rect2(_art.position, _art.size * ratio).grow(0.01).encloses(Rect2(Vector2.ZERO, size))
		var start := _art.position / size
		var dimensions := _art.size * ratio / size
		_edge_fill.material.set_shader_parameter("art_rect", Vector4(start.x, start.y, dimensions.x, dimensions.y))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_layout_art.call_deferred()

func _build_background() -> void:
	if SCREEN_LAYOUT.mobile_hud():
		_edge_fill = TextureRect.new()
		_edge_fill.texture = MENU_IMAGE
		_edge_fill.z_index = -4
		_edge_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_edge_fill.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_edge_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var extension := ShaderMaterial.new()
		extension.shader = preload("res://Assets/Menu/menu_extension.gdshader")
		_edge_fill.material = extension
		add_child(_edge_fill)
		_edge_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.size = MENU_IMAGE.get_size() * (550.0 / MENU_IMAGE.get_width())
	# Keep every button layer below modal siblings, while preserving their internal order.
	_art.z_index = -3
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
	if not _selection.visible:
		return
	_selection_elapsed += delta
	_selection_material.set_shader_parameter("elapsed", _selection_elapsed)
	_selection_material.set_shader_parameter("presence", smoothstep(0.0, 0.19, _selection_elapsed))
	_selection_material.set_shader_parameter("confirmation", _confirmation)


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
		button.z_index = 3
		_art.add_child(button)
		button.position = Vector2(434, 139 + i * 32) - BUTTON_SIZE * 0.5
		button.size = BUTTON_SIZE

		var plate := TextureRect.new()
		plate.texture = definition.art
		plate.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.position = (BUTTON_SIZE - GRAPHIC_SIZE) * 0.5
		plate.size = GRAPHIC_SIZE
		button.add_child(plate)
		_buttons.append({"button": button, "enabled": enabled})
		if enabled:
			_menu_buttons.append(button)

	_selection_material = ShaderMaterial.new()
	_selection_material.shader = SELECTION_ENERGY
	_selection_material.set_shader_parameter("selection_mask", SELECTION_MASK)
	_selection = ColorRect.new()
	_selection.name = "CrimsonSelection"
	_selection.material = _selection_material
	_selection.size = GRAPHIC_SIZE
	_selection.z_index = 2
	_selection.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_selection.hide()
	_art.add_child(_selection)
	_connect_focus_neighbors()


func _select(index: int) -> void:
	# Keep neighboring engravings above the halo where the finials overlap.
	for i in _buttons.size():
		_buttons[i].button.z_index = 1 if i == index else 3
	_selection_elapsed = 0.0
	_selection_material.set_shader_parameter("presence", 0.0)
	var button: Button = _buttons[index].button
	_selection.position = button.position + (BUTTON_SIZE - GRAPHIC_SIZE) * 0.5
	_selection.show()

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
	_select(index)
	Sfx.play("ui/select")


func _on_focus_exited(index: int) -> void:
	if _active == index:
		_active = -1
		_selection.hide()


func _on_option_pressed(index: int) -> void:
	if _menu_locked or not _buttons[index].enabled:
		return
	_last_focus = index
	if _active != index:
		_select(index)
	_confirming = index
	_lock_menu()
	Sfx.play("ui/confirm")
	var burst := create_tween()
	burst.tween_property(self, "_confirmation", 1.0, 0.055).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	burst.tween_property(self, "_confirmation", 0.0, CONFIRM_TIME - 0.055).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await burst.finished
	_selection.hide()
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
	Sfx.play_music()
	_character_select.queue_free()
	_character_select = null
	_unlock_menu()
	_menu_buttons[0].grab_focus()


# ---------------------------------------------------------------- options
func _build_options() -> void:
	var options: Control = load(OPTIONS_MENU).new()
	_options_root = options
	options.show_keyboard_hint = true
	options.hide()
	add_child(options)
	options.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	options.back_button.pressed.connect(_hide_options)

func _show_options() -> void:
	if _options_open:
		return
	if _options_root == null:
		_build_options()
	_options_open = true
	_options_root.visible = true
	_options_root.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_options_root, "modulate:a", 1.0, 0.18)
	_options_root.focus_back()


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
	if _options_open and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		_hide_options()
		get_viewport().set_input_as_handled()
