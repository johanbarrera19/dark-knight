extends CanvasLayer

signal closed

const ART := preload("res://Assets/ui/inferno/descent.png")
const WEATHER := preload("res://Assets/ui/inferno/descent_weather.gdshader")
const LETTERING := preload("res://Assets/ui/inferno/GrenzeGotisch.ttf")
const SIGILS := preload("res://Assets/fx/infernal_invocations.png")
const BRASS := Color("#bc9665")
const BONE := Color("#f4e7ce")
const DIM := Color("#c0b0ac")
const INK := Color("#100c13")
const COLORS := [
	Color("#9ce6ee"), Color("#ffa8bd"), Color("#d0e593"), Color("#f9ce7e"), Color("#ffa874"),
	Color("#f79575"), Color("#ff9c9a"), Color("#d7b1f4"), Color("#b4dcff"),
]
const SEALS := [
	Vector2(0.34, 0.102), Vector2(0.53, 0.193), Vector2(0.36, 0.278),
	Vector2(0.62, 0.381), Vector2(0.43, 0.481), Vector2(0.55, 0.586),
	Vector2(0.36, 0.665), Vector2(0.61, 0.765), Vector2(0.33, 0.90),
]

var selectable := false
var selected_index := -1
var _root: Control
var _stage: Control
var _artwork: TextureRect
var _weather: ShaderMaterial
var _engraving: Control
var _close_button: Button
var _entry_button: Button
var _heading: Label
var _status: Label
var _requirement: Label
var _display_font: FontVariation
var _labels: Array[Label] = []
var _map_buttons: Array[Button] = []
var _positions := PackedVector2Array()
var _focus_strength := PackedFloat32Array()
var _states: Array[String] = []
var _header_rect: Rect2
var _active := 0
var _unit := 1.0
var _radius := 10.0
var _time := 0.0
var _confirm := 0.0
var _closing := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 108
	_display_font = FontVariation.new()
	_display_font.base_font = LETTERING
	_display_font.variation_opentype = {"wght": 650}
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage = Control.new()
	_stage.name = "InfernoMapPage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.clip_contents = true
	_stage.modulate.a = 0.0
	_root.add_child(_stage)
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var backdrop := _texture()
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var ambient := ShaderMaterial.new()
	ambient.shader = WEATHER
	ambient.set_shader_parameter("ambient_only", true)
	backdrop.material = ambient
	_stage.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_artwork = _texture()
	_weather = ShaderMaterial.new()
	_weather.shader = WEATHER
	_artwork.material = _weather
	_stage.add_child(_artwork)
	_engraving = Control.new()
	_engraving.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_engraving.draw.connect(_draw_atlas)
	_stage.add_child(_engraving)
	_engraving.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	for idx in SEALS.size():
		var seal := _button("Circle%d" % (idx + 1))
		seal.accessibility_name = _circle_name(idx)
		seal.focus_entered.connect(_select.bind(idx))
		seal.pressed.connect(_press_seal.bind(idx))
		_map_buttons.append(seal)
		var name_ := _label(_circle_name(idx), true)
		_stage.add_child(name_)
		_labels.append(name_)
		_positions.append(Vector2.ZERO)
		_focus_strength.append(0.0)
		_states.append("")

	_heading = _label("", true)
	_heading.name = "SelectedCircleName"
	_stage.add_child(_heading)
	_status = _label("")
	_status.name = "SelectedCircleStatus"
	_stage.add_child(_status)
	_requirement = _label("")
	_stage.add_child(_requirement)

	_close_button = _button("CloseInfernoMap", "Volver")
	_close_button.pressed.connect(_close)
	_entry_button = _button("EnterSelectedCircle", "Ingresar al círculo")
	_entry_button.pressed.connect(_enter_selected)

	_active = clampi(GameState.level_index if GameState.has_save else 0, 0, SEALS.size() - 1)
	_refresh_progress()
	_root.resized.connect(_layout)
	_layout()
	_map_buttons[_active].grab_focus()
	create_tween().set_ignore_time_scale().tween_property(_stage, "modulate:a", 1.0, 0.28)


func _texture() -> TextureRect:
	var atlas := TextureRect.new()
	atlas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	atlas.texture = ART
	atlas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	atlas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return atlas


func _label(message: String, engraved := false) -> Label:
	var label := Label.new()
	label.text = message
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", BONE)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 3)
	if engraved:
		label.add_theme_font_override("font", _display_font)
	return label


