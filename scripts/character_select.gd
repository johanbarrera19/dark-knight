extends Control

var circle_index := 0

signal back_requested

const KNIGHT_FRAMES := preload("res://Assets/player_new/espada/frames.tres")
const KAEL_FRAMES := preload("res://Assets/kael/frames.tres")
const GLOW := preload("res://Assets/fx/light.png")
const SHADOW := preload("res://Assets/fx/shadow.png")
const VIOLET := Color(0.74, 0.67, 0.93)

var _starting := false


func _ready() -> void:
	Sfx.play_selection()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 10
	theme = UIStyle.make_theme()

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.027, 0.018, 0.043, 0.91)
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 13)
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	layout.grow_horizontal = Control.GROW_DIRECTION_BOTH
	layout.grow_vertical = Control.GROW_DIRECTION_BOTH

	layout.add_child(UIStyle.label("Elige tu personaje", 25, UIStyle.GOLD, HORIZONTAL_ALIGNMENT_CENTER))

	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 18)
	layout.add_child(cards)
	var cael := _add_card(cards, "Cael, la Espada del Vacío", KAEL_FRAMES, 0.90, -63.0,
		VIOLET, GameState.KAEL)
	var rael := _add_card(cards, "Rael, el Segador de Almas", KNIGHT_FRAMES, 0.71, -86.0,
		UIStyle.GOLD, GameState.KNIGHT)

	var back := UIStyle.button("Volver al menú principal", 172, 28)
	back.name = "BackButton"
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	layout.add_child(back)
	back.pressed.connect(_go_back)

	cael.focus_neighbor_right = cael.get_path_to(rael)
	rael.focus_neighbor_left = rael.get_path_to(cael)
	cael.focus_neighbor_bottom = cael.get_path_to(back)
	rael.focus_neighbor_bottom = rael.get_path_to(back)
	back.focus_neighbor_top = back.get_path_to(cael)
	cael.grab_focus()


func _add_card(parent: Control, title: String, frames: SpriteFrames,
		art_scale: float, art_offset: float, accent: Color, character: String) -> Button:
	var card := Panel.new()
	card.custom_minimum_size = Vector2(226, 232)
	var border := UIStyle.box(Color(0.049, 0.036, 0.065, 0.95), accent.darkened(0.62), 1, 4)
	var highlighted := border.duplicate() as StyleBoxFlat
	highlighted.border_color = accent
	card.add_theme_stylebox_override("panel", border)
	parent.add_child(card)

	var glow := Sprite2D.new()
	glow.texture = GLOW
	glow.position = Vector2(113, 99)
	glow.scale = Vector2(0.74, 0.68)
	glow.modulate = Color(accent, 0.26)
	card.add_child(glow)

	var shadow := Sprite2D.new()
	shadow.texture = SHADOW
	shadow.position = Vector2(113, 146)
	shadow.scale = Vector2(1.38, 0.72)
	card.add_child(shadow)

	var preview := AnimatedSprite2D.new()
	preview.sprite_frames = frames
	preview.position = Vector2(113, 146 + art_offset)
	preview.scale = Vector2.ONE * art_scale
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	card.add_child(preview)
	preview.play("idle")


	var name_label := UIStyle.label(title, 15, accent, HORIZONTAL_ALIGNMENT_CENTER)
	name_label.position = Vector2(0, 157)
	name_label.size.x = 226
	card.add_child(name_label)

	var select := UIStyle.button("Seleccionar", 178, 27)
	select.name = "SelectKael" if character == GameState.KAEL else "SelectKnight"
	select.position = Vector2(24, 189)
	card.add_child(select)
	select.focus_entered.connect(card.add_theme_stylebox_override.bind("panel", highlighted))
	select.focus_entered.connect(Sfx.play.bind("ui/select"))
	select.focus_exited.connect(card.add_theme_stylebox_override.bind("panel", border))
	select.pressed.connect(_select.bind(character))
	return select


func _select(character: String) -> void:
	if _starting or GameState.transitioning:
		return
	_starting = true
	Sfx.play("ui/confirm")
	if GameState.has_save:
		if GameState.selected_character != character:
			GameState.weapon_index = 0
		GameState.selected_character = character
		if GameState.health <= 0:
			GameState._prepare_retry()
		await GameState.play_circle(circle_index)
	else:
		GameState.new_game(character)


func _go_back() -> void:
	if _starting:
		return
	_starting = true
	hide()
	Sfx.play("ui/cancel")
	back_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()
