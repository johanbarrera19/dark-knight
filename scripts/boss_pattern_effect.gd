extends Node2D

const VISUAL := preload("res://scripts/boss_attack_visual.gd")
const GROUNDED := ["mark", "portals", "storm", "vault", "goldfall", "spires", "geyser"]

var mode := "mark"
var sigil_row := 0
var element := "guardian"
var enemy: Node2D
var player: CharacterBody2D
var tint := Color("#e35762")
var speed := Vector2.ZERO
var arena := Vector2.ZERO
var damage := 16.0
var radius := 32.0
var warning := 0.55
var lifetime := 1.6
var age := 0.0
var hit := false
var ignited := false
var art_offset := Vector2.ZERO


func _ready() -> void:
	z_index = 5
	material = VISUAL.GLOW_MATERIAL
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _physics_process(delta: float) -> void:
	if not is_instance_valid(enemy) or not enemy.active or not is_instance_valid(player) or player.dead:
		queue_free()
		return
	age += delta
	if mode in GROUNDED:
		if age >= warning and not ignited:
			ignited = true
			FX.spark(get_parent(), global_position - Vector2(0, 12), tint, 13)
			enemy.voice_at("burst", global_position, "cast", 2, -4.0)
		if ignited and not hit and age < warning + 0.18:
			var offset := player.global_position - global_position
			if absf(offset.x) < radius and offset.y <= 8 and offset.y > (-115.0 if mode in ["portals", "storm", "goldfall", "spires", "geyser"] else -39.0):
				hit = true
				player.take_damage(damage, global_position, 0, false)
	else:
		if mode == "spirits" and age < 0.8:
			speed = speed.lerp(global_position.direction_to(player.global_position - Vector2(0, 32)) * 205, delta * 1.4)
		if mode == "venom":
			speed.y += delta * 70
		elif mode == "rock":
			speed.y += delta * 250
		var next := global_position + speed * delta
		if mode == "wave":
			var feet := _surface_at(next + Vector2(0, 18))
			if feet == Vector2.INF:
				queue_free()
				return
			next.y = feet.y - 18
		var barrier := PhysicsRayQueryParameters2D.create(global_position, next, 1)
		var contact := get_world_2d().direct_space_state.intersect_ray(barrier)
		if not contact.is_empty():
			if mode == "venom" and contact.normal.y < -0.5:
				global_position = contact.position
				mode = "mark"
				art_offset = Vector2.ZERO
				radius = 21
				warning = 0.45
				age = 0
				queue_redraw()
				return
			_burst(contact.position)
			queue_free()
			return
		var torso := player.global_position - Vector2(0, 35)
		var point := Geometry2D.get_closest_point_to_segment(torso, global_position, next)
		var offset := (torso - point).abs()
		if offset.x < radius + 13.0 and offset.y < radius + 22.0:
			player.take_damage(damage, global_position, 0, mode != "bolt")
			_burst(point)
			queue_free()
			return
		global_position = next
	if age >= lifetime or global_position.x < arena.x - 8 or global_position.x > arena.y + 8:
		queue_free()
	queue_redraw()


func _surface_at(feet: Vector2) -> Vector2:
	var ray := PhysicsRayQueryParameters2D.create(feet - Vector2(0, 31), feet + Vector2(0, 38), 1)
	var ground := get_world_2d().direct_space_state.intersect_ray(ray)
	return ground.get("position", Vector2.INF)


const FLIGHT := [
	preload("res://Assets/boses/acheron/projectile.png"),
	preload("res://Assets/boses/minos/projectile.png"),
	preload("res://Assets/boses/cerbero/projectile.png"),
	preload("res://Assets/boses/pluton/projectile.png")
]
const BOLT := preload("res://Assets/fx/bolt_ribbon.png")


func _ground_shape() -> String:
	match mode:
		"portals":
			return "vortex"
		"storm":
			return "beam" if element == "inquisitor" else "lightning"
		"vault":
			return "stone"
		"goldfall":
			return "bloodfall" if element == "countess" else "beam"
		"geyser":
			return {"flegias":"soul","inquisitor":"flame","minotaur":"stone"}.get(element, "flame")
		"spires":
			return {"guardian": "soul", "countess": "crystal", "cerberus": "flame", "king": "crystal"}.get(element, "stone")
	return {"guardian": "soul", "countess": "crystal", "cerberus": "flame", "king": "stone", "venom": "pool", "inquisitor": "flame", "flegias": "soul", "minotaur": "stone"}.get(element, "stone")


func _burst(at: Vector2) -> void:
	enemy.voice_at("burst", at, "cast", 3, -3.0)
	var shape := "shadow" if mode == "night" else "flash"
	VISUAL.emit(get_parent(), at, shape, element, radius * 1.8, 1, 0.30)
	FX.spark(get_parent(), at, tint, 7)


func _draw() -> void:
	if mode in GROUNDED:
		if ignited:
			var duration := 0.52 if element != "venom" else 0.68
			var progress := clampf((age - warning) / duration, 0.0, 1.0)
			VISUAL.ground(self, _ground_shape(), element, radius, progress, 1.0)
		else:
			var progress := clampf(age / maxf(warning, 0.01), 0.0, 1.0)
			VISUAL.warning_ring(self, radius, age, progress, element)
			if mode == "goldfall":
				var approach := smoothstep(0.52, 1.0, progress)
				var frame := posmod(int(age * 26), 8)
				draw_texture_rect_region(BOLT, Rect2(-10, -156 + approach * 124, 20, 35),
					Rect2(frame * 128, 0, 128, 96), Color(tint.lightened(0.48), approach * 0.84))
		return
	var opacity := smoothstep(0.0, 0.055, age) * (1.0 - smoothstep(lifetime - 0.2, lifetime, age))
	var origin := art_offset * (1.0 - smoothstep(0.0, 0.12, age))
	var travel := int(age * 28) % 12
	if mode == "wave":
		draw_set_transform(origin, 0, Vector2(signf(speed.x), 1))
		VISUAL.wave(self, element, radius, age, opacity)
		return
	draw_set_transform(origin, speed.angle())
	if mode in ["rock", "ice_shard"]:
		draw_set_transform(origin, age * 13.0)
		var outline := PackedVector2Array([Vector2(-13,-4), Vector2(-6,-12), Vector2(5,-9),
			Vector2(12,-3), Vector2(8,9), Vector2(-5,11)])
		draw_colored_polygon(outline, Color("#a6d8ed") if mode == "ice_shard" else Color("#392b35"))
		draw_polyline(outline, Color(tint, opacity), 2.0, true)
		return
	if VISUAL.projectile(self, element, radius, age, opacity):
		VISUAL.flight(self, element, radius, age, opacity * 0.40)
		return
	VISUAL.flight(self, element, radius, age, opacity)
	var row: int = {"venom": 1, "night": 2}.get(element, 0)
	draw_texture_rect_region(FLIGHT[sigil_row], Rect2(-42, -23, 61, 46),
		Rect2(travel * 128, row * 128, 128, 128), Color(1, 1, 1, opacity))
