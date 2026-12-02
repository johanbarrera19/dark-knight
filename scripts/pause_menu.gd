extends Control
## Owns only the pause presentation. GameUI handles pause and navigation.

const SCREEN := preload("res://scripts/screen_layout.gd")
const MOBILE := preload("res://scripts/mobile_layout.gd")
const FONT := preload("res://Assets/ui/inferno/GrenzeGotisch.ttf")
const ART := "res://Assets/ui/pause/"
const BUTTON_ART := preload("res://Assets/ui/pause/button.png")
const SELECTED_ART := preload("res://Assets/ui/pause/selected.png")
const SIZE := Vector2(416, 394)
const GOLD := Color("#f4d6a2")
const ITEMS := ["REANUDAR", "MAPA DEL INFIERNO", "OPCIONES", "MENÚ PRINCIPAL"]
const KEY_GUIDE := [
	[["recharge_energy"], "Recargar energía"], [["heal"], "Poción de vida"],
	[["explore_interact"], "Leer / interactuar"], [["jump"], "Saltar"],
	[["skill_one", "skill_two", "skill_three"], "Poderes"], [["attack", "charge_attack"], "Ataque y carga"],
	[["potion_next", "potion_use"], "Elegir / usar poción"], [["block", "dash"], "Guardia y esquiva"],
]
const TOUCH_GUIDE := [
	[["joystick"], "Mover / correr"], [["jump"], "Saltar"],
	[["explore_interact"], "Leer / interactuar"], [["attack", "charge_attack"], "Ataque y carga"],
	[["skills"], "Poderes"], [["recharge_energy"], "Recargar energía"],
	[["potion_use", "heal"], "Pociones"], [["block", "dash"], "Guardia y esquiva"],
]

var buttons: Array[Button] = []
var _content: Control
var _art: Dictionary = {}
var _guide_items: Array[Node] = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.name = "WorldDim"
	dim.color = Color(0.012, 0.006, 0.015, 0.76)
	dim.mouse_filter = MOUSE_FILTER_STOP
	add_child(dim)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_content = Control.new()
	_content.name = "PauseArtwork"
	_content.mouse_filter = MOUSE_FILTER_IGNORE
	_content.size = SIZE
	add_child(_content)
	for key in ["backing", "frame", "banner", "statue", "candles", "crown"]:
		_art[key] = load(ART + key + ".png") as Texture2D
	_build_decoration()
	_build_buttons()
	_build_guide()
	GameState.controller.presentation_changed.connect(_build_guide)
	resized.connect(_fit)
	_fit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_fit.call_deferred()


func _fit() -> void:
	var safe := SCREEN.safe_rect(get_viewport(), Rect2(Vector2.ZERO, size)).grow(-6.0)
	var ratio := maxf(0.01, minf(safe.size.x / SIZE.x, safe.size.y / SIZE.y))
	_content.scale = Vector2.ONE * ratio
	_content.position = safe.get_center() - SIZE * ratio * 0.5


func _build_decoration() -> void:
	_picture("backing", Rect2(74, 87, 268, 248))
	_picture("frame", Rect2(24, 24, 368, 368))
	_picture("banner", Rect2(50, 78, 42, 152))
	_picture("banner", Rect2(324, 78, 42, 152), true)
	_picture("statue", Rect2(27, 151, 62, 174), true)
	_picture("statue", Rect2(327, 151, 62, 174))
	_picture("candles", Rect2(26, 289, 60, 58))
	_picture("candles", Rect2(330, 289, 60, 58), true)
	_picture("crown", Rect2(147, 1, 122, 73))
	var title := _label("PAUSA", Rect2(91, 62, 234, 42), 36, HORIZONTAL_ALIGNMENT_CENTER)
	title.name = "PauseTitle"


func _build_buttons() -> void:
	var ordinary := button_style(BUTTON_ART)
	var selected := button_style(SELECTED_ART)
	for index in ITEMS.size():
		var button := Button.new()
		button.text = ITEMS[index]
		button.name = ["PauseResume", "PauseInfernoMap", "PauseOptions", "PauseMainMenu"][index]
		button.position = Vector2(96, 116 + index * 35)
		style_button(button, ordinary, selected)
		_content.add_child(button)
		button.size = Vector2(224, 31)
		if index > 0:
			var icon := TextureRect.new()
			icon.texture = load(ART + ["icon-map", "icon-options", "icon-menu"][index - 1] + ".png")
			icon.mouse_filter = MOUSE_FILTER_IGNORE
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			button.add_child(icon)
			icon.position = Vector2(8, 5)
			icon.size = Vector2(20, 21)
		button.mouse_entered.connect(func():
			if button.is_visible_in_tree():
				button.grab_focus())
		buttons.append(button)
	for index in buttons.size():
		var button := buttons[index]
		button.focus_neighbor_top = button.get_path_to(buttons[posmod(index - 1, buttons.size())])
		button.focus_neighbor_bottom = button.get_path_to(buttons[(index + 1) % buttons.size()])


