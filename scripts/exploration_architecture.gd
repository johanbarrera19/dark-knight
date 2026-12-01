extends Node2D

const CRYPT_WALLS := preload("res://Assets/world/props/crypt_walls.png")

var chamber_rect := Rect2()
var arena_width := 0.0
var arena_height := 0.0
var material_tone := Color("#85626a")
var circle := 0
var _stone: Color
var _seam: Color


func _draw() -> void:
	_stone = material_tone.darkened(0.53)
	_seam = material_tone.darkened(0.77)
	if chamber_rect.has_area():
		_draw_crypt()
	else:
		_draw_arena()


func _arch_outline(center: float, base: float, width: float, height: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(center - width * 0.5, base), Vector2(center - width * 0.5, base - height * 0.58),
		Vector2(center - width * 0.36, base - height * 0.81), Vector2(center, base - height),
		Vector2(center + width * 0.36, base - height * 0.81), Vector2(center + width * 0.5, base - height * 0.58),
		Vector2(center + width * 0.5, base),
	])


func _draw_crypt() -> void:
	var area := chamber_rect
	var panel := CRYPT_WALLS.get_size() * 0.5
	var region := Rect2(Vector2(circle % 2, circle >> 1) * panel, panel).grow(-2)
	draw_rect(area, Color("#100d15"))
	draw_texture_rect_region(CRYPT_WALLS, area, region, Color(0.82, 0.82, 0.86))
	draw_rect(Rect2(area.position, Vector2(area.size.x, 15)), Color(_seam, 0.42))


func _draw_arena() -> void:
	if arena_width <= 0.0:
		return
	var bay := arena_width / (3.0 if circle != 2 else 4.0)
	var backdrop := Color(_seam, 0.32)
	for i in int(round(arena_width / bay)):
		var x := bay * (i + 0.5)
		var y := 0.0
		var height := arena_height - (18 if i % 2 == 0 else 0)
		var outline := _arch_outline(x, y, bay - 12.0, height)
		draw_colored_polygon(outline, backdrop)
		draw_polyline(outline, Color(_stone, 0.44), 7)
		draw_polyline(outline, Color(material_tone, 0.43), 1.4)
		for tier in 3:
			var notch := float(tier) * 5
			draw_line(Vector2(x - 22 + notch, y - 39 - tier * 11), Vector2(x + 22 - notch, y - 39 - tier * 11), Color(_stone, 0.45), 1)
		if circle == 2:
			var chain_top := -height + 8.0
			draw_circle(Vector2(x, chain_top - 2), 8.0, _stone.darkened(0.28))
			for link in 11 + i % 2:
				var offset := sin(link * 0.36) * 7
				var chain := Rect2(x + offset - 5, chain_top + link * 11, 10 - float(link % 2) * 4, 14)
				draw_rect(chain, Color(_seam, 0.87), false, 3)
				draw_rect(chain.grow(-1), Color(material_tone.darkened(0.32), 0.8), false, 1)
