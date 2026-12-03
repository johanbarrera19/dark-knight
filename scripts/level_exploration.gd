extends Node2D

const BOSS := preload("res://scripts/circle_boss.gd")
const BOSS_DATA := preload("res://scripts/circle_boss_data.gd")
const DATA := preload("res://scripts/exploration_data.gd")
const OBJECT := preload("res://scripts/exploration_object.gd")
const ARCHITECTURE := preload("res://scripts/exploration_architecture.gd")
const OVERLAY := preload("res://scripts/rest_altar.gd")
const SURFACES := preload("res://scripts/level_art_surfaces.gd")
const PORTAL_ART := preload("res://scripts/sanctuary_art.gd")
# Keep portals below combat visuals that use the default canvas depth.
const PORTAL_Z := -1
const LIGHT := preload("res://Assets/fx/light.png")
const FLAME := preload("res://Assets/world/props/flame.gdshader")
const TILE := LevelData.TILE
const MIDPOINT_ALTARS := [Vector2(43.8, 13), Vector2(46.2, 13), Vector2(47.4, 13), Vector2(54.7, 13)]
const CRYPT := Rect2(-410, -320, 820, 464)

var underground := false
var _mini: Node2D
var _level: Node2D
var _actor: CharacterBody2D
var _art: Node2D
var _floor: RefCounted
var _spec: Dictionary
var _base_bounds: Rect2
var _crypt_origin: Vector2
var _entrance: Vector2
var _far_exit: Vector2
var _altar: Vector2
var _midpoint_altar: Vector2
var _entrance_node: Node2D
var _shortcut: Node2D
var _inner_exit: Node2D
var _bridge: StaticBody2D
var _grille: StaticBody2D
var _targets: Array[Dictionary]
var _altars: Array[Node2D] = []
var _nearby_altar: Node2D
var _checkpoint_near: Node2D
var _target: Dictionary
var _prompt: Label
var _touch_caption: CenterContainer
var _toast: Label
var _toast_timer := 0.0
var _touch_key: TextureRect
var _transit := false


func install(level: Node2D, actor: CharacterBody2D, art: Node2D) -> void:
	_level = level
	_actor = actor
	_art = art
	_floor = SURFACES.new(level.map_rows)
	_base_bounds = Rect2(0, 0, level.width * TILE, level.height * TILE)
	if level.level_index >= DATA.CIRCLES.size():
		_build_hint()
		return
	_spec = DATA.CIRCLES[level.level_index]
	_entrance = _spec.entrance * TILE
	_far_exit = _spec.exit * TILE
	var initial: Rect2 = _floor.terrain_at(floori(actor.position.x/TILE)+2)
	_altar = Vector2(clampf(actor.position.x+78,initial.position.x+18,initial.end.x-18),initial.position.y)
	var midpoint: Rect2 = _floor.terrain_at(floori(MIDPOINT_ALTARS[level.level_index].x))
	_midpoint_altar = Vector2(clampf(MIDPOINT_ALTARS[level.level_index].x*TILE,midpoint.position.x+18,midpoint.end.x-18),midpoint.position.y)
	_crypt_origin = Vector2(_entrance.x, _base_bounds.end.y + 420.0)
	_build_exterior()
	_place_memory(_altar + Vector2(146, 0))
	_build_crypt()
	_place_miniboss()
	_build_arena()
	_build_hint()
	if GameState.checkpoint_section == -1 and GameState.sanctuary in [_id("altar"), _id("midpoint")]:
		var respawn := _altar if GameState.sanctuary == _id("altar") else _midpoint_altar
		_actor.position = respawn + Vector2(0, -2)
		_actor.invuln = maxf(_actor.invuln, 1.0)
		_actor.get_node("Camera").reset_smoothing()


func _place_memory(at: Vector2) -> void:
	var stone := _object("inscription", at)
	var circle: int = _level.level_index
	var title: String = "El sello · " + InfernoStory.SEALS[circle]
	_watch(stone, "Escuchar el recuerdo", _read.bind(title, InfernoStory.memory(GameState.selected_character, circle)))


func _id(tag: String) -> String:
	return "%d:explore:%s" % [_level.level_index, tag]


func _found(tag: String) -> bool:
	return GameState.exploration_flags.has(_id(tag))


