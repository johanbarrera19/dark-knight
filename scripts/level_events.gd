extends Node2D

const MECHANISM := preload("res://scripts/level_mechanism.gd")
const ENEMY := preload("res://Scenes/Enemies/Enemy.tscn")
const GATE := preload("res://Assets/world/castle/gate.png")
const SMOKE := preload("res://Assets/fx/smoke.png")
const TILE := 48.0

var level: Node2D
var hero: CharacterBody2D
var exploration: Node2D
var entrance := Vector2.ZERO
var wave_points: Array[Vector2]
var cast_points: Array[Node2D]
var scheduled: Array[Node2D]
var spawned: Array[Node2D]
var vents: Array[Node2D]
var levers: Array[Node2D]
var ambush_gate: Node2D
var treasure_gate: Node2D
var lift: Node2D
var next_wave := 0
var wave_limit := 0
var step_count := 0
var clock := 0.0
var started := false
var resolved := false
var triggered := 0
var event_title := ""
var _pattern_clock := 0.0
var _tint := Color.WHITE
var _light: CanvasModulate


func install(owner_level: Node2D) -> void:
	level = owner_level
	hero = level.player
	exploration = level.exploration
	_light = _canvas_tint()
	_tint = _light.color
	resolved = GameState.exploration_flags.has(_key("event"))
	match level.level_index:
		0: _limbo()
		1: _village()
		2: _gula()
		3: _avarice()
	if wave_limit > 0:
		for wave in wave_limit:
			for side in wave_points.size():
				level.register_foe(-1, _wave_slot(wave, side))
		# A prior reward claim is independent of kills in this attempt.
		resolved = _waves_cleared()
	set_physics_process(not resolved)

func _wave_slot(wave: int, side: int) -> String:
	return "wave_%d_%d" % [wave, side]

func _waves_cleared() -> bool:
	for wave in wave_limit:
		for side in wave_points.size():
			if not GameState.exploration_flags.has(level.section_key(-1) + _wave_slot(wave, side)):
				return false
	return true


func _key(tag: String) -> String:
	if tag in ["vault", "valve"]:
		return exploration._id("stage6_" + tag)
	return "%d:stage6:%s" % [level.level_index, tag]


func _at(x: float, y: float) -> Vector2:
	return Vector2(x, y) * TILE


func _canvas_tint() -> CanvasModulate:
	for node in level.get_children():
		if node is CanvasModulate:
			return node
	return null


func _limbo() -> void:
	event_title = "Las ramas crujen sobre el sendero"
	entrance = _at(12.5, 15)
	cast_points.append(level.place_trap("block", _at(14.15, 15), 10, {"controlled": true, "motif": "branch"}))
	level.place_trap("collapse", _at(9.8, 11.58), 0, {"motif": "bridge"})
	level.place_trap("spikes", _at(72.15, 15), 9, {"concealed": true, "affects_enemies": true})


func _village() -> void:
	event_title = "Las contraventanas golpean. Algo sale de las casas"
	entrance = _at(57.6, 15)
	wave_points.assign([_at(54.8, 15), _at(63.1, 14)])
	wave_limit = 1
	ambush_gate = _gate(_at(55.95, 15), 20, 106)
	ambush_gate.set_open(true, false)
	var plate := Node2D.new()
	plate.position = entrance
	plate.draw.connect(func():
		plate.draw_rect(Rect2(-18, -4, 36, 4), Color("#aa714d"))
		plate.draw_line(Vector2(-15, -4), Vector2(15, -4), Color("#dbaf77"), 1)
	)
	add_child(plate)
	level.place_trap("blade", _at(36.1, 13), 12, {"travel": Vector2(69, -26), "cycle_speed": 0.92, "affects_enemies": true})
	cast_points.append(level.place_trap("arrow", _at(61.9, 14), 12, {"controlled": true, "backwards": false, "motif": "launcher"}))


func _gula() -> void:
	event_title = "Retrocede la sangre. El conducto empieza a romperse"
	entrance = _at(47.3, 13)
	for feet in [_at(46.4, 13), _at(51.8, 14), _at(55.0, 12)]:
		cast_points.append(level.place_trap("blood", feet, 14, {"controlled": true}))
	cast_points.append(level.place_trap("block", _at(52.5, 14), 15, {"controlled": true, "motif": "column"}))
	vents.append(level.place_trap("poison", _at(48.6, 14), 12))
	vents.append(level.place_trap("hands", _at(54.7, 12), 8, {"concealed": true}))
	var valve: Node2D = exploration._object("lever", _at(55.35, 12))
	valve.openness = 1.0 if GameState.exploration_flags.has(_key("valve")) else 0.0
	var close_valve := func():
		if not GameState.claim_discovery(_key("valve")):
			return
		valve.animate_open()
		_set_valve(true)
		exploration._notify("Las venas del conducto se han secado.")
		Sfx.play_at("interactions/lever", valve.global_position, 2)
	exploration._watch(valve, "Cerrar la válvula de infección", close_valve, "stage6_valve")
	_set_valve(valve.openness > 0.0)


