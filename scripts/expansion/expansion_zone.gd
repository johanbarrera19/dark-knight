extends Node2D
## One authored district. Terrain is static; visual sections and living
## residents become active only when the explorer approaches.

const ROUTE_BOSS := preload("res://scripts/circle_boss.gd")
const BOSS_PROFILES := preload("res://scripts/circle_boss_data.gd")
const DATA := preload("res://scripts/expansion/expansion_data.gd")
const SURFACES := preload("res://scripts/level_art_surfaces.gd")
const CHUNK_COLUMNS := 16
const ARCHITECTURE := preload("res://scripts/exploration_architecture.gd")
const ENEMY := preload("res://Scenes/Enemies/Enemy.tscn")
const MECHANISM := preload("res://scripts/level_mechanism.gd")
const GLOW := preload("res://Assets/fx/light.png")
const SMOKE := preload("res://Assets/fx/smoke.png")
const FLAME := preload("res://Assets/world/props/flame.gdshader")
const LIGHTS := [Color("#a6b486"), Color("#da9578"), Color("#dd7963"), Color("#dca869"), Color("#7aa68c"), Color("#e38345"), Color("#d66158"), Color("#a18cc0"), Color("#86acdb")]
const LANDMARKS := {
	"olvidados":["wayward_shrine","moss_cross"], "raices":["spectral_grave","wayward_shrine"],
	"cementerio":["funerary_shrine","spectral_grave"], "santuario":["moss_cross","funerary_shrine"],
	"almas":["spectral_grave","funerary_shrine"], "fortaleza":["moss_cross","wayward_shrine"],
	"entrada_aldea":["ruined_fountain","demon_censer"], "susurros":["chain_reliquary","ruined_fountain"],
	"barrio":["thorn_statue","ruined_fountain"], "profanada":["chain_reliquary","demon_censer"],
	"jardines":["thorn_statue","ruined_fountain"], "palacio":["demon_censer","chain_reliquary"],
	"corrupcion":["fossil_jaw","demon_censer"], "pantanos":["fossil_jaw","bone_altar"],
	"devoradores":["fossil_jaw","bone_altar"], "fosas":["bone_altar","spectral_grave"],
	"voracidad":["bone_altar","demon_censer"], "puertas_cerbero":["fossil_jaw","bone_altar"],
	"murallas":["gilded_guard","chain_reliquary"], "minas":["cursed_coffer","demon_censer"],
	"tesoro":["cursed_coffer","gilded_guard"], "prision":["chain_reliquary","gilded_guard"],
	"salon":["gilded_guard","ruined_fountain"], "trono":["gilded_guard","cursed_coffer"],
}
const DISTURBANCES := {
	"olvidados":[32.0,[["hands",33.0,8],["rune",32.2,7]],"Las almas emergen bajo el puente."],
	"entrada_aldea":[38.5,[["arrow",39.2,9,"launcher"],["guillotine",41.0,10]],"El vigía activa las defensas de la aldea."],
	"corrupcion":[44.0,[["poison",45.2,10],["flame",46.8,12]],"Se abre una grieta en la fosa."],
	"murallas":[63.0,[["crusher",64.2,13],["rune",65.8,12]],"Los contrapesos de la bóveda se sueltan."],
	"raices":[59.0,[["hands",60.1,8],["arrow",61.6,9,"launcher"],["rune",63.8,10]],"Las raíces despiertan al pie de la reja."],
	"susurros":[31.5,[["pressure",32.3,9],["guillotine",34.7,11],["arrow",36.9,10,"launcher"]],"Los centinelas disparan desde el muro."],
	"pantanos":[44.0,[["poison",45.0,10],["blade",47.2,12],["flame",49.4,13]],"El gas de las fosas alcanza las brasas."],
	"minas":[23.0,[["crusher",24.0,13],["saw",26.0,14,"rail_v"],["rune",28.6,13]],"El molino de la mina vuelve a girar."],
}
const GAUNTLETS := {
	"olvidados":[["axe",19.4],["spikes",20.9],["arrow",22.8]],
	"raices":[["saw",42.8,"rail_h"],["hands",46.3],["saw",49.8,"rail_v"]],
	"entrada_aldea":[["arrow",23.3],["guillotine",25.8],["spikes",28.5]],
	"susurros":[["axe",42.2],["saw",45.1,"rail_h"],["arrow",48.8]],
	"corrupcion":[["flame",48.1],["saw",50.4,"rail_v"],["poison",53.3],["block",56.3]],
	"pantanos":[["blade",68.2],["blood",71.8],["saw",75.3,"rail_h"],["flame",79.0]],
	"murallas":[["saw",40.2,"rail_v"],["guillotine",43.5],["arrow",46.0],["crusher",48.7]],
	"minas":[["axe",73.0],["saw",76.5,"rail_h"],["rune",79.5],["guillotine",82.0]],
	"cementerio":[["saw",32.8,"rail_h"],["spikes",35.4],["block",38.0]],
	"jardines":[["axe",33.0],["pressure",36.5],["guillotine",39.0]],
	"fosas":[["poison",42.4],["saw",45.1,"rail_v"],["flame",48.0],["blade",51.5]],
	"prision":[["crusher",52.2],["rune",55.5],["axe",59.0],["saw",62.7,"rail_h"]],
}
signal niche_opened(index: int)

