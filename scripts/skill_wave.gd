extends Node2D
## Short-lived piercing blade wave that stops at terrain.

const STRIKE := preload("res://scripts/combat_strike.gd")
const SPEED := 540.0

var direction := 1
var distance := 0.0
var damage := 0.0
var color := Color.WHITE
var extent := Vector2(20, 50)
var rank := 1
var style := 0
var _hits: Dictionary = {}
var _shape := RectangleShape2D.new()
var _age := 0.0
var _trail_clock := 0.0


func _ready() -> void:
	z_index = 4
	FX.skill_motes(get_parent(), global_position, color, style, 7)


func _physics_process(delta: float) -> void:
	var start := global_position
	var world := get_world_2d().direct_space_state
	var step := minf(distance, SPEED * delta)
	var edge := start + Vector2(direction * step, 0)
	var wall := STRIKE.terrain_between(world, start, edge)
	if not wall.is_empty():
		edge = wall.position
	_shape.size = Vector2(absf(edge.x - start.x) + extent.x, extent.y)
	for overlap in STRIKE.targets(world, (start + edge) * 0.5, _shape):
		var target: Node2D = overlap.collider
		var contact := Vector2(target.global_position.x, start.y)
		if STRIKE.terrain_between(world, start, contact).is_empty():
			if STRIKE.hit(get_parent(), target, start, damage, 135.0 * direction, color, _hits):
				FX.invocation(get_parent(),contact,style,extent.y,0.22)
				FX.skill_signature(get_parent(), contact, direction, color, style, 0)
	global_position = edge
	distance -= step
	_age += delta
	_trail_clock -= delta
	if _trail_clock <= 0.0:
		_trail_clock = 0.075 if not GameState.handheld else 0.14
		FX.skill_motes(get_parent(), edge - Vector2(direction * 14, 0), color, style, 4)
	queue_redraw()
	if not wall.is_empty() or distance < 0.1:
		FX.spark(get_parent(), edge, color, 4 if rank < 3 else 8)
		queue_free()


const RIBBON := preload("res://Assets/fx/hero_invocations.png")

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(direction,1))
	draw_texture_rect_region(RIBBON, Rect2(-46,-extent.y*0.7,78,extent.y*1.4), Rect2((int(_age*24)%8)*96,style*80,96,80), Color(color.r, color.g, color.b, 0.86))
