extends Node2D
## Capas ambientales, arquitectura y luces de la campaña.

const SMOKE := preload("res://Assets/fx/smoke.png")
const LIGHT := preload("res://Assets/fx/light.png")
const SHADOW := preload("res://Assets/fx/shadow.png")
const BLOOD := preload("res://Assets/fx/blood_pool.png")
const WINGS := preload("res://Assets/world/interactions/dusk_wings.png")
const WEB := preload("res://Assets/world/interactions/ledge_web.png")
const SURFACES := preload("res://scripts/level_art_surfaces.gd")
const PORTAL_ART := preload("res://scripts/sanctuary_art.gd")
const FLAME_SHADER := preload("res://Assets/world/props/flame.gdshader")
const DRIP_SHADER := preload("res://Assets/world/props/drips.gdshader")
const TILE := LevelData.TILE

const DEPTH_SHADER := preload("res://Assets/world/props/scenery_depth.gdshader")

const DEEP_PROFILES := {
	"malebolge": {"haze": Color("#65597e42"), "dust": Color("#b7bd817f"), "ink": Color("#333341"), "stone": Color("#d1c8b2")},
	"cocytus": {"haze": Color("#546b9559"), "dust": Color("#b9dcff85"), "ink": Color("#27374b"), "stone": Color("#c2d7e5")},
	"styx": {"haze": Color("#527b6750"), "dust": Color("#aad8b46a"), "ink": Color("#29443a"), "stone": Color("#b4d6bc")},
	"dis": {"haze": Color("#853c2c42"), "dust": Color("#f8884673"), "ink": Color("#4d3027"), "stone": Color("#edc49a")},
	"violence": {"haze": Color("#822a3650"), "dust": Color("#f37a6970"), "ink": Color("#44282d"), "stone": Color("#f4baa6")},
}
const DEEP_DETAILS := {
	"malebolge": [["fraud_mask",52],["scattered_bones",24],["fraud_cage",49]],
	"cocytus": [["frozen_soul",56],["ice_icicle",52],["fallen_guard",32]],
	"styx": [["skiff",42],["scattered_bones",19],["gnarled_roots",38]],
	"dis": [["sarcophagus",49],["horned_remains",25],["tomb_statue",57]],
	"violence": [["fallen_guard",32],["abandoned_blade",29],["gnarled_roots",43]],
}
const DEEP_MOODS := {
	"fraud_archive": "fraud_abyss", "ice_vault": "ice_caves",
	"styx_ferry": "styx_ruins", "dis_ossuary": "dis_sanctuary", "violence_vault": "violence_river",
}
const PROFILES := {
	"forest": {
		"haze": Color(0.31, 0.57, 0.62, 0.25), "dust": Color(0.61, 0.77, 0.71, 0.25),
		"lamp": Color(0.69, 0.87, 0.69), "backdrop": 0.36,
		"ink": Color(0.17, 0.30, 0.34), "stone": Color(0.81, 0.90, 0.82),
		"landmarks": [[4,0,322],[15,1,260],[24,2,111],[40,1,274],[54,0,335],[67,2,130],[81,1,345]],
		"near": [[1,"roots",24],[31,"graves",22],[61,"roots",20],[85,"roots",24]],
		"relics": [[12,"abandoned_blade",16],[32,"fallen_guard",15],[52,"scattered_bones",14],[70,"abandoned_blade",15]],
	},
	"village": {
		"haze": Color(0.30, 0.43, 0.56, 0.21), "dust": Color(0.93, 0.68, 0.44, 0.23),
		"lamp": Color(1.0, 0.71, 0.44), "backdrop": 0.39,
		"ink": Color(0.26, 0.23, 0.26), "stone": Color(0.88, 0.89, 0.97),
		"landmarks": [[3,0,276],[14,2,106],[26,0,277],[38,1,324],[51,0,289],[65,2,126],[83,0,297],[92,1,287]],
		"near": [[12,"scattered_bones",12],[62,"scattered_bones",14],[86,"graves",18]],
		"relics": [[9,"fallen_guard",17],[28,"abandoned_blade",18],[53,"fallen_guard",14],[78,"scattered_bones",11]],
	},
	"catacombs": {
		"haze": Color(0.47, 0.18, 0.26, 0.22), "dust": Color(0.89, 0.37, 0.44, 0.26),
		"lamp": Color(1.0, 0.47, 0.37), "backdrop": 0.42,
		"ink": Color(0.30, 0.19, 0.24), "stone": Color(0.91, 0.81, 0.72),
		"landmarks": [[3,0,289],[21,1,284],[32,2,229],[46,1,286],[58,0,321],[71,2,221],[83,0,286],[98,1,313]],
		"near": [[8,"skulls",18],[31,"skulls",17],[65,"skulls",19],[92,"scattered_bones",12]],
		"relics": [[23,"scattered_bones",15],[40,"fallen_guard",16],[56,"abandoned_blade",18],[88,"scattered_bones",13]],
	},
	"cathedral": {
		"haze": Color(0.39, 0.19, 0.37, 0.19), "dust": Color(0.98, 0.44, 0.35, 0.29),
		"lamp": Color(1.0, 0.54, 0.40), "backdrop": 0.092,
		"ink": Color(0.25, 0.17, 0.29), "stone": Color(0.95, 0.81, 0.84),
		"landmarks": [[4,0,318],[19,2,308],[35,0,336],[48,2,335],[61,0,367],[79,2,354],[88,0,315],[105,1,349]],
		"near": [[7,"skulls",16],[34,"scattered_bones",13],[79,"skulls",17],[111,"skulls",14]],
		"relics": [[25,"fallen_guard",14],[50,"abandoned_blade",16],[85,"fallen_guard",16],[98,"abandoned_blade",16]],
	},
}

