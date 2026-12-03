extends Node2D
## Construye terreno, encuentros y salidas desde el mapa de la campaña.

const PLAYER_SCENE := "res://Scenes/Player/Player.tscn"
const KAEL_SCENE := "res://Scenes/Player/Kael.tscn"
const ENEMY_SCENE := preload("res://Scenes/Enemies/Enemy.tscn")
const BOSS := preload("res://scripts/circle_boss.gd")
const BOSS_DATA := preload("res://scripts/circle_boss_data.gd")
const GUARDIAN_ARENA := preload("res://scripts/guardian_arena.gd")
const UI_SCENE := preload("res://Scenes/UI/GameUI.tscn")
const ORB_SCENE := preload("res://Scenes/FX/BloodOrb.tscn")
const ATMOSPHERE := preload("res://scripts/level_atmosphere.gd")
const HAZARD := preload("res://scripts/level_hazard.gd")
const EVENTS := preload("res://scripts/level_events.gd")
const CIRCLE_TRAP := preload("res://scripts/circle_trap.gd")
const EXPLORATION := preload("res://scripts/level_exploration.gd")
const EXPANSION := preload("res://scripts/expansion/level_expansion.gd")
const ROUTE_DATA := preload("res://scripts/expansion/expansion_data.gd")
const TILE := LevelData.TILE
const PAINTED_CHUNK_COLUMNS := 16
const SPANS := "#=^!~"
const ENEMIES := {"s": 0, "v": 1, "z": 2, "w": 3, "d": 4}
# Retain the original spawn coordinates so existing soul claims remain valid.
const CIRCLE_ENEMIES := [
	{},
	{"s": "z", "d": "z", "w": "v"},
	{"v": "z", "s": "z"},
	{24: "s", 53: "s"},
]

const TRAP_PLACEMENT := [
	[["spikes", 20.4, 14, 9], ["collapse", 24.8, 11.1, 0], ["blade", 69.8, 15, 10]],
	[["blade", 35.7, 13, 12], ["arrow", 51.5, 13, 11], ["pressure", 65.3, 12, 12], ["rune", 82.3, 14, 13]],
	[["blood", 23.6, 13, 14], ["poison", 51.4, 14, 14], ["hands", 81.8, 14, 8], ["block", 88.3, 14, 18], ["flame", 93.5, 13, 15]],
	[["saw", 22.6, 13, 17], ["crusher", 50.8, 14, 20], ["axe", 63.8, 12, 18], ["pressure", 77.4, 14, 16], ["rune", 88.1, 13, 18]],
]

@export var level_index := 0

var data: Dictionary
var map_rows: Array
var width := 0
var height := 0
var start_pos := Vector2.ZERO
var player: CharacterBody2D
var boss: Node2D
var guardian_arena: Node2D
var _arena_started := false
var _boss_ready := false
var _arena_access := false
var _victory_presented := false
var _boss_bounds := Vector2.ZERO
var _boss_trigger_x := 0.0
var theme_name := ""
var world: Node2D
var entities: Node2D
# Section -1 is the exterior. Register authored slots before their actors stream in.
var rosters := {}
var remaining := {}
var next_warning := 0

func section_key(section: int) -> String:
	if section < 0:
		return "%d:route:-1:" % level_index
	# Name the roster after the authored district: older saves used numbered
	# sections, which could otherwise mark a different district as cleared.
	return "%d:route:%s:" % [level_index, ROUTE_DATA.for_circle(level_index)[section].id]

func register_foe(section: int, slot: String) -> bool:
	if not rosters.has(section):
		rosters[section] = {}
		remaining[section] = 0
	var key := section_key(section) + slot
	if not rosters[section].has(slot):
		rosters[section][slot] = key
		if not GameState.exploration_flags.has(key):
			remaining[section] += 1
	return not GameState.exploration_flags.has(key)

func record_foe(section: int, slot: String) -> void:
	var key: String = rosters[section][slot]
	if GameState.exploration_flags.has(key):
		return
	GameState.exploration_flags[key] = true
	remaining[section] -= 1
	if remaining[section] == 0:
		GameState.exploration_flags[section_key(section) + "clear"] = true

func can_enter_section(index: int) -> bool:
	for earlier in range(-1, index):
		if remaining.get(earlier, 0) > 0:
			return false
	return true

