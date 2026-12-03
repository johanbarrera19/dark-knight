extends Node2D
## Connects the original exterior to a contiguous series of districts.
## The original arena is reached from the last district through its far door.

const DATA := preload("res://scripts/expansion/expansion_data.gd")
const ZONE := preload("res://scripts/expansion/expansion_zone.gd")
const SURFACES := preload("res://scripts/level_art_surfaces.gd")
const ZONE_CUES := ["twig", "wood", "breath", "gears"]
const PORTAL_ART := preload("res://scripts/sanctuary_art.gd")

var level: Node2D
var actor: CharacterBody2D
var exploration: Node2D
var zones: Array[Node2D] = []
var side_room: Node2D
var side_bounds := Rect2()
var bounds := Rect2()
var inside := false
var current := -1
var entry := Vector2.ZERO
var approach_exit := Vector2.ZERO
var _base_surface: RefCounted
var _pulse := 0.0
var main_portals: Dictionary = {}


func install(owner_level: Node2D) -> void:
	level = owner_level
	actor = level.player
	exploration = level.exploration
	var plans := DATA.for_circle(level.level_index)
	if plans.is_empty():
		return
	var start_x := DATA.ORIGIN_X
	for plan in plans:
		var zone := ZONE.new()
		add_child(zone)
		zone.route_section = zones.size()
		for slot in plan.foes.size():
			level.register_foe(zone.route_section, str(slot))
		if plan.has("champion"):
			level.register_foe(zone.route_section, "champion")
		zone.install(level, plan, start_x)
		start_x = zone.right
		zones.append(zone)
	bounds = Rect2(DATA.ORIGIN_X, 0, start_x - DATA.ORIGIN_X, DATA.ROWS * DATA.TILE)
	_boundary(bounds.position.x)
	_boundary(bounds.end.x)
	_build_connections()
	_build_side_room()
	if level.level_index >= 4:
		var first: Node2D = zones[0]
		exploration._place_memory(first.foot(5.5))
	_restore()
	if level.level_index >= 4 and current < 0 and GameState.encounter == GameState.Encounter.TRAIL:
		var first := zones.front() as Node2D
		_spawn_at(0, first.start)
		GameState.activate_checkpoint("", 0, first.start)


func _key(tag: String) -> String:
	return "%d:expedition:%s" % [level.level_index, tag]


func _found(tag: String) -> bool:
	return GameState.exploration_flags.has(_key(tag))


func _build_connections() -> void:
	_base_surface = SURFACES.new(level.map_rows)
	var exterior_end: float = level.width * DATA.TILE
	# The marked exit leads into the districts before the guardian is defeated
	# and to the next circle afterwards. The cathedral has a separate arena gate.
	entry = level.exit_area.position
	_boundary(exterior_end)
	if is_instance_valid(level.exit_barrier) and level._boss_ready:
		level.exit_barrier.collision_layer = 0
		level.exit_gate.hide()
		level.gate_label.hide()
	var first: Node2D = zones[0]
	var last: Node2D = zones.back()
	_main_portal(-1, entry, _enter.bind(0, first.start), func() -> bool:
		return level._boss_ready and not level._arena_access and level.can_enter_section(0))
	for index in zones.size() - 1:
		var source: Node2D = zones[index]
		var target: Node2D = zones[index + 1]
		var at: Vector2 = source.foot(float(source.spec.get("portal_column", DATA.width(source.spec) - 2.1)))
		_boundary(source.right)
		_main_portal(index, at, _enter.bind(index + 1, target.start), _can_leave.bind(index))
	if level.level_index < 4:
		_door(first.foot(2.2), "Regresar al sendero", _leave.bind(entry - Vector2(74, 0)))
	_main_portal(zones.size() - 1, last.foot(DATA.width(last.spec) - 2.1), _finish,
		_can_leave.bind(zones.size() - 1))
	approach_exit = last.foot(DATA.width(last.spec) - 3.5)


func _base_foot(x: float) -> Vector2:
	if is_instance_valid(level.guardian_arena) and x < 0:
		return Vector2(x,level.guardian_arena.GROUND)
	var band: Rect2 = _base_surface.terrain_at(floori(x / DATA.TILE))
	return Vector2(clampf(x, band.position.x + 14.0, band.end.x - 14.0), band.position.y)