func _build_guide() -> void:
	for item in _guide_items:
		_content.remove_child(item)
		item.queue_free()
	var first := _content.get_child_count()
	var divider := TextureRect.new()
	divider.texture = preload("res://Assets/ui/mobile/divider.png")
	divider.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	divider.mouse_filter = MOUSE_FILTER_IGNORE
	divider.position = Vector2(77, 253)
	divider.size = Vector2(262, 11)
	_content.add_child(divider)
	var pad := GameState.controller.active_device >= 0
	var mobile := SCREEN.mobile_hud() and not pad
	var guide := TOUCH_GUIDE if mobile else KEY_GUIDE
	if pad:
		guide = [
			[["recharge_energy"], "Recargar energía"], [["jump"], "Saltar"],
			[["explore_interact"], "Interactuar"], [["attack", "charge_attack"], "Ataque y carga"],
			[["skill_one", "skill_two", "skill_three"], "Poderes"], [["block", "dash"], "Guardia y esquiva"],
			[["heal", "potion_energy", "potion_ward"], "Pociones"], [["inventory"], "Inventario"],
		]
	for index in guide.size():
		var position_ := Vector2(79 + (index % 2) * 133, 264 + floori(index / 2.0) * 15.5)
		var keys: Array = guide[index][0]
		var width := _touch_keys(keys, position_) if mobile else _key_chips(keys, position_, pad)
		_label(guide[index][1], Rect2(position_ + Vector2(width + 6, -3), Vector2(126 - width, 20)),
			11, HORIZONTAL_ALIGNMENT_LEFT)
	_guide_items.assign(_content.get_children().slice(first))


func _key_chips(actions: Array, at: Vector2, pad: bool) -> float:
	var labels := PackedStringArray()
	for action: String in actions:
		if pad:
			labels.append(GameState.controller.hint(action))
			continue
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
				labels.append("Espacio" if key == KEY_SPACE else OS.get_keycode_string(key))
				break
	var value := " / ".join(labels)
	var width := maxf(16.0, ceilf(FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x) + 13.0)
	var chip := Panel.new()
	chip.mouse_filter = MOUSE_FILTER_IGNORE
	chip.position = at
	chip.size = Vector2(width, 14)
	chip.add_theme_stylebox_override("panel", UIStyle.box(Color("#190e12"), Color("#a17a4d"), 1, 3))
	_content.add_child(chip)
	_label(value, Rect2(at + Vector2(0, -3), Vector2(width, 20)), 10, HORIZONTAL_ALIGNMENT_CENTER)
	return width


func _touch_keys(ids: Array, at: Vector2) -> float:
	if ids == ["skills"]:
		ids = GameState.skill_slots().filter(func(id): return not String(id).is_empty())
	for index in ids.size():
		var glyph := TextureRect.new()
		glyph.texture = MOBILE.glyph(ids[index], GameState.selected_character == GameState.KNIGHT)
		glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glyph.mouse_filter = MOUSE_FILTER_IGNORE
		glyph.position = at + Vector2(index * 15, 0)
		glyph.size = Vector2(14, 14)
		_content.add_child(glyph)
	return ids.size() * 15.0


func _label(value: String, area: Rect2, font_size: int, align: HorizontalAlignment) -> Label:
	var display := Label.new()
	display.text = value
	display.horizontal_alignment = align
	display.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	display.mouse_filter = MOUSE_FILTER_IGNORE
	display.add_theme_font_override("font", FONT)
	display.add_theme_font_size_override("font_size", font_size)
	display.add_theme_color_override("font_color", GOLD)
	display.add_theme_color_override("font_outline_color", Color("#160c10"))
	display.add_theme_constant_override("outline_size", 1 if font_size < 15 else 3)
	display.clip_text = true
	_content.add_child(display)
	display.position = area.position
	display.size = area.size
	return display


func _picture(key: String, area: Rect2, flip := false) -> void:
	var element := TextureRect.new()
	element.name = key.capitalize()
	element.texture = _art[key]
	element.mouse_filter = MOUSE_FILTER_IGNORE
	element.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	element.flip_h = flip
	element.position = area.position
	element.size = area.size
	_content.add_child(element)


static func button_style(texture: Texture2D) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.set_content_margin_all(0.0)
	return style


static func style_button(button: Button, ordinary: StyleBoxTexture, selected: StyleBoxTexture) -> void:
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 19)
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, ordinary)
	button.add_theme_stylebox_override("focus", selected)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, GOLD)
	button.add_theme_color_override("font_outline_color", Color("#180d12"))
	button.add_theme_constant_override("outline_size", 2)
