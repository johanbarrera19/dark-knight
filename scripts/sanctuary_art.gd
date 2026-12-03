extends Node2D
## Ground-relative visuals shared by world interactions and the Nexus preview.

const ART := "res://Assets/world/interactions/"
const WORN := preload("res://scripts/world_interaction_art.gd")
const VORTEX := preload("res://scripts/portal_vortex.gdshader")
const LIGHT := preload("res://Assets/fx/light.png")
const BANNER := preload("res://Assets/world/props/banner.png")
const SPIRIT := [Color("#af71ff"), Color("#f14d68"), Color("#9bc956"), Color("#ffbf52"), Color("#75cbb0"), Color("#ff8c54"), Color("#eb566e"), Color("#9dd18a"), Color("#8cbfff")]
const PORTAL_FRAME := Rect2(-52, -112, 104, 112)
const PORTAL_APERTURE := Rect2(-25, -85, 50, 77)

static var _flame_frames: SpriteFrames
static var _flame_material: CanvasItemMaterial

var kind := "altar"
var circle := 0
var preview := false
var phase := 0.0
var openness := 0.0
var proximity := false
var availability := Callable()
var progression := false
var _portal_hum := 0.0
var _boost := 0.0
var _warmth := 0.0
var _paint_wait := 0.0
var _art: Texture2D
var _vortex: ColorRect
var _light: PointLight2D
var _flames: Array[AnimatedSprite2D] = []
var _tint: Color
var _player: Node2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tint = SPIRIT[clampi(circle, 0, SPIRIT.size() - 1)]
	if kind == "lever":
		_art = WORN.sprite_texture(WORN.Part.WINCH, circle)
	else:
		_art = load(ART + ("portal" if kind == "hatch" else "nexus") + ".png") as Texture2D
	if kind == "hatch":
		process_mode = Node.PROCESS_MODE_ALWAYS
		_vortex = ColorRect.new()
		_vortex.position = PORTAL_APERTURE.position
		_vortex.size = PORTAL_APERTURE.size
		_vortex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_vortex.show_behind_parent = true
		var material := ShaderMaterial.new()
		material.shader = VORTEX
		material.set_shader_parameter("spirit", _tint)
		_vortex.material = material
		add_child(_vortex)
	if kind == "altar":
		_flame(Vector2(-43, -26), 0.83)
		_flame(Vector2(43, -26), 0.83)
		_flame(Vector2(0, -27), 1.06)
		for x in [-32, -24, 25, 33]:
			_flame(Vector2(x, -12 - absi(x) % 5), 0.28)
	elif kind == "hatch":
		_flame(Vector2(-39, -14), 0.69)
		_flame(Vector2(39, -14), 0.69)
	if preview:
		return
	if kind != "lever":
		_light = PointLight2D.new()
		_light.texture = LIGHT
		_light.color = _tint
		_light.position.y = -18
		_light.texture_scale = 1.0
		_light.shadow_enabled = false
		add_child(_light)
	_player = get_tree().get_first_node_in_group("player") as Node2D
	var view := VisibleOnScreenNotifier2D.new()
	view.rect = Rect2(-69, -127, 138, 140)
	add_child(view)
	view.screen_entered.connect(_set_active.bind(true))
	view.screen_exited.connect(_set_active.bind(false))
	_set_active(false)


func _set_active(active: bool) -> void:
	set_process(active)
	if _light:
		_light.enabled = active
	for flame in _flames:
		if active:
			flame.play()
		else:
			flame.pause()
	if active:
		_update_visuals()


func _flame(at: Vector2, size_factor: float) -> void:
	if _flame_frames == null:
		_flame_material = CanvasItemMaterial.new()
		_flame_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		var sheet := load(ART + "flames.png") as Texture2D
		_flame_frames = SpriteFrames.new()
		_flame_frames.set_animation_speed(&"default", 12.0)
		for index in 8:
			var tile := AtlasTexture.new()
			tile.atlas = sheet
			tile.region = Rect2(index * 24, 0, 24, 28)
			_flame_frames.add_frame(&"default", tile)
	var flame := AnimatedSprite2D.new()
	flame.sprite_frames = _flame_frames
	flame.material = _flame_material
	flame.position = at
	flame.offset.y = -14
	flame.scale = Vector2.ONE * size_factor
	flame.modulate = _tint.lightened(0.25)
	add_child(flame)
	flame.play()
	flame.frame = _flames.size() * 3 % 8
	_flames.append(flame)


