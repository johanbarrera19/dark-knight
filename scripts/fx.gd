class_name FX
extends RefCounted
## Efectos visuales reutilizables: sangre, chispas, estelas y números de daño.

const TEX_DOT := preload("res://Assets/fx/dot.png")
const TEX_DOT_RED := preload("res://Assets/fx/dot_red.png")
const TEX_SLASH := preload("res://Assets/fx/slash.png")
const TEX_SPARK := preload("res://Assets/fx/hit_spark.png")
const TEX_SMOKE := preload("res://Assets/fx/smoke.png")
const TEX_BLOOD := preload("res://Assets/fx/blood_pool.png")
const SOUL_ART := preload("res://Assets/fx/soul_essence.png")


static func soul_icon() -> AtlasTexture:
	var icon := AtlasTexture.new()
	icon.atlas = SOUL_ART
	icon.region = Rect2(0,0,48,48)
	return icon


static func soul_trail(parent: Node2D, from: Vector2, to: Vector2, tint: Color) -> void:
	var spirit := Sprite2D.new()
	spirit.texture = SOUL_ART
	spirit.hframes = 8
	spirit.modulate = tint
	spirit.scale = Vector2.ONE * 0.54
	spirit.z_index = 6
	_spawn(parent,spirit,from)
	var flight := spirit.create_tween().set_parallel()
	flight.tween_property(spirit,"frame",7,0.32)
	flight.tween_property(spirit,"global_position",to,0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	flight.tween_property(spirit,"scale",Vector2.ONE*0.17,0.32)
	flight.chain().tween_callback(spirit.queue_free)


static func particle_count(requested: int) -> int:
	if not GameState.handheld:
		return requested
	var fps := Engine.get_frames_per_second()
	return maxi(2, roundi(requested * (0.48 if fps > 0 and fps < 52 else 0.76)))


static func invocation(parent: Node2D, at: Vector2, row: int, reach: float, duration: float) -> void:
	var flash := Sprite2D.new()
	flash.texture = preload("res://Assets/fx/hero_invocations.png")
	flash.hframes = 8
	flash.vframes = 6
	flash.frame = row*8
	flash.z_index = 5
	_spawn(parent,flash,at)
	flash.scale = Vector2.ONE * reach/260.0
	var motion := flash.create_tween().set_parallel()
	motion.tween_property(flash,"frame",row*8+7,duration)
	motion.tween_property(flash,"scale",Vector2.ONE*reach/96.0,duration)
	motion.tween_property(flash,"modulate:a",0.0,duration*0.4).set_delay(duration*0.6)
	motion.chain().tween_callback(flash.queue_free)


static func skill_motes(parent: Node, at: Vector2, color: Color, style: int, amount := 12) -> void:
	# One short emitter per strike; particle density scales down on mobile.
	var cloud := CPUParticles2D.new()
	# The smoke sheet contains several shapes; drawing it as one particle would
	# expose the whole sheet as a rectangular fragment.
	cloud.texture = TEX_DOT
	cloud.amount = particle_count(amount)
	cloud.lifetime = 0.38 if style in [4, 5] else 0.58
	cloud.one_shot = true
	cloud.explosiveness = 0.88
	cloud.direction = Vector2(1.0 if style in [0, 3, 4, 5] else 0.0, -0.35)
	cloud.spread = 46.0 if style in [4, 5] else 105.0
	cloud.initial_velocity_min = 32.0
	cloud.initial_velocity_max = 104.0 if style == 4 else 76.0
	cloud.gravity = Vector2(0, -30)
	cloud.scale_amount_min = 0.11 if style in [0, 1, 3] else 0.25
	cloud.scale_amount_max = 0.32 if style in [0, 1, 3] else 0.65
	cloud.color = Color(color.r, color.g, color.b, 0.7)
	cloud.z_index = 3
	_spawn(parent, cloud, at)
	cloud.emitting = true
	_cleanup(parent, cloud, cloud.lifetime + 0.12)


static func skill_signature(parent: Node, at: Vector2, facing: int, color: Color, style: int, hit: int) -> void:
	skill_motes(parent, at, color, style, 10 if style == 4 else 15)
	match style:
		3: # Sombra: a dark violet afterimage that disperses behind the blade.
			var shade := color.darkened(0.67)
			shade.a = 0.68
			slash(parent, at - Vector2(facing * 15, 0), facing, shade, 0.52)
		4: # Danza: each of the three cuts traces a distinct direction.
			var streak := Line2D.new()
			streak.width = 2.6
			streak.default_color = Color(color.r, color.g, color.b, 0.86)
			for point in 9:
				var t := float(point) / 8.0
				streak.add_point(Vector2(facing * lerpf(-39, 39, t), sin(t * PI + hit * 1.3) * 16.0))
			_spawn(parent, streak, at)
			var fade := streak.create_tween()
			fade.tween_property(streak, "modulate:a", 0.0, 0.17)
			fade.tween_callback(streak.queue_free)
		5: # Luna: layered crimson crescent, then a brief glow at its tip.
			slash(parent, at, facing, Color(color.r, color.g, color.b, 0.44), 1.02)
			hit_spark(parent, at + Vector2(facing * 28, -8), color)
		_: hit_spark(parent, at + Vector2(facing * 15, 0), color)


static func _spawn(parent: Node, node: Node2D, pos: Vector2) -> void:
	if parent == null or not is_instance_valid(parent):
		node.queue_free()
		return
	parent.add_child(node)
	node.global_position = pos


static func _cleanup(parent: Node, node: Node, delay: float) -> void:
	if parent == null or not is_instance_valid(parent) or not is_instance_valid(node):
		return
	parent.get_tree().create_timer(delay).timeout.connect(node.queue_free)


static func blood(parent: Node, pos: Vector2, direction: float = 0.0, amount: int = 12) -> void:
	var p := CPUParticles2D.new()
	p.texture = TEX_DOT_RED
	p.amount = particle_count(maxi(amount, 4))
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector2(direction if direction != 0.0 else 0.0, -1.0).normalized()
	p.spread = 75.0
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 220.0
	p.gravity = Vector2(0.0, 720.0)
	p.scale_amount_min = 0.35
	p.scale_amount_max = 1.1
	p.color = Color(0.72, 0.08, 0.12, 0.95)
	p.z_index = 5
	_spawn(parent, p, pos)
	p.emitting = true
	_cleanup(parent, p, 1.1)

	if GameState.blood_enabled and randf() < 0.32:
		_ground_blood.call_deferred(parent, pos + Vector2(randf_range(-8, 8), 0))


static func _ground_blood(parent: Node, at: Vector2) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var space := parent.get_viewport().world_2d.direct_space_state
	var floor_hit := _blood_ray(space, at - Vector2(0, 3), at + Vector2(0, 142))
	if floor_hit.is_empty() or floor_hit.normal.y > -0.8 or not floor_hit.collider is StaticBody2D:
		return

	var contact: Vector2 = floor_hit.position
	var half_width := randf_range(11.0, 20.0)
	# Keep both sides within the same elevation at narrow platform edges.
	for attempt in 3:
		var fits := true
		for side in [-1.0, 1.0]:
			var edge := contact + Vector2(side * half_width, 0)
			var hit := _blood_ray(space, edge - Vector2(0, 4), edge + Vector2(0, 5))
			if hit.is_empty() or hit.normal.y > -0.8 or absf(hit.position.y - contact.y) > 2.0:
				fits = false
				break
		if fits:
			var decal := Sprite2D.new()
			decal.texture = TEX_BLOOD
			decal.scale = Vector2(half_width * 2.0, 5.0) / TEX_BLOOD.get_size()
			decal.modulate = Color(0.64, 0.20, 0.25, 0.66)
			decal.flip_h = randf() < 0.5
			decal.z_index = 1
			decal.add_to_group("blood_decals")
			_spawn(floor_hit.collider, decal, contact + Vector2(0, 2))
			var fade := decal.create_tween()
			fade.tween_interval(18.0)
			fade.tween_property(decal, "modulate:a", 0.0, 2.0)
			fade.tween_callback(decal.queue_free)
			return
		half_width *= 0.54


static func _blood_ray(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, 1))