var spec: Dictionary
var _route_boss: CharacterBody2D
var level: Node2D
var exploration: Node2D
var painter: Node2D
var left := 0.0
var right := 0.0
var visual: Node2D
var altar := Vector2.INF
var start := Vector2.ZERO
var route_section := -2
var _foes: Dictionary = {}
var _retired: Dictionary = {}
var _gate: Node2D
var _traps: Array[Node2D] = []
var _traps_awake := false
var _event_traps: Array[Node2D] = []
var _event_clock := -1.0
var _active_trap := 0
var _fired := false
var _lighting: Array[PointLight2D] = []
var _painted: Dictionary = {}
var _support_grid: RefCounted


func install(owner_level: Node2D, plan: Dictionary, start_x: float) -> void:
	level = owner_level
	exploration = owner_level.exploration
	painter = owner_level.get("_art")
	spec = plan.duplicate()
	if not spec.has("event") and DISTURBANCES.has(spec.id):
		spec.event = DISTURBANCES[spec.id]
	name = String(spec.id).capitalize()
	left = start_x
	right = left + DATA.width(spec) * DATA.TILE
	position.x = left
	_support_grid = SURFACES.new(DATA.grid(spec))
	start = foot(2.35)
	_build_terrain()
	_build_sign()
	_build_inscriptions()
	if spec.has("champion"):
		_build_champion()
	_build_task()
	_build_secrets()
	if spec.has("prize"):
		var contents: Array = spec.prize
		var chest: Node2D = exploration._object(contents[1], foot(contents[0]))
		exploration._watch_cache(chest, "exp_%s_prize" % spec.id, contents[2], contents[3])
	for trap in spec.traps:
		_install_trap(trap)
	for hazard in GAUNTLETS.get(String(spec.id),[]):
		if DATA.ground(spec,floori(hazard[1])) > 0:
			_install_trap([hazard[0],hazard[1],10+level.level_index*2,hazard[2] if hazard.size() > 2 else ""])
	if spec.has("event"):
		_fired = GameState.exploration_flags.has(flag("collapse"))
		for trap in spec.event[1]:
			_event_traps.append(_install_trap(trap, true))
	if spec.has("lift"):
		_build_lift()
	elif GAUNTLETS.has(String(spec.id)):
		_build_crossing_lift()
	if spec.has("altar"):
		var column: float = spec.altar
		if spec.id in ["raices","susurros","pantanos","minas"]:
			column = DATA.width(spec)-8.5
			var approach_row := DATA.ground(spec,DATA.width(spec)-4)
			while column < DATA.width(spec)-4.5 and DATA.ground(spec,floori(column)) != approach_row:
				column += 1.0
		altar = foot(column, spec.get("altar_row", -1))
		altar = exploration._place_altar(altar, altar_tag(), Rect2(), _support_grid, left)


func foot(x: float, row := -1) -> Vector2:
	return DATA.foot(spec, x, row) + Vector2(left, 0)


func altar_tag() -> String:
	return "exp_%s_altar" % spec.id


func flag(name_: String) -> String:
	return "%d:zone:%s:%s" % [level.level_index, spec.id, name_]


func _enemy_id(index: int) -> String:
	return flag("foe_%02d" % index)


