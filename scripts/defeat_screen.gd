extends Control

const OPTIONS := preload("res://scripts/options_menu.gd")
const PAUSE := preload("res://scripts/pause_menu.gd")
const SCREEN := preload("res://scripts/screen_layout.gd")

var retry_button: Button
var menu_button: Button
var _kills: Label
var _time: Label
var _frame: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.012, 0.006, 0.015, 0.82)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	_frame = Control.new()
	_frame.size = OPTIONS.SIZE
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_picture(OPTIONS.BACKING, Rect2(79, 71, 366, 244))
	_picture(OPTIONS.FRAME, Rect2(8, 19, 508, 341))
	_picture(OPTIONS.CROWN, Rect2(201, 0, 122, 65))

	_label("HAS CAÍDO", Rect2(133, 57, 258, 32), 29, HORIZONTAL_ALIGNMENT_CENTER)
	_label("La oscuridad te reclama.", Rect2(114, 96, 296, 22), 16, HORIZONTAL_ALIGNMENT_CENTER)
	_picture(OPTIONS.DIVIDER, Rect2(137, 126, 250, 7))
	_label("Enemigos vencidos", Rect2(132, 145, 175, 24), 15)
	_kills = _label("", Rect2(302, 145, 90, 24), 16, HORIZONTAL_ALIGNMENT_RIGHT)
	_label("Tiempo de juego", Rect2(132, 175, 175, 24), 15)
	_time = _label("", Rect2(302, 175, 90, 24), 16, HORIZONTAL_ALIGNMENT_RIGHT)
	_picture(OPTIONS.DIVIDER, Rect2(137, 204, 250, 7))
	retry_button = _button("REINTENTAR", "Retry", Rect2(141, 219, 242, 32))
	menu_button = _button("MENÚ PRINCIPAL", "MainMenu", Rect2(141, 261, 242, 32))
	retry_button.focus_neighbor_bottom = retry_button.get_path_to(menu_button)
	retry_button.focus_neighbor_top = retry_button.focus_neighbor_bottom
	menu_button.focus_neighbor_top = menu_button.get_path_to(retry_button)
	menu_button.focus_neighbor_bottom = menu_button.focus_neighbor_top
	resized.connect(_layout)
	_layout()


func show_result(kills: int, clock: String) -> void:
	_kills.text = str(kills)
	_time.text = clock
	show()
	_frame.modulate.a = 0
	var reveal := create_tween()
	reveal.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	reveal.tween_property(_frame, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE)
	retry_button.grab_focus()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_layout.call_deferred()


func _layout() -> void:
	var safe := SCREEN.safe_rect(get_viewport(), Rect2(Vector2.ZERO, size)).grow(-5.0)
	var fit := maxf(0.01, minf(safe.size.x / OPTIONS.SIZE.x, safe.size.y / OPTIONS.SIZE.y))
	_frame.scale = Vector2.ONE * fit
	_frame.position = safe.get_center() - OPTIONS.SIZE * fit * 0.5


func _picture(texture: Texture2D, area: Rect2) -> void:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(picture)
	picture.position = area.position
	picture.size = area.size


func _label(caption: String, area: Rect2, font_size: int, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := OPTIONS.styled_label(caption, font_size, align)
	_frame.add_child(label)
	label.position = area.position
	label.size = area.size
	return label


func _button(caption: String, id: String, area: Rect2) -> Button:
	var button := Button.new()
	button.name = id
	button.text = caption
	PAUSE.style_button(button, PAUSE.button_style(PAUSE.BUTTON_ART), PAUSE.button_style(PAUSE.SELECTED_ART))
	_frame.add_child(button)
	button.position = area.position
	button.size = area.size
	button.mouse_entered.connect(button.grab_focus)
	return button