const MARKERS := {
	"t": ["graves", 46.0], "b": ["skulls", 24.0], "k": ["skulls", 39.0],
	"a": ["altar", 66.0], "m": ["gibbet", 121.0],
}
const SCENIC_ASSETS := ["vista_a", "vista_b", "relief"]
const MACABRE_DETAILS := {
	"forest": [[11, "abandoned_blade", 16], [23, "scattered_bones", 10], [45, "gnarled_roots", 22]],
	"village": [[19, "fallen_guard", 16], [39, "scattered_bones", 12], [71, "abandoned_blade", 21]],
	"catacombs": [[17, "jaw_heap", 15], [36, "beast_vertebrae", 13], [81, "rib_cage", 19]],
	"cathedral": [[23, "abandoned_blade", 18], [48, "fallen_guard", 19], [72, "discarded_crown", 16]],
}
const CIRCLE_DETAILS := {
	"forest": [["yew_cross", 104], ["split_roots", 24], ["watcher_grave", 42], ["crooked_cross", 50], ["ruin_pier", 74], ["broken_saint", 68]],
	"village": [["carved_column", 88], ["reliquary_chains", 72], ["torn_drape", 70], ["veiled_idol", 78], ["wax_vigil", 18], ["lancet_remnant", 51]],
	"catacombs": [["rib_cage", 39], ["jaw_heap", 20], ["blight_reeds", 33], ["horn_cast", 38], ["venom_urn", 48], ["beast_vertebrae", 29]],
	"cathedral": [["tax_chest", 34], ["spilled_coin", 13], ["gilded_idol", 83], ["carved_plinth", 64], ["discarded_crown", 20], ["tithe_urn", 43]],
}
const LANDMARK_ART := {
	"forest":["rooted_oak","needle_thorn","sunken_cross","broken_lancet","round_grave","gnarled_roots","wayward_shrine"],
	"village":["ruined_fountain","chain_gantry","gothic_pier","mourning_knight","thorn_statue","iron_relic"],
	"catacombs":["horned_remains","fossil_jaw","bone_altar","broken_lancet","chain_gantry","iron_relic"],
	"cathedral":["gothic_pier","mourning_knight","gilded_guard","broken_lancet","chain_gantry","iron_relic"],
}
var _bottom_margin: Dictionary = {}

var _theme := ""
var _profile: Dictionary
var _supports: SURFACES
var _world_width := 0.0
var _expansion_span := Rect2()
var _indoors := false
var _district_fade: Tween
var _camera: Camera2D
var _panorama: Sprite2D
var _district_mood := ""
var _depth_layers: Array[Dictionary] = []
var _ground_fog: Array[Dictionary] = []
var _actor_shadows: Array[Dictionary] = []
var _souls: PackedVector2Array = []
var _weather: Node2D
var _torch: Texture2D
var _candle: Texture2D
var _fog: Array[Sprite2D] = []
var _lamps: Array[Dictionary] = []
var _cover: Array[Sprite2D] = []
var _smoke_plumes: Array[Dictionary] = []
var _seeds: Array[Vector3] = []
var _prop_cache: Dictionary = {}
var _time := 0.0
var _weather_tick := 0.0
var _lightning := 0.0
var _storm_timer := 3.0
var _next_whisper := 5.0


func setup(theme: String, rows: Array) -> void:
	_theme = theme
	_profile = DEEP_PROFILES[theme].merged({"backdrop": 0.35}) if DEEP_PROFILES.has(theme) else PROFILES[theme]
	_supports = SURFACES.new(rows)
	_world_width = String(rows[0]).length() * TILE
	_torch = load("res://Assets/world/%s/iron_lamp.png" % theme)
	_candle = load("res://Assets/world/%s/votive.png" % theme)


