extends Node
## Herramienta temporal: convierte los mapas ASCII en escenas editables.
## Se ejecuta una sola vez con --headless res://Scenes/Bake.tscn

const LD = preload("res://scripts/level_data.gd")
const LEVEL_SCRIPT = preload("res://scripts/level.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const BOSS_SCRIPT = preload("res://scripts/boss_caballero.gd")
const ENEMY_INFO := [
	{"frames": "res://Assets/enemies/zombie_armored/frames.tres", "scale": 0.38, "bw": 26.0, "bh": 62.0, "tongue": false},
	{"frames": "res://Assets/enemies/zombie_stalker/frames.tres", "scale": 0.38, "bw": 26.0, "bh": 62.0, "tongue": false},
	{"frames": "res://Assets/enemies/zombie_experimental/frames.tres", "scale": 0.38, "bw": 28.0, "bh": 64.0, "tongue": true},
	{"frames": "res://Assets/enemies/zombie_toxic/frames.tres", "scale": 0.40, "bw": 30.0, "bh": 66.0, "tongue": false},
]
const SCENES := [
	"res://Scenes/Levels/Level1.tscn",
	"res://Scenes/Levels/Level2.tscn",
	"res://Scenes/Levels/Level3.tscn",
]


func _ready() -> void:
	# La campaña actual se construye desde LevelData. El horneador anterior
	# solo admite el catálogo antiguo y no debe sobrescribir las escenas.
	if String(LD.get_level(0).theme) != "cemetery":
		print("Campaña basada en LevelData. No requiere horneado.")
		get_tree().quit()
		return
	for i in SCENES.size():
		_bake(i)
	get_tree().quit()


func _bake(index: int) -> void:
	var data: Dictionary = LD.get_level(index)
	var theme := String(data.theme)
	var rows: Array = data.map
	var height := rows.size()
	var width := String(rows[0]).length()
	var root := Node2D.new()
	root.name = "Level%d" % (index + 1)
	add_child(root)

	var start := Vector2(2.0 * LD.TILE, (height - 2) * LD.TILE)
	var exit_tile := Vector2i(-1, -1)
	var boss_tile := Vector2i(-1, -1)

	var bg := CanvasLayer.new()
	bg.name = "Background"
	bg.layer = -20
	root.add_child(bg)
	for spec in [["bg_far", 0.08, 1.0], ["bg_mid", 0.24, 0.9], ["bg_near", 0.48, 0.85]]:
		var s := Sprite2D.new()
		s.name = String(spec[0]).to_pascal_case()
		s.texture = load("res://Assets/world/%s/%s.png" % [theme, spec[0]])
		s.centered = false
		s.region_enabled = true
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.region_rect = Rect2(0, 0, width * LD.TILE + 1280, 360)
		s.modulate = Color(1, 1, 1, float(spec[2]))
		s.set_meta("parallax_factor", float(spec[1]))
		bg.add_child(s)
	var tint := CanvasModulate.new()
	tint.name = "Tint"
	tint.color = data.tint
	root.add_child(tint)

	var world := Node2D.new()
	world.name = "World"
	root.add_child(world)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var block_n := 0
	var plat_n := 0
	var spike_n := 0
	var decor_n := 0
	var enemy_n := 0
	for y in height:
		var row := String(rows[y])
		var x := 0
		while x < width:
			var ch := row[x]
			match ch:
				"#":
					var x0 := x
					while x < width and row[x] == "#":
						x += 1
					_add_block(root, world, theme, x0, x - 1, y, block_n)
					block_n += 1
					continue
				"=":
					var p0 := x
					while x < width and row[x] == "=":
						x += 1
					_add_platform(root, world, theme, p0, x - 1, y, plat_n)
					plat_n += 1
					continue
				"^":
					_add_spike(root, world, theme, x, y, spike_n)
					spike_n += 1
				"P":
					start = Vector2(x * LD.TILE + LD.TILE * 0.5, (y + 1) * LD.TILE)
				"E":
					exit_tile = Vector2i(x, y)
				"B":
					boss_tile = Vector2i(x, y)
				"s", "v", "z", "d":
					var t: int = {"s": 0, "v": 1, "z": 2, "d": 3}[ch]
					_add_enemy(root, entities, t, x, y, enemy_n)
					enemy_n += 1
				"t":
					_add_decor(root, world, theme, "tombstone.png", x, y, 48, 64, false, false, decor_n)
					decor_n += 1
				"p":
					_add_decor(root, world, theme, "pillar.png", x, y, 48, 128, false, false, decor_n)
					decor_n += 1
				"b":
					_add_decor(root, world, theme, "bones.png", x, y, 48, 24, false, false, decor_n)
					decor_n += 1
				"c":
					_add_decor(root, world, theme, "candle.png", x, y, 16, 32, true, false, decor_n)
					decor_n += 1
				"T":
					_add_decor(root, world, theme, "torch.png", x, y, 16, 48, true, true, decor_n)
					decor_n += 1
			x += 1

	if exit_tile.x >= 0:
		_add_gate(root, world, theme, exit_tile)
	if boss_tile.x >= 0:
		_add_boss(root, entities, boss_tile)

	var marker := Marker2D.new()
	marker.name = "PlayerStart"
	marker.position = start
	root.add_child(marker)

	_set_owner_recursive(root, root)
	for child in entities.get_children():
		if child.has_meta("enemy_type_bake"):
			child.set_script(ENEMY_SCRIPT)
			child.set("enemy_type", int(child.get_meta("enemy_type_bake")))
			child.remove_meta("enemy_type_bake")
		elif child.has_meta("boss_bake"):
			child.set_script(BOSS_SCRIPT)
			child.remove_meta("boss_bake")
	root.set_script(LEVEL_SCRIPT)
	root.set("level_index", index)

	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err != OK:
		push_error("No se pudo empaquetar el nivel %d: %s" % [index + 1, err])
	else:
		err = ResourceSaver.save(packed, SCENES[index])
		if err != OK:
			push_error("No se pudo guardar %s: %s" % [SCENES[index], err])
		else:
			print("Baked %s (%d enemies, %d blocks, %d platforms, %d spikes, %d decor)" % [
				SCENES[index], enemy_n, block_n, plat_n, spike_n, decor_n
			])
	root.free()


func _own(_node: Node, _root: Node) -> void:
	# El propietario se asigna al final, cuando todo el árbol ya está montado.
	pass


func _set_owner_recursive(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
		_set_owner_recursive(child, root)


func _add_block(root: Node, world: Node, theme: String, x0: int, x1: int, y: int, n: int) -> void:
	var body := StaticBody2D.new()
	body.name = "Block%d" % n
	body.collision_layer = 1
	body.collision_mask = 0
	var w := float(x1 - x0 + 1) * LD.TILE
	body.position = Vector2(x0 * LD.TILE + w * 0.5, y * LD.TILE + LD.TILE * 0.5)
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, LD.TILE)
	shape.shape = rect
	body.add_child(shape)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load("res://Assets/world/%s/tile.png" % theme)
	sprite.centered = false
	sprite.region_enabled = true
	sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sprite.region_rect = Rect2(0, 0, w, LD.TILE)
	sprite.position = Vector2(-w * 0.5, -LD.TILE * 0.5)
	body.add_child(sprite)
	_own(body, root)
	_own(shape, root)
	_own(sprite, root)
	world.add_child(body)


func _add_platform(root: Node, world: Node, theme: String, x0: int, x1: int, y: int, n: int) -> void:
	var body := StaticBody2D.new()
	body.name = "Platform%d" % n
	body.collision_layer = 1
	body.collision_mask = 0
	var w := float(x1 - x0 + 1) * LD.TILE
	body.position = Vector2(x0 * LD.TILE + w * 0.5, y * LD.TILE + 7.0)
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, 14.0)
	shape.shape = rect
	shape.one_way_collision = true
	shape.one_way_collision_margin = 8.0
	body.add_child(shape)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load("res://Assets/world/%s/platform.png" % theme)
	sprite.centered = false
	sprite.region_enabled = true
	sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sprite.region_rect = Rect2(0, 0, w, 16)
	sprite.position = Vector2(-w * 0.5, -8.0)
	body.add_child(sprite)
	_own(body, root)
	_own(shape, root)
	_own(sprite, root)
	world.add_child(body)