func _build_terrain() -> void:
	var rows := DATA.grid(spec)
	var width := DATA.width(spec)
	for y in rows.size():
		var row := rows[y]
		var x := 0
		while x < width:
			var surface := row[x]
			if surface == ".":
				x += 1
				continue
			var first := x
			while x < width and row[x] == surface:
				x += 1
			var ledge := surface == "="
			var size := Vector2((x - first) * DATA.TILE, 12 if ledge else DATA.TILE)
			var body := StaticBody2D.new()
			body.set_meta("audio_surface", "wood" if ledge else (
				"dirt" if spec.mood in ["forest", "haunted"] else "stone"))
			body.collision_mask = 0
			body.position = Vector2(first * DATA.TILE, y * DATA.TILE)
			var collider := CollisionShape2D.new()
			var shape := RectangleShape2D.new()
			shape.size = size
			collider.shape = shape
			collider.position = size * 0.5
			collider.one_way_collision = ledge
			collider.one_way_collision_margin = 5.0
			body.add_child(collider)
			add_child(body)


func _build_sign() -> void:
	var place := foot(5.5)
	var stone: Node2D = exploration._object("inscription", place)
	stone.z_index = -2
	stone.scale = Vector2.ONE * .82
	exploration._watch(stone, "Leer la inscripción", exploration._read.bind(spec.name, spec.sign))


func _build_inscriptions() -> void:
	for entry in spec.get("inscriptions", []):
		var stone: Node2D = exploration._object("inscription", foot(entry[0]))
		exploration._watch(stone, "Leer " + String(entry[1]), exploration._read.bind(entry[1], entry[2]))


func _build_champion() -> void:
	var roster_key: String = level.section_key(route_section) + "champion"
	if GameState.exploration_flags.has(roster_key):
		return
	var reward_key := flag("champion_reward")
	if GameState.exploration_flags.has(reward_key):
		level.record_foe(route_section, "champion")
		return
	var champion: Array = spec.champion
	var record: Dictionary = BOSS_PROFILES.MINIBOSSES[level.level_index].duplicate()
	record.reward = GameState.ECONOMY.at(GameState.ECONOMY.miniboss_souls, level.level_index)
	_route_boss = ROUTE_BOSS.new()
	_route_boss.name = "RouteChampion"
	_route_boss.position = foot(champion[0]) - Vector2(0, 2)
	_route_boss.arena = Vector2(left + float(champion[1]) * DATA.TILE, left + float(champion[2]) * DATA.TILE)
	_route_boss.profile = record
	_route_boss.reward_key = reward_key
	_route_boss.is_miniboss = true
	_route_boss.hide()
	_route_boss.finished.connect(func(): level.record_foe(route_section, "champion"))
	level.add_child(_route_boss)


func _build_task() -> void:
	if not spec.has("task"):
		return
	var task: Array = spec.task
	_gate = gate_at(foot(task[1]))
	_gate.set_open(GameState.exploration_flags.has(flag("gate")), false)
	if task[0] != "wardens":
		for i in task[2].size():
			var at: Array = task[2][i]
			var lever: Node2D = exploration._object("lever", foot(at[0], at[1]))
			var key := flag("switch_%d" % i)
			lever.openness = 1.0 if GameState.exploration_flags.has(key) else 0.0
			exploration._watch(lever, "Accionar contrapeso %d" % (i + 1), _pull.bind(lever, key, i))
	var note: Node2D = exploration._object("inscription", foot(float(task[1]) - 1.25))
	exploration._watch(note, "Examinar la reja", _inspect_gate)


func gate_at(at: Vector2) -> Node2D:
	var gate := MECHANISM.new()
	gate.gate = true
	gate.width = 30
	gate.height = 530
	gate.position = at - position
	add_child(gate)
	return gate


func _inspect_gate() -> void:
	if _gate.opened:
		exploration._notify("El paso está abierto.")
		return
	var task: Array = spec.task
	var remaining := 0
	if task[0] != "wardens":
		for i in task[2].size():
			if not GameState.exploration_flags.has(flag("switch_%d" % i)):
				remaining += 1
	else:
		for index in task[2]:
			if not _foe_finished(index):
				remaining += 1
	exploration._read(spec.name, "%s  Quedan %d." % [task[3], remaining])


