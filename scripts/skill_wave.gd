extends Node2D
## Blade wave with swept contact against enemy bodies and terrain.

const STRIKE := preload("res://scripts/combat_strike.gd")
const POWER_SPRITE := preload("res://scripts/power_sprite.gd")
const SPEED := 540.0

var direction := 1
var distance := 0.0
var damage := 0.0
var color := Color.WHITE
var extent := Vector2(20, 50)
var rank := 1
var stop_on_hit := false
var art: Texture2D
var audio_id := ""
var _hits: Dictionary = {}
var _shape := RectangleShape2D.new()
var _age := 0.0
var _duration := 0.0
var _contacts_shown := 0


func _ready() -> void:
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_duration = maxf(distance / SPEED, .01)


func _physics_process(delta: float) -> void:
	var start := global_position
	var world := get_world_2d().direct_space_state
	var step := minf(distance, SPEED * delta)
	var edge := start + Vector2(direction * step, 0)
	var wall := STRIKE.terrain_between(world, start, edge)
	if not wall.is_empty():
		edge = wall.position
	var targets := _targets_along(world, start, edge)
	if stop_on_hit and not targets.is_empty():
		var safe := start
		var impact := edge
		# The swept rectangle grows from the launch point of this step. Find
		# the earliest body overlap, even when several bodies cross this step.
		for iteration in 8:
			var midpoint := (safe + impact) * 0.5
			var contacts := _targets_along(world, start, midpoint)
			if contacts.is_empty():
				safe = midpoint
			else:
				impact = midpoint
				targets = contacts
		targets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return absf(a.collider.global_position.x - start.x) < absf(b.collider.global_position.x - start.x))
		var target: Node2D = targets[0].collider
		if STRIKE.hit(get_parent(), target, start, damage, 135.0 * direction, color, _hits, false, audio_id):
			var contact := impact + Vector2(direction * extent.x * 0.45, 0)
			POWER_SPRITE.flash(get_parent(), art, contact, extent.y * 1.34, direction, .26, 7, 11, .96, true)
			FX.hit_spark(get_parent(), contact, color.lightened(0.26))
			FX.spark(get_parent(), contact, color, 8 if GameState.handheld else 16)
			GameState.shake(3.0)
			GameState.controller.rumble(0.19, 0.09)
			GameState.hitstop(0.028)
			hide()
			set_physics_process(false)
			queue_free()
			return
	for overlap in targets:
		var target: Node2D = overlap.collider
		var contact := Vector2(target.global_position.x, start.y)
		if STRIKE.hit(get_parent(), target, start, damage, 135.0 * direction, color, _hits, false, audio_id):
			if _contacts_shown < (1 if GameState.handheld else 3):
				POWER_SPRITE.flash(get_parent(), art, contact, extent.y * 1.12, direction, .21, 7, 11, .82, true)
				_contacts_shown += 1
	global_position = edge
	distance -= step
	_age += delta
	queue_redraw()
	if not wall.is_empty() or distance < 0.1:
		if not audio_id.is_empty():
			Sfx.power(audio_id, "fade", edge, 1, -5.0)
		POWER_SPRITE.flash(get_parent(), art, edge - Vector2(direction * 12, 0),
			extent.y * (1.36 if rank >= 3 else 1.22), direction, .25, 8, 11, .68)
		queue_free()


func _targets_along(world: PhysicsDirectSpaceState2D, start: Vector2, edge: Vector2) -> Array[Dictionary]:
	_shape.size = Vector2(absf(edge.x - start.x) + extent.x, extent.y)
	var targets: Array[Dictionary] = []
	for overlap in STRIKE.targets(world, (start + edge) * 0.5, _shape):
		var target: Node2D = overlap.collider
		var contact := Vector2(target.global_position.x, start.y)
		if not target.get("dead") and target.has_method("take_damage") and STRIKE.terrain_between(world, start, contact).is_empty():
			targets.append(overlap)
	return targets


func _draw() -> void:
	if art == null:
		return
	var frame := clampi(4 + floori(_age / _duration * 5.0), 4, 8)
	var size := POWER_SPRITE.CELL * (extent.y * 1.95 / POWER_SPRITE.CELL.x)
	# The sprite sheet anchors the tip at the right edge of each cell.
	draw_set_transform(Vector2.ZERO, 0, Vector2(direction, 1))
	draw_texture_rect_region(art, Rect2(Vector2(-size.x * .89, -size.y * .5), size),
		POWER_SPRITE.source(frame), Color(1.0, 1.0, 1.0, .86))
