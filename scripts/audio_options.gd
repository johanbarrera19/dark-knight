extends RefCounted
## Volume rows retain native slider input and persistence, with custom metal artwork.

const CHANNELS := {
	"master_volume": "Volumen general",
	"music_volume": "Música",
	"ambience_volume": "Ambiente",
	"sfx_volume": "Efectos",
	"ui_volume": "Interfaz",
}


static func build(parent: Control, at: Vector2, width: float, label_style: Callable) -> Array[Control]:
	var controls: Array[Control] = []
	for key in CHANNELS:
		var point := at + Vector2(0, controls.size() * 24)
		label_style.call(CHANNELS[key], Rect2(point, Vector2(width - 40, 13)), 12)
		var value: float = GameState.get(key)
		var meter: Label = label_style.call(_percentage(value),
			Rect2(point + Vector2(width - 39, 0), Vector2(39, 13)), 12, HORIZONTAL_ALIGNMENT_RIGHT)
		var slider := HSlider.new()
		slider.name = key
		slider.accessibility_name = CHANNELS[key]
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = value
		style_slider(slider)
		parent.add_child(slider)
		slider.position = point + Vector2(0, 13)
		slider.size = Vector2(width, 12)
		slider.value_changed.connect(func(updated: float):
			GameState.set(String(slider.name), updated)
			GameState.queue_audio_settings()
			Sfx.play("ui/setting")
			meter.text = _percentage(updated)
		)
		controls.append(slider)
	return controls


static func style_slider(slider: HSlider) -> void:
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for state in ["slider", "grabber_area", "grabber_area_highlight"]:
		slider.add_theme_stylebox_override(state, empty)
	# Reserve the same width Godot uses for its input mapping.
	var invisible_grabber := ImageTexture.create_from_image(Image.create_empty(12, 12, false, Image.FORMAT_RGBA8))
	for icon in ["grabber", "grabber_highlight", "grabber_disabled"]:
		slider.add_theme_icon_override(icon, invisible_grabber)
	slider.draw.connect(_draw_slider.bind(slider))
	slider.focus_entered.connect(slider.queue_redraw)
	slider.focus_exited.connect(slider.queue_redraw)
	slider.mouse_entered.connect(slider.queue_redraw)
	slider.mouse_exited.connect(slider.queue_redraw)


static func _percentage(value: float) -> String:
	return "%d %%" % roundi(value * 100.0)


static func _draw_slider(slider: HSlider) -> void:
	var width := slider.size.x
	var at := Vector2(lerpf(6.0, width - 6.0, slider.ratio), slider.size.y * 0.5)
	var track := Rect2(0, at.y - 3.0, width, 6.0)
	var active := slider.has_focus() or Rect2(Vector2.ZERO, slider.size).has_point(slider.get_local_mouse_position())
	slider.draw_rect(track.grow(1.0), Color("#120b0e"))
	slider.draw_rect(track, Color("#21191c"))
	slider.draw_rect(track, Color("#b58a57") if active else Color("#74583c"), false)
	slider.draw_line(Vector2(2, at.y - 2), Vector2(width - 2, at.y - 2), Color("#967553"), 1.0)
	slider.draw_rect(Rect2(2, at.y - 1, at.x - 2, 3), Color("#811a30"))
	slider.draw_line(Vector2(2, at.y - 1), Vector2(at.x, at.y - 1), Color("#cf4353"), 1.0)
	draw_diamond(slider, at, 6, Color("#9d2338"), Color("#ffe1a2") if active else Color("#c39868"))


static func draw_diamond(item: Control, at: Vector2, radius: float, enamel: Color, metal: Color) -> void:
	var points := PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius, 0),
		at + Vector2(0, radius), at + Vector2(-radius, 0)])
	item.draw_colored_polygon(points, Color("#180b10"))
	item.draw_colored_polygon(PackedVector2Array([points[0], points[1], points[2], at]), enamel)
	points.append(points[0])
	item.draw_polyline(points, metal, 1.0, true)
	item.draw_line(points[0], at, metal, 1.0, true)