func _button(node_name: String, caption := "") -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = caption
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for style in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(style, empty)
	button.add_theme_font_override("font", _display_font)
	for color_name in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		button.add_theme_color_override(color_name, BONE)
	_stage.add_child(button)
	return button


func _circle_name(index: int) -> String:
	var circle: Dictionary = InfernoStory.CIRCLES[index]
	return "%s — %s" % [circle.roman, circle.name]


func _circle_status(index: int) -> String:
	if index >= GameState.LEVEL_SCENES.size():
		return "Sellado — En desarrollo"
	if GameState.circle_status(index) == "Completado":
		return "Completado"
	return "Disponible" if index <= GameState.max_level_reached else "Bloqueado"


func _can_enter(index: int) -> bool:
	return selectable and index < GameState.LEVEL_SCENES.size() and index <= GameState.max_level_reached


func _refresh_progress() -> void:
	var changed := false
	for idx in SEALS.size():
		var state := _circle_status(idx)
		if _states[idx] != state:
			_states[idx] = state
			_map_buttons[idx].accessibility_description = state
			changed = true
	if changed:
		_update_selection()


func _select(index: int) -> void:
	if _closing or _active == index:
		return
	_active = index
	Sfx.play("ui/map")
	_update_selection()
	_heading.modulate.a = 0.55
	_status.modulate.a = 0.55


func _press_seal(index: int) -> void:
	if _closing:
		return
	_select(index)
	if _can_enter(index):
		_entry_button.grab_focus()


func _update_selection() -> void:
	_heading.text = _circle_name(_active).to_upper()
	_fit_heading()
	_status.text = _states[_active]
	_status.add_theme_color_override("font_color", _state_color(_active))
	_requirement.text = "Completa el círculo anterior" if selectable and _states[_active] == "Bloqueado" else ""
	if not _can_enter(_active) and _entry_button.has_focus():
		_map_buttons[_active].grab_focus()
	_entry_button.visible = _can_enter(_active)
	for idx in SEALS.size():
		var color := BONE.lerp(COLORS[idx], 0.40) if idx == _active else BONE
		if _states[idx] == "Bloqueado" or idx >= GameState.LEVEL_SCENES.size():
			color = color.lerp(DIM, 0.30)
		_labels[idx].add_theme_color_override("font_color", color)
	_link_focus()


func _link_focus() -> void:
	for idx in SEALS.size():
		var button := _map_buttons[idx]
		var previous := _map_buttons[idx - 1] if idx > 0 else _close_button
		var next := _map_buttons[idx + 1] if idx + 1 < SEALS.size() else _close_button
		button.focus_neighbor_top = button.get_path_to(previous)
		button.focus_neighbor_left = button.get_path_to(previous)
		button.focus_neighbor_bottom = button.get_path_to(next)
		button.focus_neighbor_right = button.get_path_to(next)
		button.focus_previous = button.get_path_to(previous)
		button.focus_next = button.get_path_to(_entry_button if idx == _active and _entry_button.visible else next)
	var active := _map_buttons[_active]
	_close_button.focus_next = _close_button.get_path_to(_map_buttons.front())
	_close_button.focus_previous = _close_button.get_path_to(_map_buttons.back())
	_close_button.focus_neighbor_bottom = _close_button.get_path_to(_map_buttons.front())
	_close_button.focus_neighbor_right = _close_button.get_path_to(active)
	_entry_button.focus_previous = _entry_button.get_path_to(active)
	_entry_button.focus_next = _entry_button.get_path_to(_close_button)
	for side in [SIDE_TOP, SIDE_LEFT, SIDE_RIGHT, SIDE_BOTTOM]:
		_entry_button.set_focus_neighbor(side, _entry_button.get_path_to(active))