func _ready() -> void:
	_build_background()
	if DEEP_PROFILES.has(_theme):
		return
	var palette: Array = LANDMARK_ART[_theme]
	for index in _profile.landmarks.size():
		var spec: Array = _profile.landmarks[index]
		var asset: String = palette[index%palette.size()]
		var height := clampf(float(spec[2])*0.73,96,257)
		if asset in ["sunken_cross","round_grave","gnarled_roots"]:
			height *= 0.48
		place_grounded(asset,_landmark_feet(int(spec[0])),height,-7,0.86)

	for spec in _profile.near:
		var near := place_grounded(spec[1], _landmark_feet(int(spec[0])), float(spec[2]), -1, 0.70)
		if near != null:
			near.self_modulate = Color(0.62, 0.61, 0.69, 0.72)
	for spec in _profile.relics:
		var feet := _landmark_feet(int(spec[0]))
		place_grounded(spec[1], feet, float(spec[2]), -1, 0.92)
		if spec[1] == "fallen_guard":
			_ground_trace(feet + Vector2(17, 0), BLOOD, 32.0, Color(0.58, 0.20, 0.26, 0.58))

	_place_lamp(_landmark_feet(5), true)
	if _theme == "village":
		for cell in [7, 35, 56, 89]:
			_place_lamp(_landmark_feet(cell), true, true)
			_ground_trace(_landmark_feet(cell + 1), BLOOD, 48.0, Color(0.64, 0.22, 0.26, 0.62))
	if _theme in ["catacombs", "cathedral"]:
		var sigil := _texture("ritual_trace")
		for cell in ([22, 42, 76, 89] if _theme == "catacombs" else [19, 43, 72, 97, 109]):
			var feet := _landmark_feet(cell)
			_ground_trace(feet, sigil, 53.0, Color(0.87, 0.73, 0.79, 0.8))
			_hanging_detail(feet, false)
	if _theme == "cathedral":
		for cell in [96, 99, 107, 111]:
			_place_lamp(_landmark_feet(cell), true, cell in [99, 107])
		_hanging_detail(_landmark_feet(100), true)

	var stride := 16 if _theme == "forest" else 21
	for cell in range(7, int(_world_width / TILE) - 3, stride):
		var feet := _landmark_feet(cell)
		_place_ground_fog(feet)
		if _theme != "village" or cell % 2 == 0:
			_souls.append(feet - Vector2(0, 38 + cell % 9))
	_add_circle_relics()
	for index in CIRCLE_DETAILS[_theme].size():
		var column := roundi(10.0 + (index + 0.27) * (_world_width / TILE - 22.0) / 6.0)
		var feet := _landmark_feet(column)
		place_circle_detail(index, feet, _supports, 0.0)
	_add_macabre_details()


func _add_macabre_details() -> void:
	var details: Array = MACABRE_DETAILS[_theme]
	for entry: Array in details:
		var feet := _landmark_feet(entry[0])
		var prop := place_grounded(entry[1], feet, entry[2], -2, 0.83)
		if prop and _theme != "forest":
			var trail := Color(0.55, 0.22, 0.22, 0.65)
			_ground_trace(feet + Vector2(14, 0), BLOOD, 31.0, trail)
			_ground_trace(feet + Vector2(29, 0), BLOOD, 15.0, Color(trail, 0.43))
		var ceiling := _supports.ceiling_below_area(feet.x, 0.0, feet.y, 145.0)
		if ceiling.has_area() and ceiling.size.x >= 34.0:
			var web := Sprite2D.new()
			web.texture = WEB
			web.centered = false
			web.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			web.position = Vector2(ceiling.position.x + 1, ceiling.end.y - 1)
			web.scale = Vector2(0.65, 0.65)
			web.self_modulate = Color(0.82, 0.79, 0.76, 0.47)
			web.z_index = -3
			add_child(web)
	if _theme != "forest":
		_place_lamp(_landmark_feet(details[1][0]) + Vector2(-31, 0), false)
		_hanging_detail(_landmark_feet(details[2][0]), false)


func place_circle_detail(index: int, feet: Vector2, surfaces: RefCounted, origin_x: float) -> Sprite2D:
	var palette: Array = DEEP_DETAILS.get(_theme, CIRCLE_DETAILS.get(_theme, []))
	var entry: Array = palette[posmod(index, palette.size())]
	return place_supported(entry[0], feet, entry[1], -2, 0.86, surfaces, origin_x)


func _add_circle_relics() -> void:
	match _theme:
		"catacombs":
			for cell in [27, 63, 88]:
				var feet := _landmark_feet(cell)
				place_grounded("inferno_bowl", feet, 15.0, -1, 0.88)
				place_grounded("scattered_bones", feet + Vector2(30, 0), 11.0, -1, 0.79)
		"cathedral":
			for cell in [24, 58, 98, 110]:
				var feet := _landmark_feet(cell)
				place_grounded("inferno_chest", feet, 22.0, -1, 0.91)
				_ground_trace(feet + Vector2(32, 0), _texture("inferno_coins"), 35.0, Color(0.82, 0.76, 0.64, 0.89))
				place_grounded("scattered_bones", feet + Vector2(-37, 0), 12.0, -1, 0.85)
				_hanging_detail(feet, false)


func follow(camera: Camera2D, player: Node2D, residents: Array[Node]) -> void:
	_camera = camera
	_project_shadow(player)
	for actor in residents:
		if actor.is_in_group("enemies"):
			_project_shadow(actor)


func set_underground(below: bool) -> void:
	_weather.visible = not below


func set_expansion_span(span: Rect2, indoors := false) -> void:
	_expansion_span = span
	_indoors = indoors
	if indoors:
		_lightning = 0.0