func pulse() -> void:
	_boost = 1.0
	_update_visuals()


func _process(delta: float) -> void:
	phase += delta
	_boost = move_toward(_boost, 0.0, delta * 1.8)
	if kind == "altar":
		proximity = is_instance_valid(_player) and global_position.distance_squared_to(_player.global_position) < 10000.0
	if availability.is_valid():
		openness = move_toward(openness, float(availability.call()), delta * 3.6)
	if kind == "hatch" and openness > 0.6 and is_instance_valid(_player):
		_portal_hum -= delta
		if _portal_hum <= 0.0 and global_position.distance_squared_to(_player.global_position) < 112.0 * 112.0:
			_portal_hum = 3.6
			Sfx.play_at("ambience/sanctuary", global_position, 1, -17.0)
	_warmth = move_toward(_warmth, 1.0 if proximity else 0.0, delta * 2.4)
	_paint_wait -= delta
	if _paint_wait <= 0.0:
		_paint_wait += 1.0 / 24.0
		_update_visuals()


func _update_visuals() -> void:
	var power := (0.10 + openness * 0.90) if kind == "hatch" else 0.63 + _warmth * 0.19
	var flicker := (sin(phase * 19.0) + sin(phase * 11.0 + 1.0)) * 0.04
	for flame in _flames:
		flame.modulate = Color(_tint.lightened(0.28 + _boost * 0.30), clampf(power + flicker + _boost * 0.24, 0.12, 1.0))
	if _light:
		_light.energy = (power + flicker) * 0.5 + _boost * 0.3
	if _vortex:
		var material := _vortex.material as ShaderMaterial
		material.set_shader_parameter("charge", openness)
		material.set_shader_parameter("surge", _boost)
		material.set_shader_parameter("clock", phase)
	queue_redraw()


func _draw() -> void:
	if not _art:
		return
	match kind:
		"altar":
			_draw_nexus()
		"hatch":
			_draw_portal()
		"lever":
			_draw_lever()


func _draw_nexus() -> void:
	for side in [-1, 1]:
		_chain(Vector2(side * 17, -91), Vector2(side * 38, -47), 9.0, side)
		var at := Vector2(side * 39, -72)
		draw_set_transform(at, sin(phase * 2.0 + side) * 0.07)
		draw_texture_rect(BANNER, Rect2(-6, 0, 12, 32), false, _tint.darkened(0.26))
		draw_set_transform(Vector2.ZERO)
	draw_texture_rect(_art, Rect2(-63, -112, 126, 112), false, _tint.lerp(Color.WHITE, 0.68))
	for index in 5:
		var angle := PI + float(index) * PI / 4.0
		_rune(Vector2(cos(angle) * 13, -90 + sin(angle) * 12), 2.0, index)
	_rune(Vector2(0, -10), 4.0, 0)
	for x in [-32, -24, 25, 33]:
		draw_rect(Rect2(x - 1, -12 - absi(x) % 5, 2, 6), Color("#c9a87c"))
	_decor(-49)
	_decor(49)
	_motes(false)


func _draw_portal() -> void:
	draw_texture_rect(_art, PORTAL_FRAME, false, _tint.lerp(Color.WHITE, 0.65))
	for side in [-1, 1]:
		_chain(Vector2(side * 35, -75), Vector2(side * 44, -25), 4.0, side)
		_decor(side * 43)
	for index in 5:
		var angle := PI + float(index) * PI / 4.0
		_rune(Vector2(cos(angle) * 31, -70 + sin(angle) * 23), 2.0, index)
	if progression:
		var seal := _tint.lightened(0.42)
		var warmth := 0.30 + 0.56 * openness
		_rune(Vector2(0, -90), 5.0, 0)
		for side in [-1, 1]:
			var from := Vector2(side * 29, -9)
			draw_line(from, from + Vector2(side * 16, 0), Color(seal, warmth), 2)
			draw_line(from, from + Vector2(0, -12), Color(seal, warmth), 1)
	_motes(true)
	if openness > 0.65 and fmod(phase, 1.1) < 0.15:
		var arc := PackedVector2Array([Vector2(-23, -14), Vector2(-8, -23), Vector2(-11, -27), Vector2(2, -37)])
		draw_polyline(arc, Color(_tint.lightened(0.50), 0.55), 1)


