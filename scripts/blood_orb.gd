extends Area2D
## Orbe de sangre: cura al jugador y nunca supera la vida máxima.

@export var amount := 10.0
var contact_only := false

var _sprite: Sprite2D
var _light: PointLight2D
var _t := 0.0
var _approach_ready := false


func _ready() -> void:
	add_to_group("orbs")
	collision_layer = 0
	collision_mask = 2
	z_index = 4
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 18.0
	shape.shape = circle
	add_child(shape)

	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://Assets/fx/orb.png")
	add_child(_sprite)

	_light = PointLight2D.new()
	_light.texture = preload("res://Assets/fx/light.png")
	_light.color = Color(1.0, 0.18, 0.16)
	_light.energy = 0.55
	_light.texture_scale = 0.35
	add_child(_light)
	_t = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	if _sprite:
		_sprite.position.y = sin(_t * 3.0) * 3.0
		_sprite.rotation = sin(_t * 1.6) * 0.12
	if _light:
		_light.energy = 0.5 + sin(_t * 5.0) * 0.12

	if GameState.health <= 0.0:
		return
	var player := get_tree().get_first_node_in_group("player")
	if player == null or not is_instance_valid(player):
		return
	if contact_only:
		var reach: Vector2 = player.global_position - Vector2(0, 25)
		if reach.distance_to(global_position) >= 24.0:
			_approach_ready = true
		elif _approach_ready:
			_approach_ready = false
			_collect()
		return
	if GameState.health >= GameState.max_health():
		return
	var to_player: Vector2 = player.global_position - global_position
	var dist := to_player.length()
	if dist < 85.0:
		global_position += to_player.normalized() * minf(250.0 * delta, dist)
	if dist < 28.0:
		_collect()


func _collect() -> void:
	if GameState.health >= GameState.max_health():
		return
	if GameState.heal(amount):
		Sfx.play("pickup")
		FX.spark(get_parent(), global_position, Color(1.0, 0.28, 0.28), 12)
		FX.damage_number(get_parent(), global_position + Vector2(0, -18), amount, Color(0.95, 0.35, 0.35))
		queue_free()