static func spark(parent: Node, pos: Vector2, color: Color = Color(1.0, 0.9, 0.7), amount: int = 10) -> void:
	var p := CPUParticles2D.new()
	p.texture = TEX_DOT
	p.amount = particle_count(maxi(amount, 3))
	p.lifetime = 0.35
	p.one_shot = true
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 190.0
	p.gravity = Vector2(0.0, 300.0)
	p.scale_amount_min = 0.3
	p.scale_amount_max = 0.9
	p.color = color
	p.z_index = 6
	_spawn(parent, p, pos)
	p.emitting = true
	_cleanup(parent, p, 0.7)


static func slash(parent: Node, pos: Vector2, facing: int, color: Color, size: float, angle := -0.22) -> void:
	var s := Sprite2D.new()
	var sc := 0.62 * size
	s.texture = TEX_SLASH
	s.centered = true
	s.flip_h = facing < 0
	s.scale = Vector2(sc, sc)
	s.modulate = Color(color.r, color.g, color.b, 0.92)
	s.rotation = angle * facing
	s.z_index = 4
	_spawn(parent, s, pos)
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector2(sc * 1.3, sc * 1.3), 0.18)
	tw.tween_property(s, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(s.queue_free)


static func skill_arc(parent: Node, pos: Vector2, color: Color, radius: float, height: float, rank: int) -> void:
	var effect := Node2D.new()
	effect.z_index = 4
	var ring := Line2D.new()
	ring.closed = true
	ring.width = 2.0 if rank < 3 else 3.0
	ring.default_color = color
	for point in 32:
		var angle := TAU * point / 32.0
		ring.add_point(Vector2(cos(angle) * radius, sin(angle) * height))
	effect.add_child(ring)
	var halo := ring.duplicate() as Line2D
	halo.width *= 3.0
	halo.default_color = Color(color, 0.24)
	effect.add_child(halo)
	effect.scale = Vector2(0.45, 0.65)
	_spawn(parent, effect, pos)
	var fade := effect.create_tween().set_parallel(true)
	fade.tween_property(effect, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fade.tween_property(effect, "modulate:a", 0.0, 0.26)
	fade.chain().tween_callback(effect.queue_free)


static func dust(parent: Node, pos: Vector2, amount: int = 8) -> void:
	var p := CPUParticles2D.new()
	p.texture = TEX_SMOKE
	p.amount = particle_count(maxi(amount, 3))
	p.lifetime = 0.8
	p.one_shot = true
	p.explosiveness = 0.8
	p.spread = 90.0
	p.direction = Vector2(0.0, -1.0)
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 60.0
	p.gravity = Vector2(0.0, -20.0)
	p.scale_amount_min = 0.08
	p.scale_amount_max = 0.22
	p.color = Color(0.55, 0.5, 0.6, 0.3)
	p.z_index = 3
	_spawn(parent, p, pos)
	p.emitting = true
	_cleanup(parent, p, 1.2)


static func damage_number(parent: Node, pos: Vector2, amount: float, color: Color = Color(1.0, 0.85, 0.6)) -> void:
	var l := Label.new()
	l.text = str(int(round(amount)))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.04))
	l.add_theme_constant_override("outline_size", 3)
	l.z_index = 30
	l.position = pos + Vector2(-12, -26)
	parent.add_child(l)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 22.0, 0.55)
	tw.tween_property(l, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(l.queue_free)


static func hit_spark(parent: Node, pos: Vector2, color: Color = Color(1.0, 0.9, 0.75)) -> void:
	var s := Sprite2D.new()
	s.texture = TEX_SPARK
	s.centered = true
	s.scale = Vector2(randf_range(0.25, 0.45), randf_range(0.25, 0.45))
	s.modulate = color
	s.rotation = randf_range(0.0, TAU)
	s.z_index = 7
	_spawn(parent, s, pos)
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", s.scale * 1.5, 0.14)
	tw.tween_property(s, "modulate:a", 0.0, 0.14)
	tw.chain().tween_callback(s.queue_free)


static func guard(parent: Node, pos: Vector2, facing: int = 1) -> void:
	## Arco de guardia del protagonista al bloquear un ataque.
	var s := Sprite2D.new()
	s.texture = preload("res://Assets/fx/guard_arc.png")
	s.centered = true
	s.flip_h = facing < 0
	s.scale = Vector2(0.5, 0.5)
	s.modulate = Color(0.72, 0.84, 1.0, 0.95)
	s.z_index = 7
	_spawn(parent, s, pos)
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector2(0.72, 0.72), 0.16)
	tw.tween_property(s, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(s.queue_free)