func _boundary(x: float) -> void:
	var wall := StaticBody2D.new()
	wall.position = Vector2(x, 440)
	wall.add_child(level._rect_shape(Vector2(16, 1200)))
	add_child(wall)


func _door(at: Vector2, title: String, travel: Callable, available := Callable()) -> Node2D:
	var hatch: Node2D = exploration._object("hatch", at)
	hatch.openness = 0.0 if available.is_valid() else 1.0
	hatch.visual.availability = available
	exploration._watch(hatch, title, travel, "", available)
	return hatch


func _main_portal(section: int, at: Vector2, travel: Callable, available: Callable) -> void:
	var marker: Node2D = exploration._object("hatch", at)
	marker.name = "ProgressionPortal"
	var area: Area2D
	if section == -1:
		area = level.exit_area
		_configure_main_visual(marker, func() -> bool:
			return available.call() if level._boss_ready else not level.exit_locked)
	else:
		_configure_main_visual(marker, available)
		area = Area2D.new()
		area.collision_layer = 0
		area.collision_mask = 2
		var aperture := PORTAL_ART.PORTAL_APERTURE
		area.add_child(level._rect_shape(aperture.size, aperture.get_center()))
		marker.add_child(area)
	main_portals[section] = {"marker": marker, "area": area, "travel": travel, "available": available}


func _configure_main_visual(marker: Node2D, available: Callable) -> void:
	marker.visual.progression = true
	marker.visual.availability = available
	marker.visual.openness = float(available.call())


func _can_leave(index: int) -> bool:
	var gate: Node2D = zones[index].get("_gate")
	return level.can_enter_section(index + 1) and (level.level_index < 4 or not is_instance_valid(gate) or gate.opened)


func _check_main_portal() -> bool:
	if not main_portals.has(current):
		return false
	var portal: Dictionary = main_portals[current]
	if not portal.area.overlaps_body(actor):
		return false
	# Physics overlap lists can still contain the character during a same-tick
	# respawn or teleport. Require its current collider to touch the aperture.
	if not exploration.portal_touches_actor(portal.marker):
		return false
	if not portal.available.call():
		if level._boss_ready and not level._arena_access:
			level.warn_locked()
		return false
	portal.marker.visual.pulse()
	Sfx.play("interactions/portal_open")
	portal.travel.call()
	return true


func _build_side_room() -> void:
	var plan := DATA.pocket(level.level_index)
	var source: Node2D = zones[plan.owner]
	var entrance: Vector2 = source.foot(plan.entrance[0], plan.entrance[1])
	side_room = ZONE.new()
	add_child(side_room)
	side_room.install(level, plan, bounds.end.x + 1392.0)
	side_bounds = Rect2(side_room.left, 0, side_room.right - side_room.left, bounds.size.y)
	_boundary(side_bounds.position.x)
	_boundary(side_bounds.end.x)
	var mouth := _door(entrance, "Descender a " + String(plan.name), _enter.bind(zones.size(), side_room.start))
	var unlocked: bool = GameState.exploration_flags.has(exploration._id(source.niche_tag(plan.niche) + "_wall"))
	_show_door(mouth, unlocked)
	source.niche_opened.connect(func(index: int):
		if index == int(plan.niche):
			_show_door(mouth, true)
	)
	_door(side_room.start, "Regresar a " + String(source.spec.name), _enter.bind(plan.owner, entrance))


func _show_door(door: Node2D, shown: bool) -> void:
	door.visible = shown
	if shown:
		door.openness = 0.0
		door.animate_open()


func _restore() -> void:
	var saved := GameState.zone_id
	var returning_to_altar := GameState.retry_at_sanctuary
	var section := GameState.checkpoint_section
	var resume_checkpoint: bool = returning_to_altar or (level.level_index >= 4 and saved.is_empty())
	if resume_checkpoint and section >= 0 and section < zones.size() and level.can_enter_section(section):
		_spawn_at(section, _restored_checkpoint(section))
		return
	for i in zones.size():
		var zone: Node2D = zones[i]
		if not level.can_enter_section(i):
			break
		if (returning_to_altar or saved.is_empty() or zone.spec.id == saved) and zone.altar.is_finite() and GameState.sanctuary == exploration._id(zone.altar_tag()):
			_spawn_at(i, zone.altar)
			return
	# An exterior altar was already restored by level_exploration.install().
	if returning_to_altar:
		return
	for i in zones.size():
		var zone: Node2D = zones[i]
		if not level.can_enter_section(i):
			break
		if zone.spec.id == saved:
			_spawn_at(i, zone.start)
			return
	if saved == side_room.spec.id and level.can_enter_section(int(side_room.spec.owner)):
		_spawn_at(zones.size(), side_room.start)
		return
	GameState.zone_id = ""


