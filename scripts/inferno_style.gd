class_name InfernoStyle
extends RefCounted

static var _display: SystemFont
static var _reading: SystemFont


static func display() -> Font:
	if _display == null:
		_display = SystemFont.new()
		_display.font_names = PackedStringArray(["Old English Text MT", "Cinzel", "Georgia", "DejaVu Serif"])
	return _display


static func reading() -> Font:
	if _reading == null:
		_reading = SystemFont.new()
		_reading.font_names = PackedStringArray(["Georgia", "Liberation Serif", "DejaVu Serif"])
	return _reading


static func lettering(text: String, size: int, color: Color, title := false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", display() if title else reading())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