func set_guardian_backdrop(active: bool) -> void:
	var art := "arena_panorama" if active else "panorama"
	_panorama.texture = load("res://Assets/world/%s/%s.png" % [_theme,art])
	set_district_palette("")


func set_district_palette(mood: String) -> void:
	_district_mood = mood
	if DEEP_PROFILES.has(_theme) and not mood.is_empty():
		var art: String = DEEP_MOODS.get(mood, mood)
		_panorama.texture = load("res://Assets/world/%s/%s.png" % [_theme, art])
	if _district_fade:
		_district_fade.kill()
	var tint: Color = {
		"grove":Color("#d8eee7"), "crypt":Color("#a89ab9"), "ruin":Color("#c9bfba"),
		"haunted":Color("#b8eddd"), "street":Color("#ced9e9"), "roofs":Color("#b8c9e7"),
		"hall":Color("#e9c7bd"), "garden":Color("#ccd7a4"), "cavern":Color("#d8ad9e"),
		"marsh":Color("#bec49a"), "mine":Color("#afa795"),
	}.get(mood,Color.WHITE)
	_district_fade = _panorama.create_tween()
	_district_fade.tween_property(_panorama,"modulate",tint,0.85)


func _landmark_feet(column: int) -> Vector2:
	var band := _supports.terrain_at(column)
	return Vector2(clampf((column + 0.5) * TILE, band.position.x + 20.0, band.end.x - 20.0), band.position.y)


func _texture(asset: String) -> Texture2D:
	if not _prop_cache.has(asset):
		var folder := _theme if asset in SCENIC_ASSETS else "props"
		_prop_cache[asset] = load("res://Assets/world/%s/%s.png" % [folder, ("whole_" + asset) if asset in SCENIC_ASSETS else asset])
	return _prop_cache[asset]


func place_prop(asset: String, feet: Vector2, size: float, depth: int, opacity: float) -> Sprite2D:
	var prop := Sprite2D.new()
	prop.texture = _texture(asset)
	var factor := size / prop.texture.get_height()
	var scenery := asset in SCENIC_ASSETS
	var mirrored := not scenery and int(feet.x) % 5 == 1
	prop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not _bottom_margin.has(asset):
		var image := prop.texture.get_image()
		_bottom_margin[asset] = image.get_height()-image.get_used_rect().end.y
	prop.position = feet - Vector2(0,size*0.5-float(_bottom_margin[asset])*factor)
	prop.scale = Vector2(factor * (-1.0 if mirrored else 1.0), factor)
	prop.z_index = depth
	prop.self_modulate.a = opacity
	var material := ShaderMaterial.new()
	material.shader = DEPTH_SHADER
	material.set_shader_parameter("ambient", _profile.ink)
	material.set_shader_parameter("highlights", _profile.stone)
	material.set_shader_parameter("ground_blend", 0.16 if scenery else 0.12)
	material.set_shader_parameter("edge_blend", 0.0)
	material.set_shader_parameter("top_blend", 0.0)
	material.set_shader_parameter("phase", fmod(feet.x * 0.067, TAU))
	material.set_shader_parameter("sway", 2.8 if asset in ["tree", "gibbet", "banner", "dead_cypress", "soul_tree"] or (_theme == "forest" and asset == "vista_a") else 0.0)
	material.set_shader_parameter("hangs", asset in ["gibbet", "banner"])
	prop.material = material
	add_child(prop)
	return prop


func place_grounded(asset: String, near: Vector2, size: float, depth: int, opacity: float) -> Sprite2D:
	return place_supported(asset,near,size,depth,opacity,_supports,0.0)


func place_supported(asset: String, near: Vector2, size: float, depth: int, opacity: float, surfaces: RefCounted, origin_x: float) -> Sprite2D:
	var local_near := near - Vector2(origin_x,0)
	var band: Rect2 = surfaces.floor_near(local_near, 12.0, 26.0)
	if not band.has_area():
		return null
	var art := _texture(asset)
	var ratio := float(art.get_width()) / art.get_height()
	var tall := size > 54.0
	var footing := ratio * (0.56 if tall and not _is_circle_detail(asset) else 1.0)
	var height := minf(size,(band.size.x-9)/footing)
	var half_base := height*footing*0.5+4
	var middle := clampf(local_near.x,band.position.x+half_base,band.end.x-half_base)
	var ceiling: Rect2 = surfaces.ceiling_below_area(middle, height*ratio*0.5, band.position.y, height+5)
	if ceiling.has_area():
		height = minf(height, band.position.y - ceiling.end.y - 4.0)
	if height < maxf(9.0,size*0.48):
		return null
	var prop := place_prop(asset,Vector2(middle+origin_x,band.position.y+4),height,depth,opacity)
	prop.set_meta("support",band.grow_individual(0,0,0,4).abs())
	prop.set_meta("support_origin_x",origin_x)
	return prop


func _is_circle_detail(asset: String) -> bool:
	for entry: Array in DEEP_DETAILS.get(_theme, CIRCLE_DETAILS.get(_theme, [])):
		if entry[0] == asset:
			return true
	return false