func _set_valve(locked: bool) -> void:
	for trap in vents + cast_points:
		trap.disabled = locked
		trap.suspend_for_boss(locked)


func _avarice() -> void:
	event_title = "Los custodios de la moneda despiertan"
	entrance = _at(79.55, 14)
	wave_points.assign([_at(76.8, 14), _at(83.15, 14)])
	wave_limit = 2
	level.place_trap("saw", _at(29.2, 15), 15, {"travel": Vector2(0, -53), "affects_enemies": true})
	level.place_trap("axe", _at(64.6, 12), 17, {"cycle_speed": 1.17})
	_build_vault()


func _build_vault() -> void:
	var origin: Vector2 = exploration.get("_crypt_origin")
	lift = _platform(origin + Vector2(286, -55), Vector2(47, -47))
	var spikes: Node2D = level.place_trap("spikes", lift.global_position, 11)
	spikes.reparent(lift.body)
	spikes.position = Vector2(59, 2)
	treasure_gate = _gate(origin + Vector2(326, 0), 17, 79)
	levers.append(exploration._object("lever", origin + Vector2(153, 0)))
	levers.append(exploration._object("lever", origin + Vector2(304, 0)))
	var plaque: Node2D = exploration._object("inscription", origin + Vector2(273, 0))
	exploration._watch(plaque, "Leer la inscripción de las cadenas", func():
		exploration._read("Balanza del tesoro", "Tensa primero la cadena junto al foso. Después suelta el contrapeso de la puerta. Escucha el primer eslabón antes de accionar el segundo.")
	)
	for index in levers.size():
		exploration._watch(levers[index], "Tirar de la cadena" if index == 0 else "Soltar el contrapeso", _pull.bind(index), "stage6_vault")
	var cache: Node2D = exploration._object("rare", origin + Vector2(366, 0))
	exploration._watch_cache(cache, "guarded_treasure", GameState.ECONOMY.vault_souls, "ember")
	var open := GameState.exploration_flags.has(_key("vault"))
	cache.visible = open
	treasure_gate.set_open(open, false)
	vents.append(level.place_trap("pressure", origin + Vector2(349, 0), 16))
	vents[0].disabled = open
	vents[0].suspend_for_boss(open)
	if open:
		for lever in levers:
			lever.openness = 1.0
	treasure_gate.set_meta("cache", cache)


func _pull(index: int) -> void:
	if GameState.exploration_flags.has(_key("vault")):
		return
	if index != step_count:
		step_count = 0
		levers[0].openness = 0.0
		exploration._notify("La cadena se destensa. Revisa la inscripción.")
		Sfx.play_at("interactions/break", levers[index].global_position, 2)
		return
	if index == 0:
		step_count = 1
		levers[0].animate_open()
		Sfx.play_at("interactions/lever", levers[index].global_position, 2)
		return
	if not GameState.claim_discovery(_key("vault")):
		return
	levers[1].animate_open()
	for trap in vents:
		trap.disabled = true
		trap.suspend_for_boss(true)
	treasure_gate.set_open(true)
	treasure_gate.get_meta("cache").show()
	exploration._notify("Contrapeso liberado. El tesoro está a salvo.")
	FX.spark(self, treasure_gate.global_position - Vector2(0, 30), Color("#d0a567"), 9)


func _gate(feet: Vector2, width: float, height: float) -> Node2D:
	var gate := MECHANISM.new()
	gate.position = feet
	gate.width = width
	gate.height = height
	gate.gate = true
	gate.texture = GATE
	add_child(gate)
	return gate


func _platform(feet: Vector2, route: Vector2) -> Node2D:
	var platform := MECHANISM.new()
	platform.position = feet
	platform.moving = true
	platform.travel = route
	platform.texture = load("res://Assets/world/%s/ledge_art.png" % level.theme_name)
	add_child(platform)
	return platform


func _physics_process(delta: float) -> void:
	if exploration.underground or hero.dead or is_instance_valid(level.guardian_arena):
		if started:
			_release_scene()
			set_physics_process(wave_limit > 0 and not resolved)
		return
	if not started:
		if wave_limit > 0:
			# Crossing this part of the exterior also arms the ambush when jumping.
			if hero.position.x < entrance.x - 33.0 or level.expansion.inside:
				return
		elif absf(hero.position.x - entrance.x) > 33.0 or absf(hero.position.y - entrance.y) > 43.0:
			return
		_begin()
	clock += delta
	_pattern_clock += delta
	if triggered < cast_points.size() and clock >= 0.24 + triggered * 1.08:
		cast_points[triggered].trigger()
		triggered += 1
	if wave_limit > 0:
		_run_waves()
	if ambush_gate != null and clock > 5.6 and not ambush_gate.opened:
		ambush_gate.set_open(true)
	var left := absf(hero.global_position.x - entrance.x) > 630
	if wave_limit == 0 and clock > 5.2:
		_complete(0)
	elif wave_limit == 0 and (left or clock > 34.0):
		_release_scene()
		set_physics_process(false)
	queue_redraw()


