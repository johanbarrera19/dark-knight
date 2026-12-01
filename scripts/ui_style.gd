class_name UIStyle
extends RefCounted
## Estilos compartidos para mantener una interfaz coherente.

const GOLD := Color(0.86, 0.74, 0.5)
const BONE := Color(0.82, 0.78, 0.68)
const DIM := Color(0.52, 0.5, 0.5)
const BLOOD := Color(0.62, 0.08, 0.11)


static func box(bg: Color, border: Color, border_width: int = 1, radius: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(6)
	return s


static func make_theme() -> Theme:
	var t := Theme.new()
	t.set_stylebox("normal", "Button", box(Color(0.055, 0.045, 0.07, 0.88), Color(0.32, 0.27, 0.25), 1))
	t.set_stylebox("hover", "Button", box(Color(0.13, 0.08, 0.1, 0.96), Color(0.78, 0.62, 0.36), 1))
	t.set_stylebox("pressed", "Button", box(Color(0.2, 0.08, 0.09, 1.0), Color(0.95, 0.75, 0.42), 1))
	t.set_stylebox("focus", "Button", box(Color(0.1, 0.07, 0.09, 0.25), Color(0.95, 0.8, 0.48), 2))
	t.set_stylebox("disabled", "Button", box(Color(0.03, 0.03, 0.04, 0.7), Color(0.17, 0.15, 0.15), 1))
	t.set_color("font_color", "Button", BONE)
	t.set_color("font_hover_color", "Button", Color(1.0, 0.92, 0.7))
	t.set_color("font_pressed_color", "Button", Color(1.0, 0.96, 0.84))
	t.set_color("font_focus_color", "Button", Color(1.0, 0.92, 0.7))
	t.set_color("font_disabled_color", "Button", Color(0.38, 0.36, 0.34))
	t.set_font_size("font_size", "Button", 13)
	t.set_color("font_color", "CheckButton", BONE)
	t.set_font_size("font_size", "CheckButton", 9)
	t.set_color("font_color", "Label", BONE)
	return t


static func button(text: String, width: float = 220.0, height: float = 32.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, height)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


static func label(text: String, size: int, color: Color = BONE, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.02))
	l.add_theme_constant_override("outline_size", maxi(2, size / 7))
	return l


static func panel_style(alpha: float = 0.92) -> StyleBoxFlat:
	return box(Color(0.045, 0.035, 0.055, alpha), Color(0.42, 0.34, 0.28), 1, 3)