func _pull(lever: Node2D, key: String, index: int) -> void:
	if spec.task[0] == "ordered" and index > 0 and not GameState.exploration_flags.has(flag("switch_%d" % (index - 1))):
		exploration._notify("La cadena aún no tiene tensión. Sigue el orden de la inscripción.")
		Sfx.play_at("interactions/clasp", lever.global_position, 2)
		return
	if GameState.claim_discovery(key):
		lever.animate_open()
	_refresh_gate()


func _refresh_gate() -> void:
	if not is_instance_valid(_gate) or _gate.opened:
		return
	var task: Array = spec.task
	if task[0] != "wardens":
		for i in task[2].size():
			if not GameState.exploration_flags.has(flag("switch_%d" % i)):
				return
	else:
		for index in task[2]:
			if not _foe_finished(index):
				return
	if GameState.exploration_flags.has(flag("gate")) or GameState.claim_discovery(flag("gate")):
		_gate.set_open(true)
		exploration._notify("La reja ha cedido.")


func _foe_finished(index: int) -> bool:
	if route_section >= 0:
		return GameState.exploration_flags.has(level.section_key(route_section) + str(index))
	return _retired.has(index) or GameState.exploration_flags.has(_enemy_id(index))


func _build_secrets() -> void:
	var entries: Array = spec.secrets
	for index in entries.size():
		var entry: Array = entries[index]
		var key := niche_tag(index)
		var wall: Node2D = exploration._object("wall", foot(entry[2], entry[1]), key + "_wall", 38.0)
		var cache: Node2D = exploration._object(entry[3], foot(entry[0], entry[1]))
		var story: Node2D = exploration._object("inscription", cache.position + Vector2(35, 0))
		exploration._watch_cache(cache, key, entry[5], entry[6] if entry.size() > 6 else "")
		exploration._watch(story, "Leer el fragmento", exploration._read.bind(spec.name, entry[4]))
		cache.visible = GameState.exploration_flags.has(exploration._id(key + "_wall"))
		story.visible = cache.visible
		wall.broken.connect(_reveal.bind(cache, story, index))


func niche_tag(index: int) -> String:
	return "exp_%s_niche_%d" % [spec.id, index]


func _reveal(cache: Node2D, story: Node2D, index: int) -> void:
	cache.show()
	story.show()
	Sfx.play("ui/secret")
	exploration._notify("Hay una cámara detrás del muro.")
	niche_opened.emit(index)


func _build_lift() -> void:
	var lift := MECHANISM.new()
	lift.moving = true
	lift.travel = Vector2(0, float(spec.lift[2]) * DATA.TILE)
	lift.width = 110
	lift.texture = load("res://Assets/world/%s/ledge_art.png" % level.theme_name)
	lift.position = foot(spec.lift[0], spec.lift[1]) - position
	add_child(lift)


func _build_crossing_lift() -> void:
	for column in range(12, mini(74,DATA.width(spec)-8)):
		var row := DATA.ground(spec,column-1)
		if row == 0 or DATA.ground(spec,column) != 0:
			continue
		var landing := column+1
		while landing < DATA.width(spec) and DATA.ground(spec,landing) == 0:
			landing += 1
		if landing-column > 5:
			continue
		var lift := MECHANISM.new()
		lift.moving = true
		lift.travel = Vector2((landing-column-0.5)*DATA.TILE,-22)
		lift.width = 76
		lift.texture = load("res://Assets/world/%s/ledge_art.png" % level.theme_name)
		lift.position = foot(column+0.2,row) - position - Vector2(0,46)
		add_child(lift)
		return


func _install_trap(entry: Array, controlled := false) -> Node2D:
	var column_at := float(entry[1])
	if level.level_index >= 4 and entry[0] == "collapse":
		column_at = floorf(column_at)
	var at := foot(column_at, entry[4] if entry.size() > 4 else -1)
	if at.y <= 0:
		var column := floori(entry[1])
		while column < DATA.width(spec)-1 and DATA.ground(spec,column) == 0:
			column += 1
		at = foot(column+0.5)
	var trap: Node2D = level.place_trap(entry[0], at, entry[2], {
		"controlled": controlled,
		"cycle_speed": 1.12 + 0.10*level.level_index,
		"travel": Vector2(78,0) if "rail_h" in entry else (Vector2(0,44) if "rail_v" in entry else Vector2.ZERO),
		"motif": entry[3] if entry.size() > 3 else "",
		"affects_enemies": String(entry[0]) in ["blade", "saw", "axe"],
	})
	trap.reparent(self)
	trap.suspend_for_boss(true)
	_traps.append(trap)
	return trap


