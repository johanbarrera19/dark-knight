extends CanvasLayer

signal finished

const DUST := preload("res://Assets/fx/dot.png")
const VIGNETTE := preload("res://Assets/ui/vignette.png")
const GOLD := Color("#c8ad76")
const PAPER := Color("#eae0ca")

var _pages: Array
var _backdrop: Texture2D
var _artwork: TextureRect
var _veil: ColorRect
var _caption := ""
var _hold := 4.0
var _index := 0
var _changing := true
var _complete := false

var _root: Control
var _text: Control
var _eyebrow: Label
var _title: Label
var _location: Label
var _line: Label
var _advance: Button
var _timer: Timer


func setup(pages: Array, backdrop: Texture2D, caption: String, hold: float) -> void:
	_pages = pages
	_backdrop = backdrop
	_caption = caption
	_hold = hold


func _ready() -> void:
	layer = 112
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.name = "NarrativeCard"
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UIStyle.make_theme()
	_root.modulate.a = 0.0
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_add_background()
	var page := Control.new()
	_root.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	page.position -= Vector2(320, 180)
	page.size = Vector2(640, 360)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_particles(page)
	_text = Control.new()
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(_text)

	_eyebrow = _label("", 15, GOLD, Rect2(55, 63, 530, 22))
	_title = _label("", 45, PAPER, Rect2(45, 89, 550, 60), true)
	_location = _label("", 13, GOLD, Rect2(46, 153, 548, 23))
	_line = _label("", 17, PAPER, Rect2(112, 189, 416, 84))
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.vertical_alignment = VERTICAL_ALIGNMENT_TOP

	var rule := ColorRect.new()
	rule.position = Vector2(243, 182)
	rule.size = Vector2(154, 1)
	rule.color = Color("#7d6040")
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_child(rule)

	_advance = UIStyle.button("Continuar", 108, 26)
	_advance.name = "AdvanceNarration"
	_advance.position = Vector2(266, 301) if _pages.size() == 1 else Vector2(360, 301)
	_advance.pressed.connect(_advance_page)
	page.add_child(_advance)
	if _pages.size() > 1:
		var skip := UIStyle.button("Omitir", 108, 26)
		skip.name = "SkipNarration"
		skip.position = Vector2(172, 301)
		skip.pressed.connect(_finish)
		page.add_child(skip)

	_timer = Timer.new()
	_timer.one_shot = true
	_timer.ignore_time_scale = true
	_timer.timeout.connect(_advance_page)
	add_child(_timer)
	_render_page()
	create_tween().set_ignore_time_scale().tween_property(_root, "modulate:a", 1.0, 0.36)
	_reveal_page()


func _add_background() -> void:
	var image := TextureRect.new()
	image.texture = _backdrop
	_artwork = image
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var tint := ColorRect.new()
	_veil = tint
	tint.color = Color(0.022, 0.014, 0.029, 0.86)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(tint)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var vignette := TextureRect.new()
	vignette.texture = VIGNETTE
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(vignette)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _add_particles(parent: Control) -> void:
	var dust := CPUParticles2D.new()
	dust.texture = DUST
	dust.position = Vector2(320, 177)
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(318, 168)
	dust.amount = 26
	dust.lifetime = 8.0
	dust.preprocess = 5.0
	dust.direction = Vector2(0.2, -1)
	dust.gravity = Vector2(0, -2)
	dust.initial_velocity_min = 5
	dust.initial_velocity_max = 14
	dust.scale_amount_min = 0.07
	dust.scale_amount_max = 0.16
	dust.color = Color(0.78, 0.59, 0.37, 0.22)
	parent.add_child(dust)


func _label(text: String, size: int, color: Color, rect: Rect2, ornate := false) -> Label:
	var label := InfernoStyle.lettering(text, size, color, ornate)
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.add_child(label)
	return label


func _render_page() -> void:
	var page: Dictionary = _pages[_index]
	var art: String = page.get("art", "")
	_artwork.texture = load(art) if ResourceLoader.exists(art) else _backdrop
	_veil.color.a = .65 if not art.is_empty() else .86
	_eyebrow.text = page.get("eyebrow", _caption)
	_title.text = page.heading
	_location.text = page.get("subheading", "")
	_line.text = page.text
	_advance.text = "Descender" if _pages.size() > 1 and _index == _pages.size() - 1 and _caption == "PRÓLOGO" else "Continuar"


func _reveal_page() -> void:
	_text.modulate.a = 0.0
	_text.position.y = 6.0
	var tween := create_tween().set_ignore_time_scale().set_parallel()
	tween.tween_property(_text, "modulate:a", 1.0, 0.42)
	tween.tween_property(_text, "position:y", 0.0, 0.50).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tween.finished
	if not _complete:
		_changing = false
		_advance.grab_focus()
		_timer.start(_hold)


func _advance_page() -> void:
	if _changing or _complete:
		return
	if _index == _pages.size() - 1:
		_finish()
		return
	_changing = true
	_timer.stop()
	var tween := create_tween().set_ignore_time_scale()
	tween.tween_property(_text, "modulate:a", 0.0, 0.20)
	await tween.finished
	if _complete:
		return
	_index += 1
	_render_page()
	_reveal_page()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if _complete:
		return
	_complete = true
	_timer.stop()
	var tween := create_tween().set_ignore_time_scale()
	tween.tween_property(_root, "modulate:a", 0.0, 0.28)
	await tween.finished
	hide()
	finished.emit()
	queue_free()