func _build_exterior() -> void:
	var ledge := _ledge_texture()
	for shelf: Vector3 in _spec.ledges:
		var length := shelf.z * TILE
		_platform(Vector2(shelf.x * TILE, shelf.y * TILE), length, 12, true, ledge)
	# One platform above the existing crypt approach doubles as the chain's frame.
	_altar = _place_altar(_altar, "altar")
	_midpoint_altar = _place_altar(_midpoint_altar, "midpoint")
	var cache := _object("common", _altar - Vector2(79, 0))
	if not _floor.floor_near(cache.position, 1.0, 1.0).has_area():
		cache.position = _altar + Vector2(79, 0)
	_watch_cache(cache, "supplies", GameState.ECONOMY.supply_souls, "")
	for index in _spec.props.size():
		var prop: Array = _spec.props[index]
		_object(prop[0], Vector2(prop[1], prop[2]) * TILE, "container_%d" % index, 13.0, 2)

	_entrance_node = _object("hatch", _entrance)
	_entrance_node.visible = _spec.access == "veiled" or _found("entrance")
	_entrance_node.openness = 1.0 if _entrance_node.visible else 0.0
	_watch(_entrance_node, "Descender al pasadizo", _enter_crypt)
	_shortcut = _object("hatch", _far_exit)
	_shortcut.visible = _found("shortcut")
	_shortcut.openness = 1.0 if _shortcut.visible else 0.0
	_watch(_shortcut, "Usar el atajo", func() -> void: _travel(_crypt_origin + Vector2(331, -105), true))

	match _spec.access:
		"wall":
			_art.place_grounded("broken_lancet", _entrance, 91.0, -3, 0.70)
			var wall := _object("wall", _entrance, "entrance", 40.0)
			wall.broken.connect(_reveal_entrance)
		"lever", "chain":
			var switch := _object(_spec.access, _spec.switch * TILE, "entrance" if _spec.access == "chain" else "", 18.0 if _spec.access == "chain" else 0.0)
			if _spec.access == "lever":
				switch.openness = 1.0 if _found("entrance") else 0.0
				_watch(switch, "Accionar la palanca", func() -> void:
					if GameState.claim_discovery(_id("entrance")):
						switch.animate_open()
						_reveal_entrance()
					else:
						_notify("La reja ya está abierta."), "entrance")
				_art.place_grounded("broken_lancet", _entrance, 88.0, -3, 0.72)
			else:
				switch.broken.connect(_reveal_entrance)
				_art.place_grounded("chain_gantry", switch.position + Vector2(10, 0), 87.0, -3, 0.87)
				var stand := _object("inscription", switch.position + Vector2(-24, 0))
				_watch(stand, "Leer inscripción", func() -> void:
					_read("El contrapeso", "Cuando ceda el eslabón, se abrirá el paso al relicario. No se incline sobre el pozo."))
		"veiled":
			_art.place_grounded("broken_lancet", _entrance, 98.0, -3, 0.90)
			var veil := Sprite2D.new()
			veil.texture = preload("res://Assets/world/props/banner.png")
			veil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var size := veil.texture.get_size()
			veil.scale = Vector2(49, 81) / size
			veil.position = _entrance - Vector2(0, 40.5)
			veil.z_index = -2
			add_child(veil)
			var sway := veil.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			sway.tween_property(veil, "rotation", -0.025, 1.3)
			sway.tween_property(veil, "rotation", 0.025, 1.5)
			_entrance_node.openness = 0.7


func _reveal_entrance() -> void:
	_entrance_node.show()
	_entrance_node.animate_open()
	_notify("Se ha abierto un pasadizo.")
	Sfx.play_at("interactions/gate", _entrance, 2)
	FX.dust(self, _entrance, 14)


