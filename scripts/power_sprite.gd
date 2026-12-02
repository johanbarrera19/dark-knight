extends Sprite2D
## One atlas and one quad for each visible stage of a hero power.

const CELL := Vector2(144, 108)
const COLUMNS := 4
const FRAME_COUNT := 12
const ROOT := "res://Assets/fx/powers/"

var _duration := 0.0
var _elapsed := 0.0
var _first := 0
var _last := FRAME_COUNT - 1


static func atlas(hero: String, id: String) -> Texture2D:
	var folder := "cael" if hero == GameState.KAEL else "rael"
	return load(ROOT + folder + "/" + id + "/frames.png") as Texture2D


static func source(index: int) -> Rect2:
	return Rect2(Vector2(index % COLUMNS, floori(float(index) / COLUMNS)) * CELL, CELL)


static func flash(parent: Node2D, art: Texture2D, at: Vector2, width: float, direction: int,
		duration: float, first: int, last: int, opacity := 1.0, foreground := false) -> Sprite2D:
	var sprite := new()
	sprite.texture = art
	sprite.position = parent.to_local(at)
	sprite.scale = Vector2.ONE * (width / CELL.x)
	sprite.hframes = COLUMNS
	sprite.vframes = 3
	sprite.frame = first
	sprite.flip_h = direction < 0
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.z_as_relative = false
	sprite.z_index = 3 if foreground else 1
	sprite.self_modulate.a = opacity
	sprite._duration = maxf(duration, .01)
	sprite._first = first
	sprite._last = last
	parent.add_child(sprite)
	return sprite


func _process(delta: float) -> void:
	_elapsed += delta
	var progress := _elapsed / _duration
	if progress >= 1.0:
		queue_free()
		return
	frame = mini(_last, _first + floori((_last - _first + 1) * progress))
	if _last == FRAME_COUNT - 1 and progress >= .6:
		modulate.a = 1.0 - smoothstep(.6, 1.0, progress)