func _add_spike(root: Node, world: Node, theme: String, x: int, y: int, n: int) -> void:
	var area := Area2D.new()
	area.name = "Spikes%d" % n
	area.collision_layer = 0
	area.collision_mask = 2
	area.position = Vector2(x * LD.TILE + LD.TILE * 0.5, (y + 1) * LD.TILE - 16.0)
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(42, 20)
	shape.shape = rect
	area.add_child(shape)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load("res://Assets/world/%s/spike.png" % theme)
	sprite.position = Vector2(0, -2)
	area.add_child(sprite)
	area.set_meta("hazard", true)
	_own(area, root)
	_own(shape, root)
	_own(sprite, root)
	world.add_child(area)


func _add_decor(root: Node, world: Node, theme: String, file: String, x: int, y: int, tw: int, th: int, light: bool, flicker: bool, n: int) -> void:
	var s := Sprite2D.new()
	s.name = "Decor%d_%s" % [n, file.get_basename()]
	s.texture = load("res://Assets/world/%s/%s" % [theme, file])
	s.position = Vector2(x * LD.TILE + LD.TILE * 0.5, (y + 1) * LD.TILE - th * 0.5)
	s.z_index = 0
	_own(s, root)
	world.add_child(s)
	if light:
		var l := PointLight2D.new()
		l.name = "Light"
		l.texture = load("res://Assets/fx/light.png")
		l.color = Color(1.0, 0.62, 0.32) if flicker else Color(1.0, 0.75, 0.45)
		l.energy = 0.9 if flicker else 0.45
		l.texture_scale = 0.75 if flicker else 0.3
		l.position = Vector2(0, -th * 0.3)
		if flicker:
			l.set_meta("flicker", true)
		_own(l, root)
		s.add_child(l)