func place_marker(marker: String, feet: Vector2) -> void:
	if marker in ["T", "c"]:
		_place_lamp(feet, marker == "T")
	elif MARKERS.has(marker):
		if marker == "m" and _theme in ["catacombs", "cathedral"] and _hanging_detail(feet, true):
			return
		var spec: Array = MARKERS[marker]
		var variation := 0.84 + float(posmod(int(feet.x), 29)) / 86.0
		var prop := place_grounded(spec[0], feet, float(spec[1]) * variation, -4, 0.88)
		if marker == "a" and prop != null:
			_ground_trace(feet + Vector2(21, 0), BLOOD, 44.0, Color(0.60, 0.19, 0.25, 0.63))


func place_secret(feet: Vector2) -> void:
	place_grounded("altar", feet, 54.0, -4, 0.82)
	var asset := "graves" if _theme == "forest" else "skulls"
	var cover := place_grounded(asset, feet, 59.0, 5, 0.91)
	if cover != null:
		_cover.append(cover)


func _ground_trace(near: Vector2, texture: Texture2D, diameter: float, tint: Color) -> void:
	if texture == BLOOD and not GameState.blood_enabled:
		return
	var band := _supports.floor_near(near, 6.0, 32.0)
	if not band.has_area():
		return
	var width := minf(diameter, band.size.x - 4.0)
	var stain := Sprite2D.new()
	stain.texture = texture
	stain.scale = Vector2(width, 5.0) / texture.get_size()
	stain.position = Vector2(clampf(near.x, band.position.x + width * 0.5, band.end.x - width * 0.5),
		band.position.y + 2.5)
	stain.self_modulate = tint
	stain.z_index = 1
	add_child(stain)


func _wall_drips(painting: Sprite2D) -> void:
	if not GameState.blood_enabled:
		return
	var liquid := ColorRect.new()
	liquid.position = painting.texture.get_size() * Vector2(0.22, 0.05)
	liquid.size = Vector2(11, 112)
	liquid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	liquid.z_index = 1
	var material := ShaderMaterial.new()
	material.shader = DRIP_SHADER
	material.set_shader_parameter("phase", fmod(painting.position.x, TAU))
	var art_size := painting.texture.get_size()
	material.set_shader_parameter("wall_mask", painting.texture)
	material.set_shader_parameter("wall_uv_origin", liquid.position / art_size + Vector2(0.5, 0.5))
	material.set_shader_parameter("wall_uv_span", liquid.size / art_size)
	liquid.material = material
	painting.add_child(liquid)


func _hanging_detail(near: Vector2, banner: bool) -> bool:
	var band := _supports.floor_near(near, 20.0, 58.0)
	if not band.has_area():
		return false
	var ceiling := _supports.ceiling_below_area(near.x, 0.0, band.position.y, 200.0)
	if not ceiling.has_area():
		return false
	var pivot := Vector2(near.x, ceiling.end.y - 1.0)
	var room := band.position.y - pivot.y - 8.0
	if room < 23.0:
		return false
	if banner:
		var height := minf(73.0, room)
		place_prop("banner", pivot + Vector2(0, height), height, -3, 0.75)
	else:
		_chain(pivot, minf(room, 79.0))
	return true


func _chain(at: Vector2, length: float) -> void:
	var chain := Node2D.new()
	chain.position = at
	Sfx.tag_emitter(chain, "chain")
	chain.z_index = -4
	chain.draw.connect(func() -> void:
		for i in int(length / 8.0):
			var y := float(i * 8)
			var inset := 2.0 if i % 2 == 0 else 0.0
			chain.draw_rect(Rect2(-3 + inset, y, 8 - 2 * inset, 10), Color(0.125, 0.10, 0.13), false, 2)
			chain.draw_line(Vector2(-3 + inset, y + 1), Vector2(4 - inset, y + 1), Color(0.44, 0.32, 0.35), 1)
	)
	add_child(chain)
	var swing := create_tween().set_loops()
	swing.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	swing.tween_property(chain, "rotation", -0.05, 1.3 + fmod(at.x, 3.0) * 0.16)
	swing.tween_property(chain, "rotation", 0.05, 1.5 + fmod(at.x, 3.0) * 0.16)