func _begin() -> void:
	started = true
	Sfx.set_danger(self, true)
	exploration._notify(event_title)
	Sfx.play_at("interactions/gate" if wave_limit > 0 else "interactions/break", entrance, 3)
	FX.dust(self, entrance, 8)
	if is_instance_valid(ambush_gate):
		ambush_gate.set_open(false)
	if level.level_index in [1, 2]:
		var shade := create_tween()
		shade.tween_property(_light, "color", _tint.lerp(Color("#52405a"), 0.31), 0.58)
		shade.tween_property(_light, "color", _tint, 4.6)


func _run_waves() -> void:
	for foe in spawned:
		if is_instance_valid(foe) and not foe.dead:
			return
	if next_wave >= wave_limit and scheduled.is_empty():
		_complete(GameState.ECONOMY.at(GameState.ECONOMY.challenge_souls, level.level_index))
		return
	if scheduled.is_empty() and _pattern_clock >= 0.65:
		for point in wave_points:
			if GameState.exploration_flags.has(level.section_key(-1) + _wave_slot(next_wave, wave_points.find(point))):
				continue
			var warning := Node2D.new()
			warning.position = point
			add_child(warning)
			scheduled.append(warning)
			FX.dust(self, point, 9)
		if scheduled.is_empty():
			next_wave += 1
		_pattern_clock = 0.0
		return
	if scheduled.is_empty() or _pattern_clock < 0.75:
		return
	for spot in scheduled:
		var point := spot.position
		if hero.position.distance_to(point) >= 100.0 or _pattern_clock >= 3.5:
			_spawn_enemy(point, next_wave, wave_points.find(point))
			spot.queue_free()
	scheduled = scheduled.filter(func(spot): return not spot.is_queued_for_deletion())
	if not scheduled.is_empty():
		return
	next_wave += 1
	_pattern_clock = 0.0


func _spawn_enemy(point: Vector2, wave: int, side: int) -> void:
	var foe := ENEMY.instantiate()
	foe.enemy_type = (1 if side == 0 else 2) if level.level_index == 1 else (0 if wave == 0 else (4 if side == 0 else 3))
	foe.position = point
	foe.set_meta("soul_source", _key("wave:%d:%d" % [wave, int(point.x)]))
	foe.died.connect(level.record_foe.bind(-1, _wave_slot(wave, side)), CONNECT_ONE_SHOT)
	foe.dir = 1 if side == 0 else -1
	var veteran: bool = (level.level_index == 1 and side == 0) or (level.level_index == 3 and wave == 1)
	foe.set_meta("soul_veteran", veteran)
	level.entities.add_child(foe)
	if veteran:
		foe.max_hp *= 1.18
		foe.hp = foe.max_hp
	spawned.append(foe)


func _complete(reward: int) -> void:
	if resolved:
		return
	if not GameState.claim_discovery(_key("event"), reward):
		_release_scene()
		set_physics_process(false)
		return
	resolved = true
	if reward > 0:
		exploration._notify("Encuentro superado · +%d almas" % reward)
		Sfx.play("pickup")
	_release_scene()
	set_physics_process(false)


func _release_scene() -> void:
	Sfx.set_danger(self, false)
	if is_instance_valid(ambush_gate):
		ambush_gate.set_open(true)
	for spot in scheduled:
		spot.queue_free()
	scheduled.clear()
	for foe in spawned:
		if is_instance_valid(foe) and not foe.dead:
			FX.dust(self, foe.position, 6)
			foe.queue_free()
	spawned.clear()
	for trap in cast_points:
		trap.suspend_for_boss(true)
	started = false
	next_wave = 0
	queue_redraw()


func _draw() -> void:
	if not started or clock > 7.0:
		return
	var fade := clampf(1.0 - clock / 7.0, 0.0, 1.0)
	match level.level_index:
		0:
			for i in 3:
				var at := entrance + Vector2(85 * i + sin(clock * 1.7 + i) * 26, -88 - i * 13 - clock * 9)
				draw_texture_rect(SMOKE, Rect2(at, Vector2(54, 76)), false, Color(0.46, 0.64, 0.69, fade * 0.45))
		1:
			for i in 7:
				var x := fposmod(i * 84.0 - clock * 177, 500.0)
				var at := entrance + Vector2(x - 220.0, -25 - i % 4 * 22)
				draw_line(at, at + Vector2(38, 8), Color(0.81, 0.74, 0.65, fade * 0.35), 1.4, true)
		2:
			for i in 4:
				var at := entrance + Vector2(12 + i * 19 + clock * (39 + i * 5), -5 + sin(clock * 24 + i) * 3)
				draw_circle(at, 4.0, Color(0.48, 0.27, 0.21, fade))
				for leg in range(-1, 2):
					draw_line(at, at + Vector2(leg * 5 + 4, 6), Color(0.58, 0.32, 0.26, fade), 1.2)
