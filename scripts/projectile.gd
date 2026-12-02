extends Area2D
## Proyectil genérico para bolas de fuego y ondas sísmicas.

var velocity := Vector2.ZERO
var damage := 10.0
var grav := 0.0
var life := 3.0
var texture_path := "res://Assets/fx/fireball.png"
var visual_scale := 1.0
var hurts_player := true
var face_velocity := true
var radius := 10.0

var _sprite: Sprite2D
var _dead := false


func _ready() -> void:
	add_to_group("projectiles")
	collision_layer = 0
	collision_mask = 3
	monitoring = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	add_child(shape)

	_sprite = Sprite2D.new()
	_sprite.texture = load(texture_path)
	_sprite.scale = Vector2(visual_scale, visual_scale)
	add_child(_sprite)
	z_index = 5

	if face_velocity:
		rotation = velocity.angle()
	else:
		rotation = 0.0
		_sprite.flip_h = velocity.x < 0.0

	if texture_path.contains("fireball"):
		Sfx.play_at("traps/flame/active", global_position, 1, -5.0)
		var trail := CPUParticles2D.new()
		trail.texture = preload("res://Assets/fx/dot_red.png")
		trail.amount = FX.particle_count(10)
		trail.lifetime = 0.32
		trail.local_coords = false
		trail.direction = -velocity.normalized()
		trail.spread = 22.0
		trail.initial_velocity_min = 10.0
		trail.initial_velocity_max = 45.0
		trail.gravity = Vector2.ZERO
		trail.scale_amount_min = 0.25
		trail.scale_amount_max = 0.6
		trail.color = Color(1.0, 0.45, 0.15, 0.8)
		trail.z_index = -1
		add_child(trail)
		trail.emitting = true

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	velocity.y += grav * delta
	global_position += velocity * delta
	if face_velocity:
		rotation = velocity.angle()
	life -= delta
	if life <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if _dead:
		return
	if body.is_in_group("player") and hurts_player:
		_dead = true
		body.take_damage(damage, global_position, signf(velocity.x) * 130.0)
		FX.hit_spark(get_parent(), global_position, Color(1.0, 0.65, 0.3))
		Sfx.play_at("traps/arrow/impact", global_position, 3)
		queue_free()
	elif body is StaticBody2D:
		_dead = true
		Sfx.play_at("combat/stone", global_position, 2, -4.0)
		FX.hit_spark(get_parent(), global_position, Color(1.0, 0.6, 0.35))
		queue_free()
