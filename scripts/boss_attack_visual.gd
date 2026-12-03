extends Node2D
## Draws animated attack accents in world space, independent of the hitboxes.

const PALETTES := {
	"fraud": [Color("#392d65"), Color("#87c55e"), Color("#e3d7ff")],
	"ice": [Color("#343f89"), Color("#7ccffa"), Color("#e4f2ff")],
	"flegias": [Color("#285d46"), Color("#67cba5"), Color("#d9ffcd")],
	"inquisitor": [Color("#8e2c12"), Color("#ff933a"), Color("#fff2ae")],
	"minotaur": [Color("#76233e"), Color("#f64569"), Color("#ffb893")],
	"guardian": [Color("#5133b8"), Color("#2acde8"), Color("#dbffff")],
	"countess": [Color("#7d153c"), Color("#ff4254"), Color("#ffd0b1")],
	"cerberus": [Color("#ad2e15"), Color("#ff8c27"), Color("#fff4ad")],
	"king": [Color("#9c632b"), Color("#ffc857"), Color("#fff7c8")],
	"ossuary": [Color("#605483"), Color("#b9cbb1"), Color("#f5ffe1")],
	"alpha": [Color("#702b30"), Color("#db8268"), Color("#ffdfad")],
	"venom": [Color("#426b22"), Color("#a8e734"), Color("#f2ffaf")],
	"night": [Color("#38216f"), Color("#9d58f2"), Color("#e3c4ff")],
}

const GLOW_MATERIAL := preload("res://Assets/fx/boss_attack_glow.tres")
const SPECTRAL := preload("res://Assets/fx/boss_attacks/spectral.png")
const BLOOD := preload("res://Assets/fx/boss_attacks/blood.png")
const CERBERUS := preload("res://Assets/fx/boss_attacks/cerberus.png")
const GOLD := preload("res://Assets/fx/boss_attacks/gold.png")
const DEEP_BURSTS := preload("res://Assets/fx/boss_attacks/lower_circles.png")
const FINAL_BURSTS := preload("res://Assets/fx/boss_attacks/final_circles.png")
const FINAL_ROWS := {"fraud": 0, "ice": 1}
const BURST_ROWS := {"flegias": 0, "inquisitor": 1, "minotaur": 2}
const CELL := 72
const WEAPON_ART := {
	"guardian": SPECTRAL, "countess": BLOOD, "cerberus": CERBERUS, "alpha": CERBERUS,
}

var form := "arc"
var element := "guardian"
var extent := 90.0
var direction := 1
var duration := 0.34
var _age := 0.0


static func emit(parent: Node, at: Vector2, shape: String, palette: String,
		size: float, facing := 1, seconds := 0.34) -> void:
	var effect: Node2D = new()
	effect.form = shape
	effect.element = palette
	effect.extent = size
	effect.direction = facing
	effect.duration = seconds
	parent.add_child(effect)
	effect.global_position = at


func _ready() -> void:
	z_index = 4
	material = GLOW_MATERIAL
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var p := _age / duration
	var colors: Array = PALETTES[element]
	draw_set_transform(Vector2.ZERO, 0, Vector2(direction, 1))
	match form:
		"arc", "overhead", "tail", "claw", "bite", "wake":
			var illustrated := form != "wake" and WEAPON_ART.has(element)
			if illustrated:
				var art_size := extent * (0.98 if form == "bite" else 1.28)
				var box := Rect2(extent * 0.54 - art_size * 0.62, -art_size * 0.72, art_size, art_size)
				if form == "overhead":
					draw_set_transform(Vector2(extent * 0.37, 0), 0.52 * direction, Vector2(direction, 1))
					box.position.x = -art_size * 0.46
				var tone := Color("#ffba83") if element in ["alpha", "cerberus"] else Color.WHITE
				_sequence(self, WEAPON_ART[element], 0, box, p, Color(tone, 0.65 if form in ["bite", "claw"] else 1.0))
				draw_set_transform(Vector2.ZERO, 0, Vector2(direction, 1))
			_weapon(self, form, extent, p, colors, illustrated)
			if form != "wake" and p > 0.16:
				_contact_fragments(p, colors)
		"chain":
			var reach := extent * (1.0 - smoothstep(0.12, 1.0, p))
			var links := ceili(reach / 12.0)
			for index in links:
				var at := Vector2(index * 12.0, sin(index * 0.61 - p * 8.0) * 8.0)
				var span := Vector2(8, 3 if index % 2 == 0 else 5)
				ring(self, at, span, 0, TAU, Color(colors[0], 0.95), 4)
				ring(self, at - Vector2(0, 1), span, 0, TAU, Color(colors[2], 0.78), 1)
		"flash":
			if element in ["guardian", "countess", "venom"]:
				var art: Texture2D = {"guardian": SPECTRAL, "countess": BLOOD, "venom": CERBERUS}[element]
				var glow := extent * 3.55
				_frames(self, art, 1, Rect2(-glow * 0.56, -glow * 0.48, glow, glow), 3.0 + p * 2.0,
					Color(1, 1, 1, 1.0 - smoothstep(0.35, 1.0, p)))
			var opacity := 1.0 - smoothstep(0.13, 0.86, p)
			var size := extent * lerpf(0.42, 1.0, smoothstep(0, 0.55, p))
			_diamond(self, Vector2.ZERO, Vector2(size, size * 0.60), Color(colors[0], opacity * 0.64))
			_diamond(self, Vector2.ZERO, Vector2(size * 0.82, size * 0.36), Color(colors[1], opacity * 0.9))
			_diamond(self, Vector2.ZERO, Vector2(size * 0.43, size * 0.22), Color(colors[2], opacity))
			_sparks(self, colors, extent * 1.5, p, opacity, false)
		_:
			ground(self, form, element, extent, p, 1.0)