func tick(actor: CharacterBody2D, delta: float) -> void:
	var x := actor.global_position.x
	if is_instance_valid(_route_boss) and not _route_boss.active and not _route_boss.dead \
			and absf(x - _route_boss.global_position.x) < 245 and level.expansion.current == route_section:
		if level.remaining.get(route_section, 0) == 1 and (not is_instance_valid(_gate) or _gate.opened):
			var champion: Array = spec.champion
			GameState.activate_checkpoint("", route_section, foot(float(champion[1]) + 0.7))
		_route_boss.show()
		_route_boss.activate()
	var close := x >= left - 820.0 and x <= right + 820.0
	_set_traps_awake(close)
	if close and visual == null:
		_build_visual()
	elif not close and visual != null:
		_unload_visual()
		stop_event()
	if close:
		_update_chunks(x)
		_tick_lights(actor)
		_refresh_gate()
		_tick_event(actor, delta)
	if route_section >= 0 and not level.can_enter_section(route_section):
		return
	for index in spec.foes.size():
		if _foe_finished(index):
			continue
		var enemy: CharacterBody2D = _foes.get(index)
		if is_instance_valid(enemy):
			if enemy.dead:
				continue
			if enemy.global_position.y > DATA.ROWS * DATA.TILE + 40:
				enemy.take_damage(100000.0, enemy.global_position)
				continue
			# Keep a living opponent within reach on the accessible side of its district.
			if route_section >= 0 and enemy.global_position.x > right - 24:
				enemy.global_position.x = right - 24
				enemy.velocity.x = minf(0, enemy.velocity.x)
				enemy.dir = -1
			var distance := enemy.global_position.distance_squared_to(actor.global_position)
			var awake := distance < 790.0 * 790.0
			if awake != enemy.is_physics_processing():
				enemy.set_physics_process(awake)
				enemy.sprite.speed_scale = 1.0 if awake else 0.0
				enemy.aura.enabled = awake
		elif close:
			var entry: Array = spec.foes[index]
			var at := foot(entry[0], entry[2] if entry.size() > 2 else -1)
			if at.distance_squared_to(actor.global_position) < 680.0 * 680.0:
				_spawn(index, entry, at)


func _tick_event(actor: CharacterBody2D, delta: float) -> void:
	if _event_traps.is_empty():
		return
	if _event_clock < 0.0:
		if _fired or absf(actor.global_position.x - foot(spec.event[0]).x) > 65.0:
			return
		_event_clock = 0.0
		_fired = true
		Sfx.set_danger(self, true)
		Sfx.play_at("interactions/break", actor.global_position, 3)
		exploration._notify(spec.event[2] if spec.event.size() > 2 else "El paso comienza a ceder.")
	_event_clock += delta
	if _active_trap < _event_traps.size() and _event_clock > 0.3 + float(_active_trap) * 1.30:
		_event_traps[_active_trap].trigger()
		_active_trap += 1
	if _event_clock > float(_event_traps.size()) * 1.30 + 1.55:
		stop_event(true)


func stop_event(completed := false) -> void:
	if _event_clock >= 0.0:
		Sfx.set_danger(self, false)
		_event_clock = -1.0
		_active_trap = 0
		_fired = completed
		if completed and not GameState.exploration_flags.has(flag("collapse")):
			GameState.claim_discovery(flag("collapse"))


func _spawn(index: int, data: Array, at: Vector2) -> void:
	var enemy := ENEMY.instantiate()
	if data[1] is int:
		enemy.variant = data[1]
	else:
		enemy.enemy_type = DATA.ENEMIES[data[1]]
	enemy.position = at - position - Vector2(0, 1.0)
	enemy.dir = -1 if index % 2 == 0 else 1
	enemy.set_meta("soul_source", _enemy_id(index))
	enemy.died.connect(func():
		if route_section >= 0:
			level.record_foe(route_section, str(index))
		_retired[index] = true
		_foes.erase(index)
	)
	add_child(enemy)
	_foes[index] = enemy


