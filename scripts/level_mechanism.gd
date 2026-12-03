extends Node2D
## Mecanismos locales. El director de eventos conserva solo los resultados permanentes.

const WORN := preload("res://scripts/world_interaction_art.gd")

var body: AnimatableBody2D
var collider: CollisionShape2D
var texture: Texture2D
var tint := Color("#a28a69")
var travel := Vector2.ZERO
var moving := false
var gate := false
var width := 88.0
var height := 12.0
var clock := 0.0
var opened := false
var _motion: Tween
var _player: Node2D


func _ready() -> void:
	body = AnimatableBody2D.new()
	body.set_meta("audio_surface", "metal")
	body.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, height)
	collider = CollisionShape2D.new()
	collider.shape = shape
	collider.position.y = -height * 0.5 if gate else height * 0.5
	collider.one_way_collision = not gate
	body.add_child(collider)
	add_child(body)
	var visual := Node2D.new()
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual.draw.connect(func():
		if gate:
			var face_width := maxf(34.0, width + 10.0)
			var art_height := minf(height, 143.0)
			visual.draw_texture_rect_region(WORN.atlas(GameState.level_index), Rect2(-face_width * 0.5, -art_height, face_width, art_height),
				WORN.region(WORN.Part.GATE, GameState.level_index))
		elif texture:
			visual.draw_texture_rect(texture, Rect2(-width * 0.5, 0.0, width, 27.0), false, tint)
		else:
			visual.draw_rect(Rect2(-width * 0.5, 0, width, height), tint)
	)
	body.add_child(visual)
	set_physics_process(moving)
	if moving:
		queue_redraw()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(_player) or _player.global_position.distance_to(global_position) > 760.0:
		return
	var previous_turn := floori(clock * 1.54 / PI)
	clock += delta
	body.position = travel * (0.5 - 0.5 * cos(clock * 1.54))
	if floori(clock * 1.54 / PI) != previous_turn:
		Sfx.play_at("interactions/platform", body.global_position, 1, -6.0)


func set_open(value: bool, animate := true) -> void:
	if opened == value and animate:
		return
	opened = value
	collider.set_deferred("disabled", value)
	if _motion:
		_motion.kill()
	var offset := -minf(height,145.0) - 12.0 if value else 0.0
	if animate:
		Sfx.play_at("interactions/gate", global_position, 2)
		_motion = create_tween()
		_motion.tween_property(body, "position:y", offset, 0.48)
		_motion.parallel().tween_property(body, "modulate:a", 0.0 if value else 1.0, 0.48)
	else:
		body.position.y = offset
		body.modulate.a = 0.0 if value else 1.0