func _place_lamp(feet: Vector2, tall: bool, bonfire := false) -> void:
	var band := _supports.floor_near(feet, 10.0, 60.0)
	if not band.has_area():
		return
	feet = Vector2(clampf(feet.x, band.position.x + 17.0, band.end.x - 17.0), band.position.y)
	var ceiling := _supports.ceiling_below_area(feet.x, 12.0, feet.y, 63.0)
	if ceiling.has_area():
		if feet.y - ceiling.end.y < 31.0:
			return
		tall = false
		bonfire = false
	var lamp := Sprite2D.new()
	lamp.position = feet
	if not bonfire:
		lamp.texture = _torch if tall else _candle
		lamp.position.y -= lamp.texture.get_height() * 0.5
	lamp.z_index = -2
	if tall or bonfire:
		Sfx.tag_emitter(lamp, "fire")
	add_child(lamp)
	var wick_y := -7.0 if bonfire else -lamp.texture.get_height() * (0.33 if tall else 0.18)
	var flame := Sprite2D.new()
	flame.texture = LIGHT
	flame.position.y = wick_y
	flame.scale = Vector2(0.11, 0.15) if tall else Vector2(0.07, 0.085)
	flame.self_modulate = Color(_profile.lamp, 0.86)
	lamp.add_child(flame)
	var light := PointLight2D.new()
	light.texture = LIGHT
	light.color = _profile.lamp
	light.position = flame.position
	light.texture_scale = 1.02 if tall else 0.48
	light.energy = 0.60 if tall else 0.29
	lamp.add_child(light)
	var fire := ColorRect.new()
	var flame_size := Vector2(34, 39) if bonfire else (Vector2(18, 21) if tall else Vector2(10, 14))
	fire.size = flame_size
	fire.position = Vector2(-flame_size.x * 0.5, wick_y - flame_size.y * (0.73 if bonfire else 0.85))
	fire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fire_material := ShaderMaterial.new()
	fire_material.shader = FLAME_SHADER
	fire_material.set_shader_parameter("seed", fmod(feet.x, TAU))
	fire.material = fire_material
	lamp.add_child(fire)
	_ground_trace(feet, SHADOW, 39.0, Color(0.08, 0.06, 0.10, 0.62))
	_lamps.append({"light": light, "flame": flame, "base": light.energy, "phase": fmod(feet.x, TAU)})


func _project_shadow(actor: Node2D) -> void:
	var original := actor.get_node_or_null("Shadow") as CanvasItem
	if original == null:
		return
	original.hide()
	var shadow := Sprite2D.new()
	shadow.texture = SHADOW
	shadow.z_index = 1
	shadow.hide()
	add_child(shadow)
	_actor_shadows.append({"actor": actor, "shadow": shadow})


func _update_shadows(center: Vector2, size: Vector2) -> void:
	for index in range(_actor_shadows.size() - 1, -1, -1):
		var spec := _actor_shadows[index]
		var shadow: Sprite2D = spec.shadow
		if not is_instance_valid(spec.actor):
			shadow.queue_free()
			_actor_shadows.remove_at(index)
			continue
		var feet := to_local(spec.actor.global_position as Vector2)
		if absf(feet.x - center.x) > size.x * 0.65 or absf(feet.y - center.y) > size.y * 0.68:
			shadow.hide()
			continue
		var band := _supports.floor_near(feet, 3.0, 127.0)
		if not band.has_area():
			shadow.hide()
			continue
		var gap := maxf(0.0, band.position.y - feet.y)
		var margin := minf(feet.x - band.position.x, band.end.x - feet.x)
		var width := minf(44.0 - gap * 0.19, 2.0 * margin)
		shadow.visible = width > 7.0
		shadow.position = Vector2(feet.x, band.position.y + 2.25)
		shadow.scale = Vector2(maxf(width, 1.0), 5.0 - gap * 0.024) / SHADOW.get_size()
		shadow.modulate = Color(0.02, 0.02, 0.032, 0.56 * (1.0 - gap / 145.0))


func _place_ground_fog(feet: Vector2) -> void:
	var fog := Sprite2D.new()
	fog.texture = SMOKE
	fog.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fog.position = feet - Vector2(0, 14)
	fog.scale = Vector2(3.3, 0.30 if _theme == "forest" else 0.22)
	fog.self_modulate = Color(_profile.haze, 0.19 if _theme == "forest" else 0.09)
	fog.z_index = -3
	add_child(fog)
	_ground_fog.append({"sprite": fog, "home": fog.position, "phase": fmod(feet.x * 0.01, TAU)})


func _place_roof_fire(painting: Sprite2D) -> void:
	var origin := painting.texture.get_size() * Vector2(0.255, -0.21)
	var fire := ColorRect.new()
	fire.size = Vector2(63, 74)
	fire.position = origin - Vector2(31, 50)
	fire.z_index = 1
	fire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = FLAME_SHADER
	material.set_shader_parameter("seed", fmod(painting.position.x, TAU))
	fire.material = material
	fire.modulate = Color(0.88, 0.65, 0.4, 0.55)
	painting.add_child(fire)

	var plume := Sprite2D.new()
	plume.texture = SMOKE
	plume.scale = Vector2(1.35, 1.82)
	plume.position = origin
	plume.z_index = 1
	plume.self_modulate = Color(0.22, 0.22, 0.29, 0.13)
	painting.add_child(plume)
	_smoke_plumes.append({"sprite": plume, "origin": origin, "phase": fmod(painting.position.x, TAU)})