func _build_visual() -> void:
	visual = Node2D.new()
	visual.name = "Scenery"
	add_child(visual)
	if spec.has("prize"):
		_build_chamber_walls()
	_place_arches()
	var new_landmarks: Array = LANDMARKS.get(spec.id,[])
	var replaced := 0
	for entry in spec.props:
		# The passage places its own arch in the final columns of the district.
		if entry[0] == "arch" and float(entry[1]) > DATA.width(spec) - 6.0:
			continue
		var at := foot(entry[1], entry[4] if entry.size() > 4 else -1)
		var asset: String = entry[0]
		var composite := asset in ["vista_a","vista_b","relief"]
		var use_landmark := composite and replaced < new_landmarks.size()
		if use_landmark:
			asset = new_landmarks[replaced]
		elif composite:
			continue
		elif asset in ["tree","roots","graves","pillar","arch","skulls"]:
			var variation := posmod(int(entry[1])*17+spec.id.hash(),2)
			match asset:
				"tree": asset = ["rooted_oak","needle_thorn"][variation]
				"roots": asset = "gnarled_roots"
				"graves": asset = ["slanted_grave","round_grave"][variation]
				"pillar": asset = "gothic_pier"
				"arch": asset = "broken_lancet"
				"skulls": asset = "horned_remains"
		var planted: bool = use_landmark or entry[0] in ["tree","roots","graves","pillar","demon","house","altar","arch","skulls"]
		if planted:
			at = foot(entry[1])
		if at.y < 1.0:
			continue
		var art_height := float(entry[2])
		if use_landmark:
			art_height = clampf(art_height*0.61,98,212)
		if art_height >= 100:
			for shelf in spec.shelves:
				if entry[1] < float(shelf[0])-0.5 or entry[1] > float(shelf[0]+shelf[1])+0.5:
					continue
				var clearance := at.y - float(shelf[2])*DATA.TILE - 14
				if clearance > 0:
					art_height = minf(art_height,clearance)
			if art_height < 54:
				continue
		if use_landmark:
			replaced += 1
		var decoration: Sprite2D = painter.place_supported(asset,at,art_height,-6 if use_landmark else entry[3],0.91,_support_grid,left)
		if decoration:
			decoration.reparent(visual)
	var detail_id := posmod(String(spec.id).hash(), 6)
	var previous_detail := -INF
	var details_placed := 0
	for fraction: float in [0.24, 0.35, 0.46, 0.58, 0.70, 0.82]:
		var column := DATA.width(spec) * fraction
		var feet := foot(column)
		if feet.y <= 0 or feet.distance_to(altar) < 130.0 or feet.x - previous_detail < 300.0:
			continue
		var occupied := false
		for entry in spec.props:
			if absf(float(entry[1]) - column) < 1.3:
				occupied = true
				break
		for trap in _traps:
			if absf(trap.global_position.x - feet.x) < 96.0:
				occupied = true
				break
		if not occupied:
			var accent: Sprite2D = painter.place_circle_detail(detail_id, feet, _support_grid, left)
			if accent != null:
				accent.reparent(visual)
				previous_detail = feet.x
				details_placed += 1
				detail_id += 2
				if details_placed >= 2:
					break
	for x in spec.lamps:
		if DATA.ground(spec, floori(x)) > 0:
			_place_lamp(foot(x))
	for shelf in spec.shelves:
		if int(shelf[1]) < 4:
			continue
		var center := float(shelf[0])+float(shelf[1])*0.5
		var floor_feet := foot(center)
		var clearance := floor_feet.y-float(shelf[2])*DATA.TILE
		if clearance < 62 or clearance > 270:
			continue
		var asset := "needle_thorn" if level.level_index == 0 else "gothic_pier"
		var brace: Sprite2D = painter.place_supported(asset,floor_feet,clearance+5,-6,0.57,_support_grid,left)
		if brace:
			brace.reparent(visual)
	for entry in spec.secrets:
		var back: Sprite2D = painter.place_prop("arch", foot(entry[0], entry[1]), 81, -5, .75)
		back.reparent(visual)