func warn_locked() -> void:
	if Time.get_ticks_msec() >= next_warning:
		exploration._notify("Debes eliminar a todos los enemigos para continuar")
		next_warning = Time.get_ticks_msec() + 3200

var required_enemies := 0
var killed_enemies := 0
var exit_locked := true
var exit_area: Area2D
var exit_gate: Sprite2D
var exit_portal: Node2D
var exit_barrier: StaticBody2D
var gate_label: Label

var _art: Node2D
var _terrain_chunks: Array[Sprite2D] = []
var _visible_terrain := Vector2i(-1, -1)
var _exterior_foes: Array[CharacterBody2D] = []
var _exterior_tick := 0.0
var _arena_gate := false
var _fall_y := 0.0
var exploration: Node2D
var dynamic_events: Node2D
var expansion: Node2D


func _ready() -> void:
	data = LevelData.get_level(level_index)
	theme_name = data.theme
	map_rows = data.map
	height = map_rows.size()
	width = String(map_rows[0]).length()
	_fall_y = height * TILE + 72.0
	GameState.begin_level(level_index)

	var tint := CanvasModulate.new()
	tint.color = data.tint
	add_child(tint)
	world = Node2D.new()
	world.name = "World"
	add_child(world)
	entities = Node2D.new()
	entities.name = "Entities"
	add_child(entities)
	_art = ATMOSPHERE.new()
	_art.setup(theme_name, map_rows)
	add_child(_art)

	_build_painted_terrain()
	_build_map()
	_spawn_player()
	exploration = EXPLORATION.new()
	exploration.name = "Exploration"
	add_child(exploration)
	exploration.install(self, player, _art)
	for entry: Array in TRAP_PLACEMENT[level_index] if level_index < TRAP_PLACEMENT.size() else []:
		place_trap(entry[0], Vector2(entry[1], entry[2]) * TILE, entry[3])
	if level_index < TRAP_PLACEMENT.size():
		dynamic_events = EVENTS.new()
		dynamic_events.name = "DynamicEvents"
		add_child(dynamic_events)
		dynamic_events.install(self)
	_setup_boss_trigger()
	expansion = EXPANSION.new()
	expansion.name = "Districts"
	add_child(expansion)
	expansion.install(self)
	exit_portal = expansion.main_portals[-1].marker
	add_child(UI_SCENE.instantiate())
	Sfx.play_level(data.get("audio_theme", theme_name), player)
	GameState.retry_at_sanctuary = false
	if _arena_access and not can_enter_section(expansion.zones.size()):
		_arena_access = false
		GameState.encounter = GameState.Encounter.TRAIL
	if _arena_access and _boss_ready:
		exploration.underground = false
		_art.set_underground(false)
		if level_index >= 4:
			expansion._apply_location(-1, player.position, false)
			_begin_arena()
		else:
			expansion._spawn_at(expansion.zones.size()-1,expansion.approach_exit - Vector2(64, 0))
	elif GameState.encounter == GameState.Encounter.DEFEATED:
		exploration.underground = false
		_art.set_underground(false)
		var exit_feet: Vector2 = expansion._base_foot(exit_area.position.x - 88.0)
		expansion._apply_location(-1, exit_feet, false)
		player.position = exit_feet - Vector2(0, 3)
		player.set_camera_limits(Rect2(0,0,width*TILE,height*TILE))
	_refresh_gate()
	_update_gate_label()

	expansion.update_soundscape()
	_update_painted_terrain()


func _build_map() -> void:
	for y in height:
		var row := String(map_rows[y])
		var x := 0
		while x < width:
			var marker := row[x]
			if marker in SPANS:
				var first := x
				while x < width and row[x] == marker:
					x += 1
				match marker:
					"#", "=":
						_make_surface(first, x, y, marker == "=")
					"^", "!", "~":
						_make_hazard(first, x, y, marker)
				continue
			if marker != ".":
				_place_marker(marker, x, y)
			x += 1