func _build_background() -> void:
	var sky := CanvasLayer.new()
	sky.layer = -20
	add_child(sky)
	_panorama = Sprite2D.new()
	_panorama.texture = load("res://Assets/world/%s/panorama.png" % _theme)
	_panorama.centered = false
	_panorama.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sky.add_child(_panorama)

	for i in 3:
		var fog := Sprite2D.new()
		fog.texture = SMOKE
		fog.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		fog.self_modulate = _profile.haze
		fog.scale = Vector2(6.4, 0.93 + i * 0.32)
		sky.add_child(fog)
		_fog.append(fog)

	var overlay := CanvasLayer.new()
	overlay.layer = 2
	add_child(overlay)
	_weather = Node2D.new()
	_weather.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_weather.draw.connect(_draw_weather)
	overlay.add_child(_weather)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_theme.hash())
	for i in (76 if _theme == "village" else 44):
		_seeds.append(Vector3(rng.randf(), rng.randf(), rng.randf()))


func _process(delta: float) -> void:
	_time += delta
	var size := get_viewport_rect().size
	var center := _camera.get_screen_center_position() if is_instance_valid(_camera) else size * 0.5
	var scenery_bounds := Rect2(center - size * 0.5, size).grow(320.0)
	var span := _expansion_span if _expansion_span.has_area() else Rect2(0, 0, _world_width, 1)
	var view_x := clampf((center.x - span.position.x - size.x * 0.5) / maxf(span.size.x - size.x, 1.0), 0.0, 1.0)
	var texture_size := _panorama.texture.get_size()
	# Overscan so viewport-edge rounding cannot reveal the canvas beneath the panorama.
	var cover_size := size + Vector2(2.0, 2.0)
	var zoom := maxf(0.86, maxf(cover_size.x / texture_size.x, cover_size.y / texture_size.y))
	_panorama.scale = Vector2.ONE * zoom
	var band := maxf(texture_size.y * zoom - cover_size.y, 0.0)
	var vertical := clampf(band * float(_profile.backdrop) + (center.y - 565.0) * 0.125, 0.0, band)
	_panorama.position = Vector2(-view_x * maxf(texture_size.x * zoom - cover_size.x, 0.0), -vertical) - Vector2.ONE
	for plane in _depth_layers:
		var limits: Vector2 = plane.limits
		var shift := clampf((center.x - float(plane.anchor)) * float(plane.factor), limits.x, limits.y)
		plane.node.position.x = float(plane.home.x) + shift
	for fog in _ground_fog:
		if GameState.handheld and not scenery_bounds.has_point(fog.home):
			continue
		var phase := float(fog.phase) + _time * 0.25
		fog.sprite.position = fog.home + Vector2(22.0 * sin(phase), 4.0 * cos(phase * 1.2))
	_update_shadows(center, size)
	for plume in _smoke_plumes:
		var origin: Vector2 = plume.origin
		if GameState.handheld and not scenery_bounds.has_point(origin):
			continue
		var phase := _time * 0.62 + float(plume.phase)
		plume.sprite.position = origin + Vector2(sin(phase) * 16.0, -22.0 - sin(phase * 0.62) * 10.0)
		plume.sprite.self_modulate.a = 0.11 + 0.035 * sin(phase)

	for i in _fog.size():
		_fog[i].position = Vector2(size.x * (0.12 + i * 0.37) + 52.0 * sin(_time * 0.16 + i * 2.1),
			size.y * (0.46 + i * 0.14) + 10.0 * cos(_time * 0.20 + i))
	for lamp in _lamps:
		var light: PointLight2D = lamp.light
		light.enabled = absf(light.global_position.x - center.x) < size.x * 0.65 and absf(light.global_position.y - center.y) < size.y * 0.75
		if light.enabled:
			var pulse := 0.86 + 0.18 * sin(_time * 9.0 + float(lamp.phase)) + 0.07 * sin(_time * 19.0)
			light.energy = float(lamp.base) * pulse
			lamp.flame.self_modulate.a = minf(1.0, pulse)
	if is_instance_valid(_camera):
		var feet: Vector2 = _camera.get_parent().global_position
		for cover in _cover:
			var opacity := 0.08 if cover.global_position.distance_to(feet) < 98 else 0.94
			cover.self_modulate.a = move_toward(cover.self_modulate.a, opacity, delta * 2.9)
	if _theme == "village" and not _indoors:
		_storm_timer -= delta
		_lightning = move_toward(_lightning, 0.0, delta * 1.05)
		if _storm_timer <= 0:
			_lightning = 0.12
			_storm_timer = 8.4 + sin(_time * 0.2) * 2.2
			Sfx.play("ambience/village/thunder")
	elif _theme == "forest" and _time > _next_whisper:
		for soul in _souls:
			if absf(soul.x - center.x) < 150.0 and absf(soul.y - center.y) < 110.0:
				_next_whisper = _time + 14.0
				Sfx.play_at("ambience/forest/whisper", soul, 0, -8.0)
				break
	# Rebuild atmospheric draw commands less often while the camera and combat
	# continue updating every frame. The active lightning flash still draws at full rate.
	_weather_tick -= delta
	if not GameState.handheld or _weather_tick <= 0.0 or _lightning > 0.0:
		_weather_tick = 1.0 / 30.0 if _lightning > 0.0 else clampf(_weather_tick + 1.0 / 30.0, 0.0, 1.0 / 30.0)
		_weather.queue_redraw()


