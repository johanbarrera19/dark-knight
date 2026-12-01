extends Node2D
## Animación de impacto de la bola de fuego, tomada de caballero.png.

var sprite: Sprite2D


func _ready() -> void:
	add_to_group("caballero_impacts")
	z_index = 14
	sprite = get_node_or_null("Sprite") as Sprite2D
	if sprite == null:
		queue_free()
		return
	var tw := create_tween()
	tw.tween_property(sprite, "scale", Vector2(1.05, 1.05), 0.18).from(Vector2(0.55, 0.55))
	tw.parallel().tween_property(sprite, "modulate:a", 0.0, 0.36)
	tw.tween_callback(queue_free)