func _contact_fragments(p: float, colors: Array) -> void:
	var t := (p - 0.16) / 0.84
	var at := Vector2(extent * 0.72, extent * (0.20 if form == "overhead" else -0.04))
	var fade := smoothstep(0, 0.08, t) * (1.0 - smoothstep(0.38, 1.0, t))
	for i in range(5):
		var angle := -1.7 + i * 0.43
		var velocity := Vector2.from_angle(angle) * (18 + (i * 7) % 19)
		var point := at + velocity * t
		match element:
			"guardian":
				point += Vector2(sin(t * 7 + i) * 5 * t, -12 * t * t)
				_diamond(self, point.round(), Vector2(1.4, 3.2), Color(colors[1 + i % 2], fade))
			"countess":
				point.y += 21 * t * t
				draw_line(point.round(), (point - Vector2(2, 5 * t - 2)).round(), Color(colors[1], fade), 2)
			"king", "ossuary":
				point.y += 30 * t * t
				draw_rect(Rect2(point.round(), Vector2(3, 2)), Color(colors[0], fade))
				draw_rect(Rect2(point.round(), Vector2(2, 1)), Color(colors[2], fade))
			_:
				point.y -= 9 * t * t
				draw_line(point.round(), (point - velocity * 0.14).round(), Color(colors[1 + i % 2], fade), 1.5)


static func _sequence(item: CanvasItem, art: Texture2D, row: int, box: Rect2, p: float, tone: Color) -> void:
	# Let the brightest cel land early, then give the fragments time to disperse.
	var frame := lerpf(0, 3, p / 0.43) if p < 0.43 else lerpf(3, 5, (p - 0.43) / 0.57)
	tone.a *= 1.0 - smoothstep(0.76, 1.0, p)
	_frames(item, art, row, box, frame, tone)


static func _frames(item: CanvasItem, art: Texture2D, row: int, box: Rect2, frame: float, tone: Color) -> void:
	var first := clampi(floori(frame), 0, 5)
	# Hold each cel briefly and blend only near the handoff so the edges stay crisp.
	var blend := smoothstep(0.36, 0.91, frame - first)
	if tone.a * (1.0 - blend) > 0.005:
		item.draw_texture_rect_region(art, box, Rect2(first * CELL, row * CELL, CELL, CELL), Color(tone, tone.a * (1.0 - blend)))
	if first < 5 and tone.a * blend > 0.005:
		item.draw_texture_rect_region(art, box, Rect2((first + 1) * CELL, row * CELL, CELL, CELL), Color(tone, tone.a * blend))


static func projectile(item: CanvasItem, element: String, radius: float, time: float, opacity: float) -> bool:
	var art: Texture2D
	var anchor := Vector2(0.73, 0.49)
	match element:
		"guardian":
			art = SPECTRAL
		"countess":
			art = BLOOD
			anchor = Vector2(0.74, 0.48)
		"venom":
			art = CERBERUS
			anchor = Vector2(0.73, 0.44)
		_:
			return false
	var size := radius * 5.9
	var frame := lerpf(1.0, 2.60, smoothstep(0, 0.13, time)) if time < 0.13 else 2.60 + sin((time - 0.13) * 13.0) * 0.37
	_frames(item, art, 1, Rect2(-anchor * size, Vector2.ONE * size), frame, Color(1, 1, 1, opacity))
	return true