func _layout() -> void:
	var viewport := _root.size
	if viewport.x <= 0.0 or viewport.y <= 0.0:
		return
	var portrait := viewport.y > viewport.x * 1.04
	_unit = minf(viewport.x / 580.0, viewport.y / 360.0)
	# A narrow viewport centers a window onto the same artwork and the same seals.
	var art_aspect := ART.get_size().aspect()
	var height := minf(viewport.y * (0.98 if portrait else 1.04), viewport.x / (0.42 * art_aspect))
	_artwork.size = Vector2(height * art_aspect, height)
	_artwork.position = (viewport - _artwork.size) * 0.5
	_radius = (13.0 if portrait else 9.8) * _unit
	var center := viewport.x * 0.5
	var header_size := Vector2(237, 65) if portrait else Vector2(151, 45)
	_header_rect = Rect2(Vector2(center - header_size.x * _unit * 0.5, 7.0 * _unit), header_size * _unit)
	_fit_heading()
	var status_y := 38.0 if portrait else 28.0
	_place_caption(_status, Rect2(_header_rect.position + Vector2(5, status_y) * _unit,
		Vector2(_header_rect.size.x - 10.0 * _unit, (17.0 if portrait else 14.0) * _unit)), 16 if portrait else 11)
	_weather.set_shader_parameter("edge_feather", 0.032 if _artwork.size.x < viewport.x else 0.0)
	_place_caption(_requirement, Rect2(center - 125.0 * _unit, viewport.y - 43.0 * _unit, 250.0 * _unit, 29.0 * _unit), 12)

	var back_size := Vector2(114, 56) if portrait else Vector2(92, 37)
	var entry_size := Vector2(222, 60) if portrait else Vector2(159, 39)
	_close_button.add_theme_font_size_override("font_size", roundi((24 if portrait else 20) * _unit))
	_close_button.position = Vector2(16, 12) * _unit
	_close_button.size = back_size * _unit
	_entry_button.add_theme_font_size_override("font_size", roundi((27 if portrait else 20) * _unit))
	_entry_button.size = entry_size * _unit
	_entry_button.position = Vector2(center - _entry_button.size.x * 0.5, viewport.y - _entry_button.size.y - 9.0 * _unit)

	for idx in SEALS.size():
		var at: Vector2 = _artwork.position + _artwork.size * SEALS[idx]
		_positions[idx] = at
		var font_size := roundi((24 if portrait else 16) * _unit)
		var text_width := ceilf(_display_font.get_string_size(_labels[idx].text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
		var plaque := Vector2(text_width + 14.0 * _unit, (30.0 if portrait else 20.0) * _unit)
		var side := -1 if SEALS[idx].x < 0.5 else 1
		var gap := _radius + 5.0 * _unit
		var left := at.x - gap - plaque.x
		var right := at.x + gap
		if left < 20.0 * _unit:
			side = 1
		if right + plaque.x > viewport.x - 20.0 * _unit:
			side = -1
		var rect := Rect2(Vector2(left if side < 0 else right, at.y - plaque.y * 0.5), plaque)
		if rect.intersects(_header_rect.grow(3.0 * _unit)) or rect.intersects(_close_button.get_rect().grow(2.0 * _unit)):
			rect.position.y = maxf(_header_rect.end.y, _close_button.get_rect().end.y) + 2.0 * _unit
		if rect.intersects(_entry_button.get_rect()) or rect.intersects(_requirement.get_rect()):
			rect.position.y = minf(rect.position.y, _entry_button.position.y - plaque.y - 1.0 * _unit)
		_place_caption(_labels[idx], rect, 24 if portrait else 16)
		var target := (26.0 if portrait else 15.0) * _unit
		# The inscription and its signet are one target. The lanes stay in descending order.
		var y_gap := viewport.y
		if idx > 0:
			y_gap = minf(y_gap, at.y - (_artwork.position.y + height * SEALS[idx - 1].y))
		if idx + 1 < SEALS.size():
			y_gap = minf(y_gap, _artwork.position.y + height * SEALS[idx + 1].y - at.y)
		var half_height := minf(target, y_gap * 0.46)
		var hit := Rect2(at - Vector2(target, half_height), Vector2(target, half_height) * 2.0)
		hit = hit.merge(_labels[idx].get_rect()).grow(0.35 * _unit)
		_map_buttons[idx].position = hit.position
		_map_buttons[idx].size = hit.size
	_engraving.queue_redraw()


func _fit_heading() -> void:
	if _header_rect.size.x <= 0.0:
		return
	var portrait := _root.size.y > _root.size.x * 1.04
	var font_size := roundi((29.0 if portrait else 25.0) * _unit)
	var width := _header_rect.size.x - 18.0 * _unit
	var measured := _display_font.get_string_size(_heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if measured > width:
		font_size = floori(font_size * width / measured)
	_heading.add_theme_font_size_override("font_size", maxi(1, font_size))
	_heading.position = _header_rect.position + Vector2(9.0, 1.0 if portrait else -3.0) * _unit
	_heading.size = Vector2(width, (32.0 if portrait else 26.0) * _unit)


func _place_caption(label: Label, rect: Rect2, font_size: int) -> void:
	label.add_theme_font_size_override("font_size", maxi(1, roundi(font_size * _unit)))
	label.position = rect.position
	label.size = rect.size


func _state_color(index: int) -> Color:
	match _states[index]:
		"Completado":
			return Color("#ebcb87")
		"Disponible":
			return COLORS[index].lightened(0.18)
		_:
			return DIM


func _process(delta: float) -> void:
	_time += delta
	if not _closing:
		_refresh_progress()
	for idx in SEALS.size():
		var target := 1.0 if idx == _active else 0.0
		if not _closing and _map_buttons[idx].is_hovered():
			target = maxf(target, 0.36)
		_focus_strength[idx] = move_toward(_focus_strength[idx], target, delta * 4.8)
	_heading.modulate.a = move_toward(_heading.modulate.a, 1.0, delta * 3.8)
	_status.modulate.a = _heading.modulate.a
	_weather.set_shader_parameter("age", _time)
	_weather.set_shader_parameter("attention", 0.44 + _confirm * 1.1)
	_weather.set_shader_parameter("seal", SEALS[_active])
	_weather.set_shader_parameter("seal_color", COLORS[_active])
	_engraving.queue_redraw()


func _draw_atlas() -> void:
	for idx in SEALS.size():
		_draw_seal(idx)
	_draw_frame()
	_draw_plate(_header_rect, Color(INK, 0.90), Color(BRASS, 0.79), 12.0, 0.19)
	var heading_end := _header_rect.end - Vector2(0, 5.0 * _unit)
	_diamond(Vector2(_header_rect.get_center().x, heading_end.y), 2.3 * _unit, _state_color(_active))
	_draw_action(_close_button, BRASS, true)
	if _entry_button.visible:
		_draw_action(_entry_button, _state_color(_active), false)


func _draw_seal(index: int) -> void:
	var at := _positions[index]
	var tint: Color = COLORS[index]
	var presence := _focus_strength[index]
	var sealed := _states[index] == "Bloqueado" or index >= GameState.LEVEL_SCENES.size()
	var pulse := 0.5 + 0.5 * sin(_time * (1.8 + index * 0.19) + index)
	var aura := _radius * (1.3 + pulse * 0.11 + presence * 0.35 + _confirm * presence)
	for ring in 3:
		_engraving.draw_circle(at, aura + (2.5 + ring * 2.5) * _unit,
			Color(tint, (0.018 + 0.037 * presence) * (3 - ring)), true, -1, true)
	_engraving.draw_circle(at, _radius, Color("#17111b"), true, -1, true)
	_engraving.draw_arc(at, _radius, 0, TAU, 36, BRASS.lerp(tint, presence * 0.75), 1.25 * _unit, true)
	_engraving.draw_arc(at, _radius - 2.2 * _unit, 0, TAU, 30, Color(tint, 0.34 + presence * 0.36), _unit * 0.75, true)
	if sealed:
		_draw_lock(at, tint)
	else:
		var region := Rect2(128 if _states[index] == "Completado" else 0, (index % 4) * 128, 128, 128)
		_engraving.draw_texture_rect_region(SIGILS, Rect2(at - Vector2.ONE * _radius * 0.8,
			Vector2.ONE * _radius * 1.6), region, Color(tint, 0.78 + 0.20 * presence))
	var orbit := _time * (0.44 + index * 0.05) + index
	if presence > 0.01:
		_engraving.draw_arc(at, aura, orbit, orbit + PI * 1.12, 24, Color(tint, presence * 0.82), _unit, true)
		_engraving.draw_arc(at, aura, orbit + PI * 1.35, orbit + PI * 1.8, 12, Color(tint, presence * 0.49), _unit, true)
	var mote_count := 3 + roundi(presence * 3.0)
	for mote in mote_count:
		var phase := fposmod(_time * (0.22 + index * 0.016) + float(mote) / mote_count, 1.0)
		var direction := Vector2.from_angle(orbit * 0.7 + mote * TAU / mote_count)
		var drift := at + direction * (aura + phase * 5.0 * _unit) - Vector2(0, 4.0 * _unit * phase)
		_engraving.draw_circle(drift, (0.8 + 0.4 * presence) * _unit,
			Color(tint, sin(phase * PI) * (0.31 + presence * 0.54)), true, -1, true)
	var plaque := _labels[index].get_rect()
	var right_side := plaque.get_center().x > at.x
	var edge := Vector2(plaque.position.x if right_side else plaque.end.x, plaque.get_center().y)
	var sign_ := 1.0 if right_side else -1.0
	var join := at + Vector2(sign_ * _radius, 0)
	_engraving.draw_line(join, edge, Color(BRASS.lerp(tint, presence), 0.77), _unit, true)
	_draw_plate(plaque, Color(INK, 0.88), Color(BRASS.lerp(tint, presence), 0.56 + 0.37 * presence), 5.0)
	_diamond(edge, 1.5 * _unit, Color(tint, 0.59 + 0.37 * presence))


func _draw_lock(at: Vector2, color: Color) -> void:
	var tint := color.lerp(DIM, 0.46)
	var shackle := at - Vector2(0, 2.3) * _unit
	_engraving.draw_arc(shackle, 2.9 * _unit, PI, TAU, 14, tint, _unit, true)
	_engraving.draw_rect(Rect2(at + Vector2(-3.8, -2.2) * _unit, Vector2(7.6, 6.0) * _unit), tint)
	_engraving.draw_circle(at + Vector2(0, 0.3) * _unit, 0.85 * _unit, INK, true, -1, true)


func _draw_plate(rect: Rect2, fill: Color, outline: Color, bevel: float, ledge := 0.32) -> void:
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	var b := bevel * _unit
	var points := PackedVector2Array([
		Vector2(x + b, y), Vector2(x + w - b, y),
		Vector2(x + w, y + h * ledge), Vector2(x + w, y + h * (1.0 - ledge)),
		Vector2(x + w - b, y + h), Vector2(x + b, y + h),
		Vector2(x, y + h * (1.0 - ledge)), Vector2(x, y + h * ledge),
	])
	_engraving.draw_colored_polygon(points, fill)
	points.append(points[0])
	_engraving.draw_polyline(points, outline, _unit, true)


func _draw_action(button: Button, tint: Color, back: bool) -> void:
	var rect := button.get_rect().grow(-3.0 * _unit)
	var focused := button.has_focus() or button.is_hovered()
	_draw_plate(rect, Color("#302121") if focused else Color("#1d151a"), tint.lightened(0.18) if focused else tint, 12.0, 0.42)
	_draw_plate(rect.grow(-3.0 * _unit), Color(INK, 0.24), Color(tint, 0.42), 9.0, 0.42)
	var left := Vector2(rect.position.x + 9.0 * _unit, rect.get_center().y)
	var right := Vector2(rect.end.x - 9.0 * _unit, rect.get_center().y)
	_diamond(left, (2.8 if back else 2.1) * _unit, tint)
	_diamond(right, 2.1 * _unit, tint)


func _draw_frame() -> void:
	var rect := Rect2(Vector2.ONE * 7.0 * _unit, _stage.size - Vector2.ONE * 14.0 * _unit)
	_engraving.draw_rect(rect.grow(3.0 * _unit), Color(BRASS, 0.27), false, _unit)
	_engraving.draw_rect(rect, Color(BRASS.darkened(0.21), 0.79), false, _unit)
	for side in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var origin: Vector2 = rect.get_center() - rect.size * side * 0.5
		_engraving.draw_set_transform(origin, 0.0, side * _unit)
		_engraving.draw_colored_polygon(PackedVector2Array([
			Vector2(0, 0), Vector2(47, 0), Vector2(26, 5), Vector2(14, 11),
			Vector2(6, 25), Vector2(0, 46),
		]), Color(INK, 0.85))
		for offset in [0.0, 4.0]:
			_engraving.draw_polyline(PackedVector2Array([
				Vector2(44 - offset * 2, offset), Vector2(21, 3 + offset),
				Vector2(11 + offset * 0.5, 11 + offset * 0.5), Vector2(3 + offset, 21),
				Vector2(offset, 44 - offset * 2),
			]), Color(BRASS, 0.73 - offset * 0.064), 1.0, true)
		_diamond(Vector2(7, 7), 3.5, BRASS.lightened(0.14))
	_engraving.draw_set_transform(Vector2.ZERO)


func _diamond(at: Vector2, radius: float, tint: Color) -> void:
	var v := Vector2(0, radius)
	var h := Vector2(radius * 1.55, 0)
	_engraving.draw_colored_polygon(PackedVector2Array([at - v, at + h, at + v, at - h]), tint)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_close()


func _enter_selected() -> void:
	if _closing or not _can_enter(_active):
		return
	selected_index = _active
	_closing = true
	Sfx.play("ui/confirm")
	var tween := create_tween().set_ignore_time_scale()
	tween.tween_property(self, "_confirm", 1.0, 0.23).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_stage, "modulate:a", 0.0, 0.20)
	await tween.finished
	closed.emit()
	queue_free()


func _close() -> void:
	if _closing:
		return
	_closing = true
	Sfx.play("ui/cancel")
	var tween := create_tween().set_ignore_time_scale()
	tween.tween_property(_stage, "modulate:a", 0.0, 0.17)
	await tween.finished
	closed.emit()
	queue_free()