func _build_crypt() -> void:
	var room := ARCHITECTURE.new()
	room.chamber_rect = Rect2(CRYPT.position, Vector2(CRYPT.size.x, 456))
	room.material_tone = _spec.color
	room.circle = _level.level_index
	room.position = _crypt_origin
	room.z_index = -5
	add_child(room)

	var ledge := _ledge_texture()
	var floor_texture: Texture2D = load("res://Assets/world/%s/masonry.png" % _level.theme_name)
	var pit: Vector3 = _spec.pit
	_platform(_crypt_origin + Vector2(-410, 0), 410 + pit.x, 144, false, floor_texture)
	_platform(_crypt_origin + Vector2(pit.y, 0), 410 - pit.y, 144, false, floor_texture)
	_platform(_crypt_origin + Vector2(pit.x, pit.z), pit.y - pit.x, 144 - pit.z, false, floor_texture)
	_platform(_crypt_origin + Vector2(pit.x, pit.z * 0.5), 58, 12, true, ledge)
	_platform(_crypt_origin + Vector2(pit.y - 63, pit.z * 0.54), 63, 12, true, ledge)
	_platform(_crypt_origin + Vector2(-281, -57), 110, 12, true, ledge)
	_platform(_crypt_origin + Vector2(-174, -104), 90, 12, true, ledge)
	_platform(_crypt_origin + Vector2(146, -54), 69, 12, true, ledge)
	_platform(_crypt_origin + Vector2(241, -104), 140, 12, true, ledge)
	_platform(_crypt_origin + Vector2(-412, -320), 21, 322, false, floor_texture)
	_platform(_crypt_origin + Vector2(389, -320), 21, 322, false, floor_texture)
	_platform(_crypt_origin + Vector2(-410, -321), 820, 20, false, floor_texture)

	_bridge = _platform(_crypt_origin + Vector2(pit.x - 3, 0), pit.y - pit.x + 6, 10, true, ledge)
	_grille = _platform(_crypt_origin + Vector2(222, -290), 12, 290, false, floor_texture)
	_trim_grille()
	_set_shortcut(_found("shortcut"))

	var winch := _object("lever", _crypt_origin + Vector2(-134, -104))
	winch.openness = 1.0 if _found("shortcut") else 0.0
	_watch(winch, "Bajar puente y levantar reja", func() -> void:
		if not GameState.claim_discovery(_id("shortcut")):
			_notify("No se pudo registrar el atajo.")
			return
		winch.animate_open()
		_set_shortcut(true, true)
		_notify("Atajo desbloqueado.")
		Sfx.play_at("interactions/shortcut", winch.global_position, 3)
		FX.dust(self, _bridge.position + Vector2(75, 0), 18), "shortcut")

	var back := _object("hatch", _crypt_origin + Vector2(-337, 0))
	back.openness = 1.0
	_watch(back, "Regresar a la entrada", func() -> void: _travel(_entrance + Vector2(0, -2), false))
	_inner_exit = _object("hatch", _crypt_origin + Vector2(328, -104))
	_inner_exit.openness = 1.0
	_inner_exit.visible = _found("shortcut")
	_watch(_inner_exit, "Salir por el atajo", func() -> void: _travel(_far_exit + Vector2(0, -2), false))

	var chest := _object(_spec.cache, _crypt_origin + Vector2(278, -104))
	_watch_cache(chest, "reliquary", GameState.ECONOMY.at(GameState.ECONOMY.reliquary_souls, _level.level_index), _spec.item)
	if _level.level_index == 3:
		_level.place_trap("rune", _crypt_origin + Vector2(258, -104), 14)
	var tablet := _object("inscription", _crypt_origin + Vector2(172, 0))
	_watch(tablet, "Leer inscripción", func() -> void: _read(_spec.chamber, _spec.secret))
	var urn_site := Vector2(160, -54)
	if _level.level_index >= 2:
		urn_site = Vector2((pit.x + pit.y) * 0.5, pit.z)
	_object("urn", _crypt_origin + urn_site, "crypt_urn", 18, 3)
	for x in [-285, maxi(138, int(pit.y) + 10), 317]:
		var at := _crypt_origin + Vector2(x, -104 if x == 317 else 0)
		_crypt_lamp(at)
	_crypt_lamp(_crypt_origin + Vector2(195, -54))
	var reliquary_scenery := [
		["graves", "scattered_bones", "skulls"], ["fallen_guard", "scattered_bones", "window"],
		["skulls", "scattered_bones", "demon"], ["pillar", "throne", "demon"],
	]
	var set_pieces: Array = reliquary_scenery[_level.level_index]
	var entry_height := 117.0 if _level.level_index >= 2 else 57.0
	_art.place_prop(set_pieces[0], _crypt_origin + Vector2(-371, 0), entry_height, -3, 0.88)
	_art.place_prop(set_pieces[1], _crypt_origin + Vector2(pit.x + 42, pit.z), 57, -3, 0.82)
	_art.place_prop(set_pieces[2], _crypt_origin + Vector2(324, 0), 145, -3, 0.85)


