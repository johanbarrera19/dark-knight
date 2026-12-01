extends Node2D
## Connects the original exterior to a contiguous series of districts.
## The original arena is reached from the last district through its far door.

const DATA := preload("res://scripts/expansion/expansion_data.gd")
const ZONE := preload("res://scripts/expansion/expansion_zone.gd")
const SURFACES := preload("res://scripts/level_art_surfaces.gd")
const ZONE_CUES := ["twig", "wood", "breath", "gears"]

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
var _last_safe := Vector2.ZERO
var _pulse := 0.0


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
		zone.install(level, plan, start_x)
		start_x = zone.right
		zones.append(zone)
	bounds = Rect2(DATA.ORIGIN_X, 0, start_x - DATA.ORIGIN_X, DATA.ROWS * DATA.TILE)
	_boundary(bounds.position.x)
	_boundary(bounds.end.x)
	_build_connections()
	_build_side_room()
	_restore()


func _key(tag: String) -> String:
	return "%d:expedition:%s" % [level.level_index, tag]


func _found(tag: String) -> bool:
	return GameState.exploration_flags.has(_key(tag))


func _build_connections() -> void:
	_base_surface = SURFACES.new(level.map_rows)
	var exterior_end: float = level.width * DATA.TILE
	entry = _base_foot(exterior_end - 1.0)
	entry.x = exterior_end - 25.0
	_boundary(exterior_end)
	if is_instance_valid(level.exit_barrier) and level._boss_ready:
		level.exit_barrier.collision_layer = 0
		level.exit_gate.hide()
		level.gate_label.hide()
	var first: Node2D = zones[0]
	var last: Node2D = zones.back()
	_door(first.foot(2.2), "Regresar al sendero", _leave.bind(entry - Vector2(18, 0)))
	_door(last.foot(DATA.width(last.spec) - 2.1), "Entrar al recinto del jefe", _finish, func() -> bool: return level.can_enter_section(zones.size()))

	approach_exit = last.foot(DATA.width(last.spec) - 3.5)
	# Preserve the unlockable return shortcut without bypassing phase two.
	_link(0, 1, "main_route")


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
	var art: Node2D = level.get("_art")
	var frame: Sprite2D = art.place_prop("arch", at + Vector2(0, 2), 135.0, -3, .92)
	frame.z_as_relative = false
	frame.z_index = -3
	var hatch: Node2D = exploration._object("hatch", at)
	hatch.z_as_relative = false
	hatch.z_index = -2
	hatch.scale = Vector2.ONE * .82
	hatch.set_meta("portal_frame", frame)
	hatch.openness = 1.0
	exploration._watch(hatch, title, travel, "", available)
	return hatch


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
	door.get_meta("portal_frame").visible = shown


func _link(earlier: int, later: int, tag: String) -> void:
	var start: Node2D = zones[earlier]
	var end: Node2D = zones[later]
	var near_at: Vector2 = start.foot(7.6)
	var far_column: float = end.spec.get("shortcut", DATA.width(end.spec) - 6.5)
	var far_at: Vector2 = end.foot(far_column)
	var earlier_door := _door(near_at, "Usar el atajo hacia " + String(end.spec.name), _enter.bind(later, far_at - Vector2(30, 0)))
	var later_door := _door(far_at, "Retomar " + String(start.spec.name), _enter.bind(earlier, near_at + Vector2(32, 0)))
	var lever: Node2D = exploration._object("lever", far_at - Vector2(55, 0))
	_show_door(earlier_door, _found(tag))
	_show_door(later_door, _found(tag))
	lever.visible = not _found(tag)
	exploration._watch(lever, "Desbloquear atajo", func():
		if GameState.claim_discovery(_key(tag)):
			lever.animate_open()
			lever.hide()
			_show_door(earlier_door, true)
			_show_door(later_door, true)
			Sfx.play_at("interactions/shortcut", lever.global_position, 3)
			exploration._notify("Atajo hacia " + String(start.spec.name) + " abierto.")
	)


func _restore() -> void:
	var saved := GameState.zone_id
	var returning_to_altar := GameState.retry_at_sanctuary
	if returning_to_altar and GameState.checkpoint_section >= 0 and GameState.checkpoint_section < zones.size():
		_spawn_at(GameState.checkpoint_section, GameState.checkpoint_position)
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


func _leave(at: Vector2) -> void:
	if GameState.transitioning:
		return
	await exploration._travel(at - Vector2(0, 2), false, Rect2(), _apply_location.bind(-1, at))
	GameState.save_game()


func _finish() -> void:
	if not level.can_enter_section(zones.size()):
		level.warn_locked()
		return
	if level._boss_ready:
		level._arena_access = true
		GameState.encounter = GameState.Encounter.CHECKPOINT
	await _leave(_base_foot(level._boss_trigger_x + 24.0))
	if is_instance_valid(level) and level._boss_ready and not level._arena_started:
		level._begin_arena()


func _apply_location(index: int, at: Vector2, announce := true) -> void:
	inside = index >= 0
	level.entities.process_mode = Node.PROCESS_MODE_DISABLED if inside else Node.PROCESS_MODE_INHERIT
	_last_safe = at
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
	var x := actor.global_position.x
	if not inside:
		if level._boss_ready and not level._arena_access and x >= entry.x and actor.position.y <= entry.y + 24.0:
			if level.can_enter_section(0):
				_enter(0, zones[0].start)
			else:
				level.warn_locked()
		return
	if current == 0:
		if x >= zones[0].right - 15.0 and actor.position.y < bounds.end.y:
			if level.can_enter_section(1):
				_enter(1, zones[1].start)
				return
			else:
				level.warn_locked()
	var selected := _zone_at(x)
	if selected > current and selected < zones.size() and not level.can_enter_section(selected):
		x = zones[current].right - 2.0
		actor.position.x = x
		actor.velocity.x = minf(actor.velocity.x, 0.0)
		level.warn_locked()
		selected = current
	if selected != current and (x >= _section(selected).left + 40.0 if selected > current else x <= _section(current).left - 40.0):
		current = selected
		level._art.set_district_palette(_section(selected).spec.mood)
		GameState.zone_id = _section(selected).spec.id
		update_soundscape()
		GameState.save_game()
		exploration._notify(_section(selected).spec.name)
		Sfx.play_at("ambience/%s/%s" % [level.theme_name, ZONE_CUES[level.level_index]], actor.global_position + Vector2(115, -28), 1, -7.0)
	var zone := _section(current)
	var ground := DATA.ground(zone.spec, floori((x - zone.left) / DATA.TILE))
	if actor.is_on_floor() and ground > 0 and absf(actor.position.y - ground * DATA.TILE) < 3.0:
		_last_safe = actor.position
	if actor.global_position.y > bounds.end.y + 42.0:
		actor.fall_respawn(_last_safe - Vector2(0, 4))
	_pulse -= delta
	if _pulse > 0.0:
		return
	_pulse = .10
	for section in zones:
		section.tick(actor, .10)
	side_room.tick(actor, .10)


func _zone_at(x: float) -> int:
	if x >= side_bounds.position.x - 4.0:
		return zones.size()
	for i in zones.size():
		if x < zones[i].right:
			return i
	return zones.size() - 1


func _section(index: int) -> Node2D:
	return side_room if index == zones.size() else zones[index]


func _camera_bounds(index: int) -> Rect2:
	return side_bounds if index == zones.size() else bounds


func update_soundscape() -> void:
	Sfx.set_area_mood(_section(current).spec.mood if inside else "")