static func ring(item: CanvasItem, center: Vector2, axes: Vector2, start: float,
		sweep: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	for i in range(33):
		var angle := start + sweep * i / 32.0
		points.append(center + Vector2.from_angle(angle) * axes)
	item.draw_polyline(points, color, width)


static func shield(item: CanvasItem, center: Vector2, axes: Vector2, time: float,
		strength: float, element: String) -> void:
	var colors: Array = PALETTES[element]
	var edge := axes * (0.93 + 0.07 * strength)
	if element in ["king", "guardian"]:
		var art := GOLD if element == "king" else SPECTRAL
		var box := Rect2(center - Vector2(edge.x * 1.34, edge.y * 1.67), Vector2(edge.x * 2.68, edge.y * 2.10))
		_frames(item, art, 2, box, 1.0 + strength * 1.85 + sin(time * 8.0) * 0.13, Color(1, 1, 1, strength * 0.88))
	ring(item, center, edge, PI, PI, Color(colors[0], 0.26 * strength), 7)
	ring(item, center, edge, PI, PI, Color(colors[1], 0.85 * strength), 2)
	ring(item, center, edge * Vector2(0.72, 1.0), PI, PI, Color(colors[2], 0.44 * strength), 1)
	ring(item, center, Vector2(edge.x, edge.x * 0.18), 0, TAU, Color(colors[1], 0.66 * strength), 1.7)
	for i in range(5):
		var angle := PI + (i + 0.5) * PI / 5.0
		var at := center + Vector2.from_angle(angle) * edge
		_diamond(item, at, Vector2(3, 6), Color(colors[2], strength * (0.65 + 0.30 * sin(time * 9 - i))))


static func warning_ring(item: CanvasItem, radius: float, time: float, progress: float, element: String) -> void:
	var colors: Array = PALETTES[element]
	if BURST_ROWS.has(element) or FINAL_ROWS.has(element):
		_deep_burst(item, element, radius, progress, .63)
	var opacity := smoothstep(0.0, 0.16, progress)
	var axes := Vector2(radius, radius * 0.22)
	ring(item, Vector2.ZERO, axes, 0, TAU, Color(colors[0], opacity * 0.66), 5)
	ring(item, Vector2.ZERO, axes, 0, TAU, Color(colors[1], opacity * 0.71), 1.4)
	ring(item, Vector2.ZERO, axes * 0.84, -PI / 2, TAU * progress, Color(colors[2], opacity * 0.93), 1.3)
	for i in range(6):
		var point := Vector2.from_angle(time * 2.8 + i * TAU / 6.0) * axes
		_diamond(item, point, Vector2(2.1, 3.3), Color(colors[2], opacity))


static func ground(item: CanvasItem, shape: String, element: String,
		radius: float, p: float, strength: float) -> void:
	var colors: Array = PALETTES[element]
	var rise := smoothstep(0.0, 0.22, p)
	var fade := (1.0 - smoothstep(0.22, 1.0, p)) * strength
	var expansion := lerpf(0.55, 1.38, 1.0 - pow(1.0 - p, 3.0))
	if fade < 0.01:
		return
	_ground_art(item, shape, element, radius, p, strength)
	fade *= 0.62
	var axes := Vector2(radius * expansion, minf(13, radius * 0.21) * expansion)
	ring(item, Vector2.ZERO, axes, p * 1.8, TAU, Color(colors[0], 0.25 * fade), 8)
	ring(item, Vector2.ZERO, axes, 0, TAU, Color(colors[1], 0.82 * fade), 2.2)
	ring(item, Vector2.ZERO, axes * 0.74, -p * 2.0, TAU, Color(colors[2], 0.62 * fade), 1)
	match shape:
		"stone", "crystal", "bone":
			_shards(item, shape, colors, radius, maxf(0.04, rise), p, fade)
		"lightning", "beam", "bloodfall":
			_column(item, colors, radius, p, fade, shape == "beam")
			if shape == "beam":
				_shards(item, "stone", colors, radius * 0.76, maxf(0.04, rise), p, fade)
			elif shape == "bloodfall":
				_shards(item, "crystal", colors, radius * 0.64, maxf(0.04, rise) * 0.58, p, fade)
		"flame", "soul", "vortex", "pool":
			if rise > 0.15:
				_plumes(item, shape, colors, radius, p, rise, fade)
		"shadow":
			if rise > 0.15:
				_plumes(item, "vortex", colors, radius, p, rise, fade)
	_sparks(item, colors, radius, p, fade, shape == "pool")


static func _ground_art(item: CanvasItem, shape: String, element: String, radius: float, p: float, strength: float) -> void:
	if BURST_ROWS.has(element) or FINAL_ROWS.has(element):
		_deep_burst(item, element, radius, 2.0 + 5.0 * p, strength)
		return
	var art: Texture2D
	var row := 0
	var anchor := Vector2(0.5, 0.82)
	var tone := Color.WHITE
	match shape:
		"soul", "vortex":
			art = SPECTRAL
			row = 3 if shape == "soul" else 2
			anchor.y = 0.85 if shape == "soul" else 0.78
		"lightning", "bloodfall":
			art = BLOOD
			row = 2
		"crystal":
			art = BLOOD if element == "countess" else GOLD
			row = 3 if element == "countess" else 0
		"pool", "shadow", "flame":
			art = CERBERUS
			row = {"pool": 2, "shadow": 3, "flame": 0}[shape]
			anchor.y = 0.74 if shape == "pool" else 0.82
			if shape == "flame":
				tone = Color("#ffbc82")
		"stone", "beam", "bone", "ring", "overhead":
			art = GOLD
			row = {"beam": 3, "ring": 1}.get(shape, 0)
			if element == "ossuary":
				tone = Color("#c8e7f1")
			elif element == "alpha":
				tone = Color("#da9d88")
		_:
			return
	var width := clampf(radius * (2.75 if shape != "ring" else 2.30), 52, 250)
	var size := Vector2(width, minf(width, 156.0))
	_sequence(item, art, row, Rect2(-anchor * size, size), p, Color(tone, strength))


static func _deep_burst(item: CanvasItem, element: String, radius: float, frame: float, alpha: float) -> void:
	var size := clampf(radius * 2.48, 42.0, 260.0)
	var bounds := Rect2(-size * 0.5, -size * 0.946, size, size)
	var final := FINAL_ROWS.has(element)
	var sheet := FINAL_BURSTS if final else DEEP_BURSTS
	var rows := FINAL_ROWS if final else BURST_ROWS
	var row := float(rows[element]) * 128.0
	var current := clampi(floori(frame), 0, 7)
	var blend := smoothstep(0.15, 0.9, fposmod(frame, 1.0)) if current < 7 else 0.0
	item.draw_texture_rect_region(sheet, bounds, Rect2(current * 128, row, 128, 128),
		Color(1, 1, 1, alpha * (1.0 - blend)))
	if blend > 0.0:
		item.draw_texture_rect_region(sheet, bounds, Rect2((current + 1) * 128, row, 128, 128),
			Color(1, 1, 1, alpha * blend))


static func flight(item: CanvasItem, element: String, radius: float, time: float, opacity: float) -> void:
	var colors: Array = PALETTES[element]
	# Keep the bright head at the collision origin. The curved ribbons always trail behind it.
	for strand in range(3):
		var points := PackedVector2Array()
		for i in range(15):
			var t := i / 14.0
			var distance := radius * (2.1 + strand * 0.8)
			var y := (strand - 1) * radius * 0.53 + sin(time * 20.0 - t * 6.0 + strand) * radius * 0.51
			points.append(Vector2(-distance * (1.0 - t), y * sin(PI * t)))
		_ribbon(item, points, radius * (0.52 - strand * 0.09), colors, opacity * 0.78)
	for i in range(4):
		var t := fposmod(time * 2.9 + i * 0.29, 1.0)
		var at := Vector2(-radius * (1.0 + t * 4.0), sin(t * 5.0 + i * 2.3) * radius * t)
		_diamond(item, at, Vector2(2.8, 1.1), Color(colors[1], (1.0 - t) * opacity))


static func wave(item: CanvasItem, element: String, radius: float, time: float, opacity: float) -> void:
	var colors: Array = PALETTES[element]
	for crest in range(3):
		var points := PackedVector2Array()
		for i in range(21):
			var t := i / 20.0
			var height := radius * (1.9 - crest * 0.36) * (0.93 + 0.07 * sin(time * 13 + crest))
			var x := radius * (t * t * 1.9 - 2.3 + crest * 0.40)
			points.append(Vector2(x, 14 - sin(t * PI * 0.72) * height))
		_ribbon(item, points, 7.0 - crest, colors, opacity * (0.72 + 0.10 * crest))
		if element == "king":
			var point := points[11] + Vector2(0, -5 - sin(time * 19 + crest) * 5)
			_diamond(item, point, Vector2(4, 7 - crest), Color(colors[1 + crest % 2], opacity))
	ring(item, Vector2(-5, 14), Vector2(radius * 1.52, 4), PI * 0.1, PI * 0.88,
		Color(colors[1], opacity * 0.63), 1.4)


static func _weapon(item: CanvasItem, shape: String, reach: float, p: float, colors: Array, illustrated: bool) -> void:
	var opacity := smoothstep(0.0, 0.09, p) * (1.0 - smoothstep(0.28, 0.91, p))
	if illustrated and shape not in ["claw", "bite"]:
		opacity *= 0.40
	var travel := 1.0 - pow(1.0 - p, 4.0)
	var end := lerpf(0.26, 1.0, travel)
	if opacity > 0.01:
		var count := 3 if shape in ["claw", "wake"] else (2 if shape in ["bite", "tail"] else 1)
		for layer in count:
			var points := PackedVector2Array()
			for i in range(25):
				var t := lerpf(maxf(0.0, end - 0.78), end, i / 24.0)
				match shape:
					"overhead":
						points.append(Vector2(sin(t * PI * 0.79) * reach * 0.86, -cos(t * PI * 0.79) * reach * 0.51))
					"bite":
						var jaw := -1.0 if layer == 0 else 1.0
						points.append(Vector2(reach * (0.15 + 0.68 * t), jaw * reach * (0.32 - travel * 0.17) * sin(PI * t)))
					"wake":
						points.append(Vector2(-reach * (1.08 - t), (layer - 1) * 12 + sin(t * 4.0 + layer) * 6))
					_:
						var angle := lerpf(-1.21, 1.26, t)
						points.append(Vector2(cos(angle) * reach * (0.88 - layer * 0.12), sin(angle) * reach * 0.46 + layer * 5))
			_ribbon(item, points, 12.0 if count == 1 else 6.5, colors, opacity * (1.0 - layer * 0.17))
			if shape == "bite":
				for i in range(6, 23, 4):
					var point := points[i]
					var tooth := 7.0 if layer == 0 else -7.0
					item.draw_colored_polygon(PackedVector2Array([point - Vector2(4, 0), point + Vector2(3, 0),
						point + Vector2(-1, tooth)]), Color(colors[2], opacity * 0.83))
			elif shape == "tail":
				for i in range(3, 24, 3):
					var point := points[i]
					var angle := (points[i+1] - point).angle()
					var link := PackedVector2Array()
					for segment in range(13):
						var edge := Vector2.from_angle(segment * TAU / 12.0) * Vector2(6, 2.5 + 2 * (i % 2))
						link.append(point + edge.rotated(angle))
					item.draw_polyline(link, Color(colors[2], opacity * 0.76), 1.3)
	if shape != "wake":
		_sparks(item, colors, reach * 0.38, p, 0.77 * (1.0 - smoothstep(0.14, 0.88, p)), false, Vector2(reach * 0.60, 0))


static func _ribbon(item: CanvasItem, points: PackedVector2Array, width: float, colors: Array, opacity: float) -> void:
	if opacity < 0.02:
		return
	var vertices := PackedVector2Array()
	var vertex_colors := PackedColorArray()
	var indices := PackedInt32Array()
	# Flat bands with narrow transitions keep the procedural trails close to the
	# discrete highlights in the painted cels.
	var offsets := [-1.0, -0.61, -0.54, -0.25, -0.18, 0.18, 0.25, 0.54, 0.61, 1.0]
	var rim := Color(colors[0], opacity * 0.46)
	var shoulder := Color(colors[1], opacity * 0.61)
	var core := Color(colors[2], opacity * 0.83)
	var band := [rim, rim, shoulder, shoulder, core, core, shoulder, shoulder, rim, rim]
	for i in points.size():
		var t := float(i) / (points.size() - 1.0)
		var normal := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized().orthogonal()
		var taper := pow(sin(PI * t), 0.8) * (0.48 + t * 0.57) + 0.01
		for lane in offsets.size():
			vertices.append(points[i] + normal * width * taper * float(offsets[lane]))
			vertex_colors.append(band[lane])
		if i > 0:
			for lane in range(offsets.size() - 1):
				var a := (i - 1) * offsets.size() + lane
				var b := a + offsets.size()
				indices.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))
	RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), indices, vertices, vertex_colors)