func _place_miniboss() -> void:
	if not BOSS_DATA.MINIBOSSES.has(_level.level_index) or _found("miniboss"):
		return
	var settings: Dictionary = BOSS_DATA.MINIBOSSES[_level.level_index].duplicate()
	settings.reward = GameState.ECONOMY.at(GameState.ECONOMY.miniboss_souls, _level.level_index)
	_mini = BOSS.new()
	_mini.name = "ReliquaryMiniboss"
	_mini.profile = settings
	_mini.position = _crypt_origin + settings.spawn
	_mini.set_meta("spawn_point", _mini.position)
	_mini.arena = Vector2(_crypt_origin.x, _crypt_origin.x) + settings.bounds
	_mini.reward_key = _id("miniboss")
	_mini.is_miniboss = true
	add_child(_mini)


func _set_shortcut(opened: bool, animate := false) -> void:
	_bridge.visible = opened
	_bridge.set_deferred("collision_layer", 1 if opened and not animate else 0)
	_grille.set_deferred("collision_layer", 0 if opened else 1)
	_shortcut.visible = opened
	if opened and animate:
		_shortcut.animate_open()
	else:
		_shortcut.openness = float(opened)
	if is_instance_valid(_inner_exit):
		_inner_exit.visible = opened
	if not animate:
		_grille.visible = not opened
		return
	_bridge.rotation = -0.56
	var motion := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_property(_bridge, "rotation", 0.0, 0.56)
	motion.tween_property(_grille, "position:y", _grille.position.y - 160, 0.68)
	motion.tween_property(_grille, "modulate:a", 0.0, 0.68)
	await motion.finished
	_bridge.collision_layer = 1
	_grille.hide()


func _trim_grille() -> void:
	_grille.get_child(1).hide()
	var art := preload("res://scripts/world_interaction_art.gd")
	var grate := Sprite2D.new()
	grate.texture = art.sprite_texture(art.Part.GATE, _level.level_index)
	grate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	grate.position = Vector2(6, 145)
	grate.scale = Vector2(23, 290) / grate.texture.get_size()
	_grille.add_child(grate)


func _build_arena() -> void:
	var range_in_tiles: Vector2 = _spec.arena
	var variants := [
		["graves", "roots", "skulls"], ["gibbet", "fallen_guard", "skulls"],
		["skulls", "scattered_bones", "skulls"], ["demon", "scattered_bones", "throne"],
	]
	var scenery: Array = variants[_level.level_index]
	for index in 3:
		var x := lerpf(range_in_tiles.x + 1.5, range_in_tiles.y - 1.8, float(index) * 0.5)
		var spot := Vector2(x * TILE, 15 * TILE)
		var band: Rect2 = _floor.floor_near(spot, 2, 0)
		if not band.has_area():
			continue
		_art.place_grounded(scenery[index], spot, 79.0 if index == 0 else 49.0, -1, 0.77)
		if _level.level_index == 2:
			_art._ground_trace(spot, preload("res://Assets/fx/blood_pool.png"), 86.0, Color("#7b302f"))
			_art._place_lamp(spot + Vector2(31, 0), false)


func _crypt_lamp(at: Vector2) -> void:
	var lamp := Sprite2D.new()
	lamp.texture = load("res://Assets/world/%s/iron_lamp.png" % _level.theme_name)
	lamp.position = at - Vector2(0, float(lamp.texture.get_height()) * 0.5)
	lamp.z_index = -2
	add_child(lamp)
	var fire := _add_light(lamp, Vector2(0, -15), Color("#ed9a64"), 0.55)
	var flame := ColorRect.new()
	flame.size = Vector2(14, 22)
	flame.position = Vector2(-7, -28)
	flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = FLAME
	material.set_shader_parameter("seed", fmod(at.x, TAU))
	flame.material = material
	lamp.add_child(flame)
	var flicker := fire.create_tween().set_loops()
	flicker.tween_property(fire, "energy", 0.37, 0.33)
	flicker.tween_property(fire, "energy", 0.55, 0.24)


func _add_light(parent: Node2D, position_on_prop: Vector2, tint: Color, energy: float) -> PointLight2D:
	var light := PointLight2D.new()
	light.color = tint
	light.texture = LIGHT
	light.position = position_on_prop
	light.texture_scale = 0.68
	light.energy = energy
	parent.add_child(light)
	return light


func _ledge_texture() -> Texture2D:
	return load("res://Assets/world/%s/ledge_art.png" % _level.theme_name)