func _restored_checkpoint(index: int) -> Vector2:
	var zone: Node2D = zones[index]
	if zone.altar.is_finite() and GameState.sanctuary == exploration._id(zone.altar_tag()):
		return zone.altar
	return GameState.checkpoint_position


func _spawn_at(index: int, at: Vector2) -> void:
	_apply_location(index, at, false)
	actor.position = at - Vector2(0, 3)
	actor.invuln = maxf(actor.invuln, 1.0)
	actor.set_camera_limits(_camera_bounds(index))


func _enter(index: int, at: Vector2) -> void:
	if GameState.transitioning:
		return
	var target := int(side_room.spec.owner) if index == zones.size() else index
	if not level.can_enter_section(target):
		level.warn_locked()
		return
	var advancing := index >= 0 and index < zones.size() and index > current
	await exploration._travel(at - Vector2(0, 2), false, _camera_bounds(index), _apply_location.bind(index, at), advancing)
	if advancing and is_instance_valid(level):
		GameState.activate_checkpoint("", index, at)
	else:
		GameState.save_game()


func _leave(at: Vector2, quick_phase := false) -> void:
	if GameState.transitioning:
		return
	await exploration._travel(at - Vector2(0, 2), false, Rect2(), _apply_location.bind(-1, at), quick_phase)
	GameState.save_game()


func _finish() -> void:
	if not _can_leave(zones.size() - 1):
		level.warn_locked()
		return
	if level._boss_ready:
		level._arena_access = true
		GameState.encounter = GameState.Encounter.CHECKPOINT
	var entrance := _base_foot(level._boss_trigger_x + 24.0)
	await exploration._travel(entrance - Vector2(0, 2), false, Rect2(),
		func():
			_apply_location(-1, entrance)
			level._begin_arena()
	, true)


func _apply_location(index: int, at: Vector2, announce := true) -> void:
	inside = index >= 0
	level.entities.process_mode = Node.PROCESS_MODE_DISABLED if inside else Node.PROCESS_MODE_INHERIT
	level.get("_art").set_expansion_span(_camera_bounds(index) if inside else Rect2(), index == zones.size())
	if inside:
		current = index
		var zone := _section(index)
		level._art.set_district_palette(zone.spec.mood)
		GameState.zone_id = zone.spec.id
		update_soundscape()
		for section in zones:
			section.prepare_view(at.x)
		side_room.prepare_view(at.x)
		if announce:
			exploration._notify(zone.spec.name)
	else:
		level._art.set_district_palette("")
		current = -1
		GameState.zone_id = ""
		update_soundscape()
		for zone in zones:
			zone.sleep()
		side_room.sleep()


func tick(delta: float) -> void:
	if zones.is_empty() or not is_instance_valid(actor) or actor.dead:
		return
	if GameState.transitioning or exploration.underground:
		return
	if _check_main_portal() or not inside:
		return
	if actor.global_position.y > _camera_bounds(current).end.y + 42.0:
		actor.die_in_void()
		return
	_pulse -= delta
	if _pulse > 0.0:
		return
	_pulse = .10
	for section in zones:
		section.tick(actor, .10)
	side_room.tick(actor, .10)


func _section(index: int) -> Node2D:
	return side_room if index == zones.size() else zones[index]


func _camera_bounds(index: int) -> Rect2:
	if index == zones.size():
		return side_bounds
	if level.level_index >= 4:
		var zone := zones[index]
		return Rect2(zone.left, 0, zone.right - zone.left, bounds.size.y)
	return bounds


func update_soundscape() -> void:
	Sfx.set_area_mood(_section(current).spec.mood if inside else "")
