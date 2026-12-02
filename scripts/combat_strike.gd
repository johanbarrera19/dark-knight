extends RefCounted

const TARGET_MASK := 4
const TERRAIN_MASK := 1


static func terrain_between(world: PhysicsDirectSpaceState2D, origin: Vector2, target: Vector2) -> Dictionary:
	if origin.is_equal_approx(target):
		return {}
	var ray := PhysicsRayQueryParameters2D.create(origin, target, TERRAIN_MASK)
	ray.hit_from_inside = true
	return world.intersect_ray(ray)


static func targets(world: PhysicsDirectSpaceState2D, center: Vector2, rect: RectangleShape2D) -> Array[Dictionary]:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = rect
	query.transform = Transform2D(0.0, center)
	query.collision_mask = TARGET_MASK
	return world.intersect_shape(query, 24)


static func hit(parent: Node, target: Node2D, origin: Vector2, damage: float, force: float, color: Color, hits: Dictionary, heavy := false, power := "") -> bool:
	if not is_instance_valid(target) or not target.has_method("take_damage") or hits.has(target.get_instance_id()):
		return false
	hits[target.get_instance_id()] = true
	var prior_hp: Variant = target.get("hp")
	target.set_meta("audio_guard_contact", false)
	target.take_damage(damage, origin, force)
	if GameState.selected_character == GameState.KAEL:
		var contact := Sprite2D.new()
		contact.texture = preload("res://Assets/kael/katana_contact.png")
		contact.hframes = 12
		contact.scale = Vector2.ONE * (0.82 if heavy else 0.6)
		contact.z_index = 5
		parent.add_child(contact)
		contact.global_position = target.global_position + Vector2(0,-42)
		var glow := contact.create_tween()
		glow.tween_property(contact,"frame",11,0.24)
		glow.tween_callback(contact.queue_free)
	FX.spark(parent, target.global_position + Vector2(0, -42), color, 7)
	FX.damage_number(parent, target.global_position + Vector2(0, -66), damage, color)
	if not target.get_meta("audio_guard_contact", false) and (prior_hp == null or target.get("hp") < prior_hp):
		if not power.is_empty():
			Sfx.power(power, "contact", target.global_position, 4)
		elif target.is_in_group("boss") or target.get("enemy_type") == 0:
			Sfx.play_at("combat/armor", target.global_position, 4)
		else:
			Sfx.hero("heavy" if heavy else "impact", target.global_position, 4)
	return true