func _platform(at: Vector2, width: float, height: float, one_way: bool, texture: Texture2D) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.set_meta("audio_surface", "wood" if one_way else "stone")
	body.position = at
	body.collision_layer = 1
	body.collision_mask = 0
	var collider := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(width, height)
	collider.shape = box
	collider.position = box.size * 0.5
	collider.one_way_collision = one_way
	collider.one_way_collision_margin = 5.0
	body.add_child(collider)
	var facing := Sprite2D.new()
	facing.texture = texture
	facing.centered = false
	facing.self_modulate = Color("#b6aaa5")
	if one_way:
		facing.position.y = -2.0
		facing.scale = Vector2(width, clampf(width * 0.34, 17.0, 52.0)) / texture.get_size()
	else:
		facing.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		facing.region_enabled = true
		facing.region_rect = Rect2(0, 0, width, height)
	body.add_child(facing)
	add_child(body)
	return body


func _object(kind: String, at: Vector2, tag := "", toughness := 0.0, reward := 0) -> Node2D:
	var prop := OBJECT.new()
	prop.position = at
	prop.kind = kind
	prop.id = _id(tag)
	prop.hit_points = toughness
	prop.reward = reward
	prop.z_index = PORTAL_Z if kind == "hatch" else 2
	if kind == "hatch":
		prop.z_as_relative = false
		prop.add_to_group("world_portals")
	if kind == "wall":
		prop.dimensions = Vector2(36, 74)
	elif kind == "chain":
		prop.dimensions = Vector2(28, 72)
	add_child(prop)
	return prop


func _watch(node: Node2D, prompt: String, callback: Callable, until_claimed := "", available := Callable()) -> void:
	_targets.append({"node": node, "prompt": prompt, "call": callback, "until_claimed": until_claimed, "available": available})


func portal_touches_actor(portal: Node2D) -> bool:
	# A head reaching through a one-way shelf must not activate the portal above it.
	if portal.to_local(_actor.global_position).y > 4.0:
		return false
	var body := _actor.get_node("Body") as CollisionShape2D
	var size := (body.shape as RectangleShape2D).size
	var center := portal.to_local(body.global_position)
	return PORTAL_ART.PORTAL_APERTURE.intersects(Rect2(center - size * 0.5, size))


func _watch_cache(cache: Node2D, tag: String, amount: int, item: String) -> void:
	amount = clampi(amount,20,60) if amount > 0 else 0
	cache.z_index = 1
	cache.openness = 1.0 if _found(tag) else 0.0
	var tier := {"common": "común", "rare": "raro", "legendary": "legendario"}
	_watch(cache, "Abrir cofre " + String(tier[cache.kind]), func() -> void:
		if not GameState.claim_discovery(_id(tag), amount, item):
			_notify("No se pudo registrar la recompensa.")
			return
		cache.animate_open()
		_actor.skill_energy.restore(25)
		FX.soul_trail(self,cache.global_position-Vector2(0,25),_actor.global_position-Vector2(0,42),Color.WHITE)
		var cue: String = "chest" if cache.kind == "common" else "chest_" + cache.kind
		Sfx.play_at("interactions/" + cue, cache.global_position, 3)
		FX.spark(self, cache.position - Vector2(0, 26), OBJECT.TONES[cache.kind], 22)
		var text := "+%d almas" % amount
		if not item.is_empty():
			text += "  ·  " + ("Ascua de forja" if item == "ember" else item)
		_notify(text), tag)


func _build_hint() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 21
	add_child(layer)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if preload("res://scripts/screen_layout.gd").mobile_hud():
		_touch_caption = CenterContainer.new()
		_touch_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(_touch_caption)
		_touch_caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		_touch_caption.offset_left = -200.0
		_touch_caption.offset_right = 200.0
		_touch_caption.offset_top = 91.0
		_touch_caption.offset_bottom = 112.0
		_touch_caption.hide()
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_touch_caption.add_child(row)
		var key := TextureRect.new()
		key.texture = preload("res://Assets/ui/mobile/explore_interact.png")
		key.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		key.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		key.custom_minimum_size = Vector2(20, 20)
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(key)
		_touch_key = key
		_prompt = InfernoStyle.lettering("", 12, UIStyle.BONE)
		_prompt.add_theme_color_override("font_outline_color", Color("#160d13"))
		_prompt.add_theme_constant_override("outline_size", 4)
		row.add_child(_prompt)
	else:
		_prompt = _caption(root, 276, UIStyle.BONE)
	_toast = _caption(root, 247, UIStyle.GOLD)


