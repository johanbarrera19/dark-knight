extends Area2D
## Bola de fuego del Caballero. Un solo impacto, sin daño repetido.

const IMPACT_SCENE := preload("res://Scenes/Boss/CaballeroImpact.tscn")

var direction := Vector2.RIGHT
var speed := 260.0
var damage := 18.0
var life := 2.6
var hit := false
var sprite: AnimatedSprite2D


func _ready() -> void:
	add_to_group("caballero_fireballs")
	z_index = 12
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	body_entered.connect(_on_body_entered)
	sprite = get_node_or_null("Sprite") as AnimatedSprite2D
	if sprite != null:
		sprite.play("fly")
	if direction.length() > 0.01:
		rotation = direction.angle()
	if absf(direction.x) < 0.15 and direction.y < 0.0:
		rotation = -PI * 0.5
	elif absf(direction.x) < 0.15 and direction.y > 0.0:
		rotation = PI * 0.5


func _physics_process(delta: float) -> void:
	life -= delta
	global_position += direction.normalized() * speed * delta
	if life <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if hit or body == null:
		return
	if body.is_in_group("player"):
		hit = true
		body.take_damage(damage, global_position, direction.x * 180.0)
		_spawn_impact()
		queue_free()


func _spawn_impact() -> void:
	var impact := IMPACT_SCENE.instantiate()
	get_parent().add_child(impact)
	impact.global_position = global_position