func _build_chamber_walls() -> void:
	var width := int(right - left)
	for start in range(0, width, 576):
		var masonry := ARCHITECTURE.new()
		masonry.chamber_rect = Rect2(start, 0, mini(576, width - start), DATA.ROWS * DATA.TILE)
		masonry.circle = level.level_index
		masonry.material_tone = LIGHTS[level.level_index].darkened(.44)
		masonry.self_modulate = Color(0.72, .69, .76, .91)
		masonry.z_index = -17
		visual.add_child(masonry)


func prepare_view(x: float) -> void:
	if x >= left - 820.0 and x <= right + 820.0:
		if visual == null:
			_build_visual()
		_update_chunks(x)


func _update_chunks(x: float) -> void:
	var stride := CHUNK_COLUMNS * DATA.TILE
	for index in ceili(float(DATA.width(spec)) / CHUNK_COLUMNS):
		var edge := left + index * stride
		if _painted.has(index):
			if x + 1400.0 < edge or x - 1400.0 > edge + stride:
				_painted[index].queue_free()
				_painted.erase(index)
		elif x + 930.0 >= edge and x - 930.0 <= edge + stride:
			var tile := Sprite2D.new()
			var asset := "res://Assets/world/expansion/%s/%s/section_%02d.png" % [level.theme_name, spec.id, index]
			tile.texture = load(asset)
			tile.centered = false
			tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tile.position = Vector2(index * stride, DATA.DRAW_FROM * DATA.TILE)
			visual.add_child(tile)
			_painted[index] = tile


func sleep() -> void:
	_unload_visual()
	_set_traps_awake(false)
	stop_event()
	for enemy in _foes.values():
		if is_instance_valid(enemy) and not enemy.dead:
			enemy.set_physics_process(false)
			enemy.sprite.speed_scale = 0.0
			enemy.aura.enabled = false


func _set_traps_awake(awake: bool) -> void:
	if _traps_awake == awake:
		return
	_traps_awake = awake
	for trap in _traps:
		trap.suspend_for_boss(not awake)


func _unload_visual() -> void:
	if visual != null:
		visual.queue_free()
		visual = null
	_lighting.clear()
	_painted.clear()


func _place_arches() -> void:
	if spec.mood in ["grove", "haunted", "marsh", "styx_marsh", "styx_ruins", "violence_forest", "violence_river"]:
		for x in spec.lamps:
			if int(x) % 2 == 0:
				var mist := Sprite2D.new()
				mist.texture = SMOKE
				mist.scale = Vector2(3.8, .42)
				mist.modulate = Color("#81505f66") if spec.mood == "marsh" else Color("#738d8166")
				mist.position = foot(x) - position + Vector2(0, -13)
				mist.z_index = -5
				visual.add_child(mist)
				var drift := mist.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
				drift.tween_property(mist, "position:x", mist.position.x + 62.0, 5.4)
				drift.tween_property(mist, "position:x", mist.position.x, 6.0)
		return


func _place_lamp(at: Vector2) -> void:
	if at.y < 1.0:
		return
	var lantern := Sprite2D.new()
	lantern.texture = load("res://Assets/world/%s/iron_lamp.png" % level.theme_name)
	lantern.position = at - position - Vector2(0, lantern.texture.get_height() * .5)
	lantern.z_index = -3
	visual.add_child(lantern)
	var light := PointLight2D.new()
	light.texture = GLOW
	light.color = LIGHTS[level.level_index]
	light.texture_scale = 1.05
	light.position.y = -11.0
	light.enabled = false
	lantern.add_child(light)
	_lighting.append(light)
	var fire := ColorRect.new()
	fire.size = Vector2(14, 16)
	fire.position = Vector2(-7, -lantern.texture.get_height() * .29 - 13)
	fire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var flame := ShaderMaterial.new()
	flame.shader = FLAME
	flame.set_shader_parameter("seed", fmod(at.x, 13.0))
	fire.material = flame
	lantern.add_child(fire)


func _tick_lights(actor: CharacterBody2D) -> void:
	for lamp in _lighting:
		var distance := lamp.global_position.distance_squared_to(actor.global_position)
		var radius := 220.0 if GameState.handheld else 430.0
		lamp.enabled = distance < radius * radius
		if lamp.enabled:
			lamp.energy = 0.51 + .06 * sin(Time.get_ticks_msec() * .008 + lamp.global_position.x)