func _caption(root: Control, y: float, tint: Color) -> Label:
	var label := InfernoStyle.lettering("", 12, tint)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_outline_color", Color("#160d13"))
	label.add_theme_constant_override("outline_size", 4)
	root.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	label.position += Vector2(-230, y - 180)
	label.size = Vector2(460, 21)
	return label


func _set_prompt(message: String) -> void:
	var pad := GameState.controller.active_device >= 0
	var binding := GameState.controller.hint("explore_interact") if pad else "F"
	if is_instance_valid(_touch_caption):
		_touch_caption.visible = not message.is_empty()
		_touch_key.visible = not pad
		_prompt.text = binding + "   " + message if pad and not message.is_empty() else message
	else:
		_prompt.text = "" if message.is_empty() else binding + "   " + message


func _physics_process(delta: float) -> void:
	_target = {}
	if _toast_timer > 0.0:
		_toast_timer -= delta
		_toast.modulate.a = clampf(_toast_timer * 3.0, 0.0, 1.0)
	if GameState.boss_is_final:
		_toast.hide()
	else:
		_toast.show()
	if _transit or _actor.dead or GameState.boss_is_final:
		_set_prompt("")
		return
	Sfx.altar_near(_closest_altar())
	if not underground and not bool(_level.get("_arena_started")):
		_autosave_at_altar()
	if underground and is_instance_valid(_mini) and not _mini.active and not _mini.dead and absf(_actor.position.y - _mini.position.y) < 55.0 and _actor.position.distance_to(_mini.position) < 138.0:
		_mini.activate()
	if underground and _actor.global_position.y > _crypt_origin.y + 147.0:
		_actor.die_in_void()
		return
	var best := 65.0
	for target in _targets:
		var node: Node2D = target.node
		if not node.visible or (not String(target.until_claimed).is_empty() and _found(target.until_claimed)):
			continue
		if target.available.is_valid() and not target.available.call():
			continue
		var offset := node.global_position - _actor.global_position
		var kind: String = node.kind
		var reach := 53.0 if kind == "altar" else best
		if kind == "hatch":
			if not portal_touches_actor(node):
				continue
		elif absf(offset.y) > (19.0 if kind == "altar" else 32.0):
			continue
		var distance := offset.length()
		if distance <= best and distance < reach:
			best = distance
			_target = target
	_set_prompt(String(_target.get("prompt", "")))


func _autosave_at_altar() -> void:
	var nearby: Node2D
	for marker in _altars:
		var offset := marker.global_position - _actor.global_position
		if absf(offset.x) < 48.0 and absf(offset.y) < 38.0:
			nearby = marker
			break
	if nearby == _checkpoint_near:
		return
	_checkpoint_near = nearby
	if not is_instance_valid(nearby):
		return
	var expansion: Variant = _level.get("expansion")
	var section := int(expansion.current) if is_instance_valid(expansion) and expansion.inside else -1
	if section >= (_level.expansion.zones.size() if is_instance_valid(_level.expansion) else 0) or (section < GameState.checkpoint_section and GameState.checkpoint_section >= 0):
		return
	if GameState.activate_checkpoint(str(nearby.get("id")), section, nearby.global_position):
		_notify("Punto de control guardado")
	else:
		_checkpoint_near = null


func _closest_altar() -> Node2D:
	if is_instance_valid(_nearby_altar):
		var offset := _nearby_altar.global_position - _actor.global_position
		if absf(offset.y) < 68.0 and offset.length_squared() < 178.0 * 178.0:
			return _nearby_altar
	var nearest: Node2D
	var best := 152.0 * 152.0
	for altar in _altars:
		var delta := altar.global_position - _actor.global_position
		var distance := delta.length_squared()
		if absf(delta.y) < 57.0 and distance < best:
			best = distance
			nearest = altar
	_nearby_altar = nearest
	return _nearby_altar


