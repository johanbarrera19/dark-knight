extends RefCounted
## Shared audio controls for the title menu and the pause menu.

const CHANNELS := {
	"master_volume": "Volumen general",
	"music_volume": "Música",
	"ambience_volume": "Ambiente",
	"sfx_volume": "Efectos",
	"ui_volume": "Interfaz",
}


static func build(panel: Control, tint: Color) -> void:
	var y := 46.0
	for key in CHANNELS:
		_add_slider(panel, key, CHANNELS[key], y, tint)
		y += 39.0

	var separator := ColorRect.new()
	separator.color = Color(tint, .25)
	separator.position = Vector2(259, 45)
	separator.size = Vector2(1, 192)
	separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(separator)

	var mute := CheckButton.new()
	mute.name = "MuteAudio"
	mute.text = "SILENCIAR AUDIO"
	mute.position = Vector2(275, 48)
	mute.add_theme_font_size_override("font_size", 9)
	mute.button_pressed = GameState.audio_muted
	mute.toggled.connect(func(value: bool):
		GameState.audio_muted = value
		GameState.save_settings()
	)
	panel.add_child(mute)
	mute.size = Vector2(153, 22)


static func _add_slider(panel: Control, key: String, title: String, y: float, tint: Color) -> void:
	var value: float = GameState.get(key)
	var label := UIStyle.label(title, 10, tint)
	label.position = Vector2(20, y)
	label.size = Vector2(175, 15)
	panel.add_child(label)
	var meter := UIStyle.label("%d %%" % roundi(value * 100.0), 9, tint, HORIZONTAL_ALIGNMENT_RIGHT)
	meter.position = Vector2(189, y)
	meter.size = Vector2(51, 15)
	panel.add_child(meter)
	var slider := HSlider.new()
	slider.name = key
	slider.tooltip_text = title
	slider.position = Vector2(20, y + 17)
	slider.size = Vector2(220, 13)
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	var track := UIStyle.box(Color("#211923"), Color(tint, .22), 1, 2)
	var fill := UIStyle.box(tint.darkened(.45), Color(tint, .70), 1, 2)
	track.set_content_margin_all(3)
	fill.set_content_margin_all(3)
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	slider.value_changed.connect(func(updated: float):
		GameState.set(key, updated)
		GameState.queue_audio_settings()
		meter.text = "%d %%" % roundi(updated * 100.0)
	)
	panel.add_child(slider)