static func _plumes(item: CanvasItem, shape: String, colors: Array, radius: float, p: float, rise: float, fade: float) -> void:
	var height: float = {"soul": 104.0, "vortex": 112.0, "flame": 78.0, "pool": 26.0}[shape]
	for strand in range(4):
		var points := PackedVector2Array()
		var offset := (strand - 1.5) * radius * 0.44
		for i in range(19):
			var t := i / 18.0
			var x := offset * (1.0 - t * 0.62) + sin(t * 5.8 - p * 8.0 + strand * 1.7) * radius * t * 0.67
			points.append(Vector2(x, -t * height * rise * (0.55 + 0.14 * strand)))
		_ribbon(item, points, 10.0 - strand * 1.5, colors, fade * (0.49 + 0.12 * strand))
		if shape == "pool":
			var bubble := points[13]
			item.draw_circle(bubble, 2.2 + strand * 0.6, Color(colors[1], fade * 0.68), false, 1.2)


static func _shards(item: CanvasItem, shape: String, colors: Array, radius: float, rise: float, p: float, fade: float) -> void:
	for i in range(-3, 4):
		var root := Vector2(i * radius * 0.27, 0)
		var width := radius * (0.14 + 0.025 * (absi(i) % 2))
		var height := (1.0 - absi(i) * 0.16) * (70.0 if shape == "crystal" else 43.0)
		var lift := 0.0 if shape == "crystal" else maxf(0.0, sin(PI * p)) * (6 + absi(i) * 5)
		root.y -= lift
		var tip := root + Vector2(i * radius * 0.13, -(height * rise))
		var left := root + Vector2(-width, -height * 0.25 * rise)
		var right := root + Vector2(width, -height * 0.34 * rise)
		var facet := root.lerp(tip, 0.47) + Vector2(width * 0.29, 0)
		item.draw_colored_polygon(PackedVector2Array([left, tip, right, root]), Color(colors[0], fade * 0.94))
		item.draw_colored_polygon(PackedVector2Array([tip, left, root]), Color(colors[1], fade * 0.58))
		item.draw_polyline(PackedVector2Array([root, facet, tip]), Color(colors[2], fade * 0.71), 1.3)
		if shape in ["crystal", "bone"]:
			_diamond(item, facet, Vector2(2.6, 6.0) * rise, Color(colors[2], fade * 0.91))