func _unhandled_input(event: InputEvent) -> void:
	if not GameState.controller.action_pressed(event, "explore_interact") or event.is_echo():
		return
	if _target.is_empty():
		if event is InputEventAction and not GameState.transitioning and not get_tree().paused and not _actor.dead:
			_notify("Acércate a una inscripción, cofre o mecanismo.")
		return
	if get_tree().paused or _transit or _actor.dead or GameState.transitioning:
		return
	var tag: String = _target.until_claimed
	if not tag.is_empty() and _found(tag):
		return
	if _target.available.is_valid() and not _target.available.call():
		return
	var marker = _target.node
	if marker.kind == "hatch" and (not marker.is_visible_in_tree() or not portal_touches_actor(marker)):
		return
	get_viewport().set_input_as_handled()
	if marker.kind in ["altar", "hatch"]:
		marker.visual.pulse()
		FX.spark(self, marker.position - Vector2(0, 30), marker.visual._tint, 9)
		if marker.kind == "hatch":
			Sfx.play_at("ui/secret", marker.global_position, 2, -4.0)
	var action: Callable = _target["call"]
	action.call()


func _notify(message: String) -> void:
	_toast.text = message
	_toast.modulate.a = 1.0
	_toast_timer = 3.0


func _enter_crypt() -> void:
	_travel(_crypt_origin + Vector2(-318, -2), true)


func _travel(destination: Vector2, below: bool, limit_override := Rect2(), arrival := Callable(), quick_phase := false) -> void:
	_transit = true
	GameState.transitioning = true
	_set_prompt("")
	get_tree().paused = true
	await GameState.fade_to(1.0, 0.10 if quick_phase else 0.19)
	underground = below
	if not below and is_instance_valid(_mini):
		if _mini.active:
			_mini.reset_optional_encounter()
		elif _mini.dead:
			GameState.hide_boss()
	_actor.position = destination
	_actor.velocity = Vector2.ZERO
	var bounds := Rect2(_crypt_origin + CRYPT.position, CRYPT.size) if below else _base_bounds
	if limit_override.has_area():
		bounds = limit_override
	_actor.set_camera_limits(bounds)
	_actor.get_node("Camera").force_update_scroll()
	_art.set_underground(below)
	if arrival.is_valid():
		arrival.call()
	await GameState.fade_to(0.0, 0.12 if quick_phase else 0.24)
	get_tree().paused = false
	Sfx.play_at("interactions/portal_travel", _actor.global_position, 3)
	GameState.transitioning = false
	_transit = false
	if below:
		var reward := GameState.ECONOMY.at(GameState.ECONOMY.chamber_souls, _level.level_index)
		if GameState.claim_discovery(_id("chamber_discovered"), reward):
			_actor.skill_energy.restore(28)
			_notify("%s · +%d almas" % [_spec.chamber, reward])
			Sfx.play("ui/secret")
		else:
			_notify(_spec.chamber)


func _place_altar(at: Vector2, tag: String, support := Rect2(), local_floor: RefCounted = null,
		floor_origin := 0.0) -> Vector2:
	var surface := _floor if local_floor == null else local_floor
	var local_at := at - Vector2(floor_origin, 0)
	var band: Rect2 = support if support.has_area() else surface.floor_near(local_at, 2.0, 2.0)
	band = surface.altar_floor(local_at, band)
	if band.has_area():
		var padding := minf(63.0, band.size.x / 2.0)
		var minimum := band.position.x + padding + floor_origin
		var maximum := band.end.x - padding + floor_origin
		at = Vector2(clampf(at.x, minimum, maximum), band.position.y)
		var center := at.x
		for index in 9:
			var delta := ceili(index / 2.0) * 24.0 * (1 if index % 2 == 0 else -1)
			at.x = clampf(center + delta, minimum, maximum)
			if not _targets.any(func(target): return target.node.position.distance_to(at) < 68.0):
				break
			if index == 8:
				at.x = center
	var marker := _object("altar", at, tag)
	marker.z_index = 0
	_altars.append(marker)
	_watch(marker, "Nexo de las Almas", _at_altar.bind(marker))
	return at


func _at_altar(marker: Node2D) -> void:
	var side := -1.0 if _actor.global_position.x < marker.global_position.x else 1.0
	_actor.global_position = marker.global_position + Vector2(side * 24, -2)
	_actor.velocity = Vector2.ZERO
	var altar := OVERLAY.new()
	add_child(altar)
	altar.open_sanctuary(marker.id)


func _read(title: String, inscription: String) -> void:
	var inscription_panel := OVERLAY.new()
	add_child(inscription_panel)
	inscription_panel.read(title, inscription)