func _place_marker(marker: String, x: int, y: int) -> void:
	var feet := Vector2((x + 0.5) * TILE, (y + 1) * TILE)
	if ENEMIES.has(marker):
		var slot := "%d_%d" % [x, y]
		if not register_foe(-1, slot):
			return
		var enemy := ENEMY_SCENE.instantiate()
		enemy.set_meta("soul_source", "%d:enemy:%d:%d" % [level_index, x, y])
		var roster: Dictionary = CIRCLE_ENEMIES[level_index]
		enemy.enemy_type = ENEMIES[roster.get(x, roster.get(marker, marker))]
		enemy.position = feet
		enemy.died.connect(record_foe.bind(-1, slot), CONNECT_ONE_SHOT)
		enemy.died.connect(_on_enemy_died)
		entities.add_child(enemy)
		_exterior_foes.append(enemy)
		required_enemies += 1
		return
	match marker:
		"P":
			start_pos = feet
		"E", "G":
			_setup_exit(feet, marker == "G")
		"B":
			# The king's existing arena and map marker remain in place.
			pass
		"h":
			var orb := ORB_SCENE.instantiate()
			orb.amount = 24.0
			orb.position = feet - Vector2(0, 22)
			entities.add_child(orb)
			_art.place_secret(feet)
		_:
			_art.place_marker(marker, feet)


func _make_surface(first: int, end: int, y: int, ledge: bool) -> void:
	var left := float(first * TILE)
	var top := float(y * TILE)
	var span_width := float((end - first) * TILE)
	var depth := 12.0 if ledge else float(TILE)
	var body := StaticBody2D.new()
	body.set_meta("audio_surface", "wood" if ledge and theme_name in ["forest", "village"] else (
		"dirt" if theme_name == "forest" else "stone"))
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector2(left, top)
	var collider := _rect_shape(Vector2(span_width, depth), Vector2(span_width, depth) * 0.5)
	collider.one_way_collision = ledge
	collider.one_way_collision_margin = 5.0
	body.add_child(collider)
	world.add_child(body)


func _build_painted_terrain() -> void:
	# Generated from the same grid by tools/build_level_art.py. Splitting the
	# painting into sections lets Godot cull everything beyond the camera.
	var sections := ceili(float(width) / PAINTED_CHUNK_COLUMNS)
	for index in sections:
		var terrain := Sprite2D.new()
		terrain.centered = false
		terrain.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		terrain.position = Vector2(index * PAINTED_CHUNK_COLUMNS * TILE, 8 * TILE)
		world.add_child(terrain)
		_terrain_chunks.append(terrain)


func _update_painted_terrain() -> void:
	var span := PAINTED_CHUNK_COLUMNS * TILE
	var camera := player.get_node("Camera") as Camera2D
	var center := camera.get_screen_center_position().x
	# Keep a buffer around both the camera and the actor so portal travel and
	# camera smoothing cannot expose an unloaded chunk.
	var reach := get_viewport_rect().size.x / (2.0 * camera.zoom.x) + 180.0
	var first := floori((minf(center, player.global_position.x) - reach) / span)
	var last := floori((maxf(center, player.global_position.x) + reach) / span)
	var keep := Vector2i(clampi(first, 0, _terrain_chunks.size()), clampi(last, -1, _terrain_chunks.size() - 1))
	if keep == _visible_terrain:
		return
	_visible_terrain = keep
	for index in _terrain_chunks.size():
		var chunk := _terrain_chunks[index]
		if index < keep.x or index > keep.y:
			chunk.texture = null
		elif chunk.texture == null:
			chunk.texture = load("res://Assets/world/%s/terrain/section_%02d.png" % [theme_name, index])


func _make_hazard(first: int, end: int, y: int, marker: String) -> void:
	var pos := Vector2(first * TILE, (y + 1) * TILE)
	var span := float((end - first) * TILE)
	if marker == "!":
		place_trap("spikes", pos + Vector2(span * 0.5, 0), float(data.trap_damage), {
			"floor_span": span,
			"floor_knockup": 360.0,
		})
		return
	var hazard := HAZARD.new()
	hazard.position = pos
	hazard.configure(marker, span, float(data.trap_damage), CIRCLE_TRAP.TRAP_ART[level_index])
	world.add_child(hazard)


func place_trap(kind: String, at: Vector2, damage: float, options := {}) -> Node2D:
	var trap := CIRCLE_TRAP.new()
	trap.kind = kind
	trap.circle = level_index
	trap.position = at
	trap.damage = damage
	trap.backwards = level_index % 2 != 0
	for key in options:
		trap.set(key, options[key])
	world.add_child(trap)
	return trap