static func _column(item: CanvasItem, colors: Array, radius: float, p: float, fade: float, beam: bool) -> void:
	var height := 112.0 * (1.0 - smoothstep(0.38, 0.92, p) * 0.70)
	var width := radius * (0.28 if beam else 0.63)
	for branch in range(3):
		var points := PackedVector2Array([Vector2.ZERO])
		for i in range(1, 9):
			var t := i / 8.0
			var bend := sin(i * 19.2 + floorf(p * 13) * 1.3 + branch * 2.1)
			points.append(Vector2(bend * width * t + (branch - 1) * width * t, -height * t * (1.0 - branch * 0.16)))
		_ribbon(item, points, (6.0 if beam else 4.5) - branch, colors, fade * (1.0 - branch * 0.23))
	if beam:
		ring(item, Vector2(0, -height * 0.33), Vector2(radius * 0.84, height * 0.37),
			p * TAU, PI * 1.37, Color(colors[2], fade * 0.79), 1.9)


static func _sparks(item: CanvasItem, colors: Array, radius: float, p: float, fade: float,
		shallow: bool, origin := Vector2.ZERO) -> void:
	for i in range(10):
		var heading := lerpf(0.13, PI - 0.13, i / 9.0)
		var distance := radius * (0.48 + 0.16 * (i % 4)) * p * 1.65
		var offset := Vector2(cos(heading), -sin(heading) * (0.43 if shallow else 1.0)) * distance
		var drift := Vector2(0, p * p * radius * 0.28)
		var at := (origin + offset + drift).round()
		var size := 2.0 if p < 0.48 and i % 3 != 0 else 1.0
		item.draw_rect(Rect2(at, Vector2(size, size * (2.0 if i % 3 == 0 else 1.0))), Color(colors[1 + i % 2], fade))


static func _diamond(item: CanvasItem, point: Vector2, size: Vector2, color: Color) -> void:
	item.draw_colored_polygon(PackedVector2Array([point - Vector2(0, size.y), point + Vector2(size.x, 0),
		point + Vector2(0, size.y), point - Vector2(size.x, 0)]), color)