func _add_enemy(root: Node, entities: Node, t: int, x: int, y: int, n: int) -> void:
	var info: Dictionary = ENEMY_INFO[t]
	var e := CharacterBody2D.new()
	e.name = "Enemy%d" % n
	e.set_meta("enemy_type_bake", t)
	e.collision_layer = 4
	e.collision_mask = 1
	e.z_index = 1
	e.position = Vector2(x * LD.TILE + LD.TILE * 0.5, (y + 1) * LD.TILE)

	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = load(String(info.frames))
	sprite.scale = Vector2(float(info.scale), float(info.scale))
	sprite.position = Vector2(0, -112.0 * float(info.scale))
	sprite.animation = &"idle"
	sprite.autoplay = "idle"
	e.add_child(sprite)

	var tongue := AnimatedSprite2D.new()
	tongue.name = "Tongue"
	tongue.sprite_frames = load("res://Assets/enemies/zombie_tongue/tongue_frames.tres")
	tongue.scale = Vector2(float(info.scale), float(info.scale))
	tongue.position = Vector2(-12.0, -112.0 * float(info.scale) - 12.0)
	tongue.animation = &"idle"
	tongue.autoplay = "idle"
	tongue.visible = bool(info.tongue)
	e.add_child(tongue)

	var body := CollisionShape2D.new()
	body.name = "Body"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(float(info.bw), float(info.bh))
	body.shape = shape
	body.position = Vector2(0, -float(info.bh) * 0.5)
	e.add_child(body)

	_own(e, root)
	_own(sprite, root)
	_own(tongue, root)
	_own(body, root)
	entities.add_child(e)


func _add_boss(root: Node, entities: Node, tile: Vector2i) -> void:
	var b := CharacterBody2D.new()
	b.name = "Boss"
	b.set_meta("boss_bake", true)
	b.collision_layer = 4
	b.collision_mask = 1
	b.z_index = 1
	b.position = Vector2(tile.x * LD.TILE + LD.TILE * 0.5, (tile.y + 1) * LD.TILE)
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = load("res://Assets/BOSS/caballero_frames.tres")
	sprite.scale = Vector2(0.8, 0.8)
	sprite.offset = Vector2(0, -70.0)
	sprite.animation = &"idle"
	sprite.autoplay = "idle"
	b.add_child(sprite)
	var body := CollisionShape2D.new()
	body.name = "Body"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(38.0, 80.0)
	body.shape = shape
	body.position = Vector2(0, -40.0)
	b.add_child(body)
	_own(b, root)
	_own(sprite, root)
	_own(body, root)
	entities.add_child(b)


func _add_gate(root: Node, world: Node, theme: String, tile: Vector2i) -> void:
	var gate := Sprite2D.new()
	gate.name = "Gate"
	gate.texture = load("res://Assets/world/%s/gate.png" % theme)
	gate.position = Vector2(tile.x * LD.TILE + LD.TILE * 0.5, (tile.y + 1) * LD.TILE - 64.0)
	gate.modulate = Color(0.95, 0.9, 0.78, 0.95)
	_own(gate, root)
	world.add_child(gate)

	var light := PointLight2D.new()
	light.name = "Light"
	light.texture = load("res://Assets/fx/light.png")
	light.color = Color(1.0, 0.85, 0.55)
	light.energy = 1.2
	light.texture_scale = 0.85
	light.position = Vector2(0, 10)
	_own(light, root)
	gate.add_child(light)

	var label := Label.new()
	label.name = "Label"
	label.text = "SALIDA"
	label.position = Vector2(-32, -100)
	label.size = Vector2(64, 20)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.6))
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.03))
	label.add_theme_constant_override("outline_size", 3)
	_own(label, root)
	gate.add_child(label)

	var area := Area2D.new()
	area.name = "Exit"
	area.collision_layer = 0
	area.collision_mask = 2
	area.position = Vector2(tile.x * LD.TILE + LD.TILE * 0.5, (tile.y + 1) * LD.TILE - 70.0)
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(56, 130)
	shape.shape = rect
	area.add_child(shape)
	area.set_meta("exit", true)
	_own(area, root)
	_own(shape, root)
	world.add_child(area)