func _rect_shape(size: Vector2, offset := Vector2.ZERO) -> CollisionShape2D:
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	shape.shape = rectangle
	shape.position = offset
	return shape


func _spawn_player() -> void:
	var scene := load(KAEL_SCENE if GameState.selected_character == GameState.KAEL else PLAYER_SCENE) as PackedScene
	player = scene.instantiate()
	player.position = start_pos
	add_child(player)
	player.set_camera_limits(Rect2(0, 0, width * TILE, height * TILE))
	_art.follow(player.get_node("Camera"), player, entities.get_children())


func _setup_exit(feet: Vector2, arena: bool) -> void:
	_arena_gate = arena
	exit_area = Area2D.new()
	exit_area.name = "Exit"
	exit_area.position = feet
	exit_area.collision_layer = 0
	exit_area.collision_mask = 2
	var aperture := EXPLORATION.PORTAL_ART.PORTAL_APERTURE
	exit_area.add_child(_rect_shape(aperture.size, aperture.get_center()))
	exit_area.body_entered.connect(_on_exit)
	add_child(exit_area)

	var barrier_height := feet.y + 480.0
	exit_barrier = StaticBody2D.new()
	exit_barrier.name = "ExitBarrier"
	exit_barrier.position = feet - Vector2(0, barrier_height * 0.5)
	exit_barrier.collision_layer = 1
	exit_barrier.collision_mask = 0
	exit_barrier.add_child(_rect_shape(Vector2(42, barrier_height)))
	world.add_child(exit_barrier)

	_art.place_prop("arch", feet, 164.0, -3, 0.95)
	exit_gate = Sprite2D.new()
	var art := preload("res://scripts/world_interaction_art.gd")
	exit_gate.texture = art.sprite_texture(art.Part.GATE, level_index)
	exit_gate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	exit_gate.scale = Vector2(64, 126) / exit_gate.texture.get_size()
	exit_gate.position = feet - Vector2(0, 63)
	exit_gate.modulate = Color(0.60, 0.49, 0.55, 0.93)
	exit_gate.z_index = -1
	world.add_child(exit_gate)
	gate_label = UIStyle.label("", 10, UIStyle.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	gate_label.position = feet - Vector2(104, 151)
	gate_label.size = Vector2(208, 20)
	world.add_child(gate_label)


func _on_enemy_died() -> void:
	killed_enemies += 1
	_refresh_gate()


func _update_gate_label() -> void:
	if gate_label == null:
		return
	if _arena_gate and _boss_ready:
		gate_label.text = BOSS_DATA.CIRCLES[level_index].name
	else:
		gate_label.text = "GUARDIÁN DEL CÍRCULO" if exit_locked else "SALIDA"


func _unlock_exit() -> void:
	if not exit_locked:
		return
	exit_locked = false
	if exit_barrier != null:
		exit_barrier.queue_free()
		exit_barrier = null
	if exit_gate != null:
		var tween := create_tween()
		tween.set_parallel()
		tween.tween_property(exit_gate, "position:y", exit_gate.position.y - 46.0, 0.45)
		tween.tween_property(exit_gate, "modulate:a", 0.0, 0.45)
		Sfx.play_at("interactions/gate", exit_gate.global_position, 2)
		if is_instance_valid(exit_portal):
			Sfx.play_at("interactions/portal_open", exit_portal.global_position, 3)
	if is_instance_valid(player) and exit_area.get_overlapping_bodies().has(player):
		_on_exit.call_deferred(player)


func _on_exit(body: Node) -> void:
	if body == player and not player.dead and not _boss_ready and not exit_locked \
			and not GameState.transitioning and exploration.portal_touches_actor(exit_portal):
		exit_portal.visual.pulse()
		Sfx.play_at("interactions/portal_travel", exit_portal.global_position, 3)
		GameState.advance_level(int(data.next))


func _setup_boss_trigger() -> void:
	var profile: Dictionary = BOSS_DATA.CIRCLES[level_index].duplicate()
	profile.reward = GameState.ECONOMY.at(GameState.ECONOMY.boss_souls, level_index)
	_boss_bounds = profile.bounds * TILE
	_boss_trigger_x = float(profile.trigger) * TILE
	_arena_access = GameState.encounter == GameState.Encounter.CHECKPOINT
	var key := "%d:boss:circle" % level_index
	_boss_ready = GameState.encounter != GameState.Encounter.DEFEATED
	if not _boss_ready:
		return
	boss = BOSS.new()
	boss.name = "CircleBoss"
	boss.position = profile.spawn * TILE
	boss.hide()
	boss.profile = profile
	boss.reward_key = key
	boss.arena = _boss_bounds
	boss.finished.connect(_finish_arena)
	entities.add_child(boss)


func _refresh_gate() -> void:
	if _arena_gate or not _boss_ready:
		_unlock_exit()
	_update_gate_label()


func _begin_arena() -> void:
	if not is_instance_valid(boss) or _arena_started or not _arena_access or not can_enter_section(expansion.zones.size()):
		return
	_arena_started = true
	guardian_arena = GUARDIAN_ARENA.new()
	guardian_arena.name = "GuardianArena"
	add_child(guardian_arena)
	guardian_arena.install(self)
	var room: Rect2 = guardian_arena.span
	_boss_bounds = Vector2(room.position.x,room.end.x)
	boss.arena = _boss_bounds
	player.position = Vector2(room.position.x+180,GUARDIAN_ARENA.GROUND-3)
	player.velocity = Vector2.ZERO
	player.set_camera_limits(room)
	player.camera.reset_smoothing()
	player.camera.force_update_scroll()
	_art.set_expansion_span(room,level_index != 0)
	_art.set_guardian_backdrop(true)
	boss.global_position = Vector2(player.position.x+230,GUARDIAN_ARENA.GROUND-2)
	boss.velocity = Vector2.ZERO
	boss.phase_shifted.connect(guardian_arena.on_phase)
	exploration._notify("")
	boss.show()
	boss.activate()
	_arena_access = true
	GameState.exploration_flags["%d:route:arena_access" % level_index] = true
	GameState.encounter = GameState.Encounter.CHECKPOINT
	GameState.save_game()


func _finish_arena() -> void:
	_boss_ready = false
	gate_label.show()
	var exit_feet := exit_area.position - Vector2(88, 0)
	if is_instance_valid(guardian_arena):
		guardian_arena.queue_free()
		guardian_arena = null
		player.position = expansion._base_foot(exit_feet.x)-Vector2(0,3)
		player.velocity = Vector2.ZERO
		_art.set_expansion_span(Rect2())
		_art.set_guardian_backdrop(false)
		player.set_camera_limits(Rect2(0,0,width*TILE,height*TILE))
		player.camera.force_update_scroll()
		boss.hide()
	_refresh_gate()
	if level_index == GameState.LEVEL_SCENES.size() - 1:
		_present_victory()
	else:
		Sfx.score.accent("victory")


func _present_victory() -> void:
	if _victory_presented or GameState.encounter != GameState.Encounter.DEFEATED:
		return
	_victory_presented = true
	GameState.game_won.emit()


func _physics_process(_delta: float) -> void:
	if is_instance_valid(expansion):
		expansion.tick(_delta)
	_update_painted_terrain()
	if is_instance_valid(expansion):
		if expansion.inside:
			return
	if is_instance_valid(player) and not player.dead and not exploration.underground and player.global_position.y > _fall_y:
		player.die_in_void()
		return
	if GameState.handheld:
		_exterior_tick -= _delta
		if _exterior_tick <= 0.0:
			_exterior_tick = .24
			_update_exterior_foes()
	if is_instance_valid(player) and not player.dead and not exploration.underground:
		if level_index == GameState.LEVEL_SCENES.size() - 1 and not _boss_ready and not GameState.transitioning:
			_present_victory()
	# An enemy knocked into a ravine still counts toward opening the gate.
	for enemy in entities.get_children():
		if enemy is CharacterBody2D and not enemy.is_in_group("boss") and not enemy.dead and enemy.global_position.y > _fall_y:
			enemy.take_damage(100000.0, enemy.global_position)


func _update_exterior_foes() -> void:
	var player_x := player.global_position.x
	for foe in _exterior_foes:
		if not is_instance_valid(foe) or foe.dead:
			continue
		var awake := foe.is_physics_processing()
		var radius := 1170.0 if awake else 970.0
		if awake != (absf(foe.global_position.x - player_x) < radius):
			foe.set_physics_process(not awake)
			foe.sprite.speed_scale = 0.0 if awake else 1.0
			foe.aura.enabled = not awake
