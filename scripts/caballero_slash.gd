extends Node2D
## Efecto de espadazo del Caballero. Independiente del arma; no colisiona.

const FADE_TIME := 0.32

var sprite: AnimatedSprite2D


func _ready() -> void:
	add_to_group("caballero_slashes")
	z_index = 13
	sprite = get_node_or_null("Sprite") as AnimatedSprite2D
	if sprite == null:
		queue_free()
		return
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.play("slash")
	var tw := create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, FADE_TIME).set_delay(0.05)
	tw.tween_callback(queue_free)
