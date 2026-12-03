extends Node2D

const GROUND := 720.0
const LEFT := -4800.0
const PROP_PLANS := [
	[["spectral_grave",250,115],["funerary_shrine",680,215],["moss_cross",1150,128]],
	[["demon_censer",270,160],["chain_reliquary",795,195],["thorn_statue",1290,194]],
	[["bone_altar",240,148],["fossil_jaw",730,232],["bone_altar",1320,120]],
	[["gilded_guard",340,198],["gilded_guard",1280,230]],
	[["dead_cypress",240,164],["skiff",570,94],["styx_ruin",1100,243],["skiff",1470,73]],
	[["sarcophagus",260,86],["tomb_statue",580,195],["dis_glass",1090,325],["sarcophagus",1500,86]],
	[["river_bastion",220,218],["basalt_ruin",540,196],["fallen_guard",1020,61],["basalt_ruin",1460,229]],
	[["fraud_cage",260,156],["fraud_statue",650,242],["fraud_arch",1250,250],["fraud_mask",1560,163]],
	[["ice_chain",225,240],["frozen_soul",660,196],["ice_arch",1220,268],["ice_chain",1610,224]],
]
const TRAPS := [["hands","rune"],["guillotine","rune"],["poison","flame"],["crusher","flame"],["hands","poison"],["flame","rune"],["blood","cinder"],["poison","rune"],["icicle","frost"]]
const MINIONS := [2,1,3,0,2,4,3,4,0]
var span: Rect2
var _level: Node2D
var _traps: Array[Node2D]
var _minions: Array[Node2D]
var _time := 0.0
var _visual_step := 0.0
var _phase := 0
var _window := 0.0
var _next_hazard := 0.0

func install(level: Node2D) -> void:
	_level = level
	level.boss.reinforcements_called.connect(_summon)
	var circle: int = level.level_index
	var width := maxf(1550.0 + 64.0*circle,level.get_viewport_rect().size.x*2.42)
	span = Rect2(LEFT,GROUND-515,width,665)
	position.x = LEFT
	var deck := StaticBody2D.new()
	deck.position = Vector2(width*0.5,GROUND+55)
	deck.add_child(level._rect_shape(Vector2(width,110)))
	add_child(deck)
	var slab: Texture2D = load("res://Assets/world/%s/arena_floor.png" % level.theme_name)
	for offset in range(0,ceili(width),768):
		var floor_art := Sprite2D.new()
		floor_art.texture = slab
		floor_art.centered = false
		floor_art.region_enabled = true
		floor_art.region_rect = Rect2(0,0,minf(768,width-offset),192)
		floor_art.position = Vector2(offset,GROUND)
		add_child(floor_art)
	for entry in PROP_PLANS[circle]:
		var at := Vector2(LEFT+float(entry[1]),GROUND+2)
		var prop: Sprite2D = level._art.place_prop(entry[0],at,entry[2],-4,0.82)
		prop.reparent(self)
	for side in [24.0,width-24.0]:
		var wall := StaticBody2D.new()
		wall.position = Vector2(side,GROUND-287)
		wall.add_child(level._rect_shape(Vector2(48,574)))
		add_child(wall)
		var door: Sprite2D = level._art.place_prop("arch",Vector2(LEFT+side,GROUND),335,-2,0.98)
		door.reparent(self)
		var mist: Sprite2D = level._art.place_prop("relief",Vector2(LEFT+side,GROUND),255,-8,0.55)
		mist.reparent(self)
	for i in 4:
		var x := LEFT+width*(0.20+i*0.20)
		var trap: Node2D = level.place_trap(TRAPS[circle][i%2], Vector2(x,GROUND), 8+circle*2, {"controlled":true,"cycle_speed":1.0+float(circle)*0.09})
		trap.reparent(self)
		_traps.append(trap)
	_next_hazard = 4.8
	queue_redraw()


func on_phase(phase: int) -> void:
	_phase = phase
	_window = 2.8


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_level) or _level.player.dead or not _level.boss.active:
		return
	_time += delta
	_visual_step -= delta
	if _visual_step <= 0.0:
		_visual_step = 1.0/25.0 if GameState.handheld else 1.0/45.0
		queue_redraw()
	if _phase == 0:
		return
	_window -= delta
	_next_hazard -= delta
	if _next_hazard <= 0 and _window <= 0:
		_next_hazard = 5.8-_phase*0.4
		var nearest: Node2D
		var distance := INF
		for trap in _traps:
			var gap: float = absf(trap.global_position.x-_level.player.global_position.x)
			if gap < distance:
				nearest = trap
				distance = gap
		if distance < 225.0:
			nearest.trigger()


func _summon() -> void:
	_minions = _minions.filter(func(foe): return is_instance_valid(foe) and not foe.dead)
	if _minions.size() >= 2:
		return
	var actor: Node2D = _level.player
	var boss: Node2D = _level.boss
	var side := -1.0 if actor.position.x < boss.position.x else 1.0
	var at := Vector2(clampf(actor.position.x-side*260,span.position.x+76,span.end.x-76),GROUND)
	FX.invocation(self,at-Vector2(0,35),[0,5,4,3,0,4,5,5,0][_level.level_index],100,0.72)
	await get_tree().create_timer(0.75,false).timeout
	if not boss.active or actor.dead:
		return
	var enemy: CharacterBody2D = _level.ENEMY_SCENE.instantiate()
	enemy.enemy_type = MINIONS[_level.level_index]
	if _level.level_index >= 4:
		enemy.variant = [1, 4, 6, 5, 1][_level.level_index - 4]
	add_child(enemy)
	enemy.global_position = at-Vector2(0,2)
	enemy.hp = 40+_level.level_index*8
	enemy.max_hp = enemy.hp
	enemy.modulate = Color(0.82,0.77,0.96)
	_minions.append(enemy)


func _draw() -> void:
	if _level == null or not span.has_area():
		return
	var tint: Color = _level.boss.profile.effect
	var smoke := preload("res://Assets/fx/smoke.png")
	for i in (7 if GameState.handheld else 11):
		var x := fposmod(i*181.0+_time*(8+i%4),span.size.x)
		var y := GROUND-82.0-float(i%4)*52.0
		draw_texture_rect(smoke,Rect2(x-100,y,200,55),false,Color(tint,0.17))
	for i in (8 if GameState.handheld else 13):
		var x := fposmod(i*147.0+sin(_time*0.9+i)*20,span.size.x)
		var y := GROUND-28.0-fposmod(i*23.0+_time*(10+i%5),290.0)
		var frame := int(_time*10+i)%8
		draw_texture_rect_region(FX.SOUL_ART,Rect2(x,y,18,18),Rect2(frame*48,0,48,48),Color(tint,0.62))