func _draw_lever() -> void:
	draw_texture_rect(_art, Rect2(-30, -32, 60, 32), false)
	var center := Vector2(0, -12)
	var angle := lerpf(-0.91, 1.02, openness)
	var tip := center + Vector2(0, -29).rotated(angle)
	_chain(tip, Vector2(16, -6), 5.0, 1)
	draw_set_transform(center, angle)
	draw_texture_rect_region(WORN.atlas(circle), Rect2(-5, -32, 10, 35), WORN.region(WORN.Part.HANDLE, circle))
	draw_set_transform(Vector2.ZERO)

	_rune(Vector2(0, -8), 3, 0)
	_decor(-20)


func _chain(from: Vector2, to: Vector2, slack: float, side: int) -> void:
	for index in 10:
		var along := index / 9.0
		var at := from.lerp(to, along)
		at.x += side * sin(along * PI) * (slack + 1.4 * sin(phase * 2.8))
		var width := 3.0 if index % 2 == 0 else 1.0
		draw_rect(Rect2(at.round(), Vector2(width, 5)), Color("#241d25"), false, 1.0)
		draw_line(at.round(), at.round() + Vector2(1, 2), _tint.darkened(0.50), 1.0)


func _rune(at: Vector2, radius: float, index: int) -> void:
	var power := 0.42 + 0.23 * sin(phase * 3.1 - index * 0.8) + _warmth * 0.17 + _boost * 0.52
	if kind != "altar":
		power *= 0.35 + openness * 0.65
	var rune := PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius, 0),
		at + Vector2(0, radius), at + Vector2(-radius, 0), at + Vector2(0, -radius)])
	draw_polyline(rune, Color(_tint.lightened(0.38), clampf(power, 0.13, 1.0)), 1.0)
	draw_line(at - Vector2(0, radius + 1), at + Vector2(0, radius + 1), Color(_tint, clampf(power, 0.13, 1.0)), 1.0)


func _decor(x: float) -> void:
	match circle:
		0, 1:
			for twig in 3:
				var tip := Vector2(x + (twig - 1) * 5, -6 - twig * 2)
				draw_line(Vector2(x, -2), tip, Color("#514042"), 1)
				if circle == 1:
					draw_rect(Rect2(tip - Vector2.ONE, Vector2(3, 2)), Color("#873647"))
		2:
			draw_line(Vector2(x - 3, -2), Vector2(x + 3, -7), Color("#9d9774"), 2)
			draw_rect(Rect2(x - 4, -4, 3, 3), Color("#666a43"))
		3:
			for coin in 3:
				draw_line(Vector2(x - 3, -2 - coin * 2), Vector2(x + 3, -2 - coin * 2), Color("#ae7c3d"), 1)


func _motes(inward: bool) -> void:
	var force := (0.18 + openness * 0.82) if inward else 0.78 + _warmth * 0.22
	for index in 13:
		var progress := fposmod(phase * (0.26 + float(index % 4) * 0.035) + index * 0.173, 1.0)
		var side := cos(float(index) * 7.1)
		var x := side * (46.0 * (1.0 - progress) if inward else 28.0) + sin(progress * 9.0 + index) * 8.0
		var y := -13.0 - progress * (51.0 if inward else 97.0)
		var fade := sin(progress * PI) * (force + _boost * 0.30)
		var at := Vector2(x, y).round()
		if index % 5 == 0:
			draw_circle(at, 4 + progress * 3, Color(_tint.darkened(0.15), fade * 0.12))
		draw_rect(Rect2(at, Vector2(1 + index % 2, 2)), Color(_tint.lightened(0.39), clampf(fade, 0.0, 1.0)))
