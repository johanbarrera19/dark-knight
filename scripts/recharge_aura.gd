extends Sprite2D
## Recharge atlas anchored behind the player's feet.

const POWER_SPRITE := preload("res://scripts/power_sprite.gd")

var charge_progress := 0.0
var _age := 0.0
var _release_time := 0.0
var _stopping := false


func _ready() -> void:
	z_as_relative = false
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hframes = POWER_SPRITE.COLUMNS
	vframes = 3
	scale = Vector2.ONE * .93
	position.y = -44.0


func _process(delta: float) -> void:
	_age += delta
	if _stopping:
		_release_time += delta
		frame = mini(11, 8 + floori(_release_time * 18.0))
		modulate.a = maxf(0.0, 1.0 - _release_time / .30)
		if _release_time >= .30:
			queue_free()
		return
	var stage := 3 if charge_progress < .34 else (6 if charge_progress < .72 else 8)
	frame = mini(8, mini(stage, floori(_age * 16.0)) + int(sin(_age * 10.0) > .6))
	modulate.a = minf(1.0, _age / .20) * (.58 + .42 * charge_progress)


func release() -> void:
	_stopping = true