func _draw_weather() -> void:
	var size := get_viewport_rect().size
	var screen := Rect2(Vector2.ZERO, size)
	var canvas := get_viewport().get_canvas_transform()
	var portal_frames: Array[Rect2] = []
	for portal: Node2D in get_tree().get_nodes_in_group("world_portals"):
		if not portal.is_visible_in_tree():
			continue
		var frame := canvas * portal.global_transform * PORTAL_ART.PORTAL_FRAME
		if screen.intersects(frame):
			portal_frames.append(frame.grow(4.0))
	var offset := _camera.get_screen_center_position().x if is_instance_valid(_camera) else 0.0
	if _lightning > 0.0:
		_weather.draw_rect(Rect2(Vector2.ZERO, size), Color(0.67, 0.76, 0.94, _lightning))
	for i in _seeds.size():
		var seed := _seeds[i]
		if _theme == "village" and i < 57 and not _indoors:
			var x := fposmod(seed.x * size.x - _time * (42.0 + seed.z * 40.0), size.x)
			var y := fposmod(seed.y * size.y + _time * (255.0 + seed.z * 128.0), size.y)
			if _over_portal(portal_frames, Rect2(x - 3.0, y, 3.0, 11.0)):
				continue
			_weather.draw_line(Vector2(x, y), Vector2(x - 3.0, y + 11.0),
				Color(0.67, 0.73, 0.85, 0.13 + seed.z * 0.15), 1.0)
		else:
			var x := fposmod(seed.x * size.x + _time * (2.0 + seed.z * 10.0) + sin(_time + i) * 4.0 - offset * (0.16 + seed.z * 0.29), size.x)
			var speed := 53.0 if _district_mood == "violence_desert" else (7.0 if _theme == "catacombs" else -7.0)
			if _theme == "cocytus":
				speed = 54.0 if _district_mood == "ice_caves" else 26.0
				var wind := lerpf(8, 34, seed.z) if _district_mood == "ice_caves" else lerpf(4, 16, seed.z)
				x = fposmod(x + wind * _time, size.x)
			var y := fposmod(seed.y * size.y + _time * speed * (0.4 + seed.z), size.y)
			if _over_portal(portal_frames, Rect2(x - 2.0, y - 2.0, 4.0, 4.0)):
				continue
			_weather.draw_circle(Vector2(x, y), 0.7 + seed.z * 0.8, _profile.dust)
	if is_instance_valid(_camera):
		for i in _souls.size():
			var phase := _time * 0.64 + i * 2.31
			var soul := canvas * (_souls[i] + Vector2(sin(phase) * 32, cos(phase * 0.88) * 13))
			if not screen.has_point(soul) or _over_portal(portal_frames, Rect2(soul - Vector2(12, 6), Vector2(24, 28))):
				continue
			var pulse := 0.39 + 0.16 * sin(phase * 1.9)
			if _theme == "forest" or _theme == "village":
				var wind := sin(phase) * (5.0 if _theme == "forest" else 12.0)
				var outline := Color(0.56, 0.65, 0.68, pulse * 0.28) if _theme == "forest" else Color(0.75, 0.39, 0.45, pulse * 0.31)
				_weather.draw_colored_polygon(PackedVector2Array([soul + Vector2(-3, -4),
					soul + Vector2(3, -4), soul + Vector2(5, 4), soul + Vector2(wind, 22),
					soul + Vector2(-6, 10)]), outline)
			_weather.draw_circle(soul, 6.0, Color(0.47, 0.64, 0.68, pulse * 0.18))
			_weather.draw_line(soul + Vector2(-sin(phase) * 4, 7), soul, Color(0.60, 0.75, 0.75, pulse * 0.72), 1.2)
			_weather.draw_circle(soul, 1.9, Color(0.79, 0.86, 0.82, pulse))
	if not _indoors:
		var crows := _theme in ["forest", "cathedral", "styx"]
		var flight_count := 2 if GameState.handheld or _theme == "cathedral" else 3
		var speed := 52.0 if crows else 73.0
		var cycle := fposmod(_time, (size.x + 220.0) / speed + 5.0)
		for i in range(flight_count):
			var x := size.x + 62.0 + i * 40.0 - cycle * speed
			var y := (0.20 if crows else 0.32) * size.y + i * 11 + sin(cycle * 1.45 - i) * 11.0
			var box := Rect2(Vector2(x, y).round() - Vector2(12, 9), Vector2(24, 18))
			if not box.intersects(screen) or _over_portal(portal_frames, box):
				continue
			var frame := int(_time * (6.0 if crows else 10.0) + i) % 4
			_weather.draw_texture_rect_region(WINGS, box, Rect2(frame * 32, 24 if crows else 0, 32, 24), Color(0.78, 0.74, 0.80, 0.76))


func _over_portal(portal_frames: Array[Rect2], particle: Rect2) -> bool:
	for frame in portal_frames:
		if frame.intersects(particle):
			return true
	return false
