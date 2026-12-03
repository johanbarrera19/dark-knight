extends Node2D
## Cada ciclo emite una advertencia y puede acertar una sola vez.

const TRAP_ART := [
	preload("res://Assets/world/mechanisms/traps_forest.png"),
	preload("res://Assets/world/mechanisms/traps_village.png"),
	preload("res://Assets/world/mechanisms/traps_catacombs.png"),
	preload("res://Assets/world/mechanisms/traps_cathedral.png"),
	preload("res://Assets/world/mechanisms/traps_styx.png"),
	preload("res://Assets/world/mechanisms/traps_dis.png"),
	preload("res://Assets/world/mechanisms/traps_violence.png"),
	preload("res://Assets/world/mechanisms/traps_malebolge.png"),
	preload("res://Assets/world/mechanisms/traps_cocytus.png"),
]
const PART_SIZE: Array[Vector2] = [
	Vector2(40,40), Vector2(36,36), Vector2(42,42), Vector2(62,54), Vector2(62,54), Vector2(36,62),
	Vector2(36,42), Vector2(26,9), Vector2(54,6), Vector2(22,13), Vector2(32,58), Vector2(16,62),
	Vector2(24,22), Vector2(24,8), Vector2(48,12), Vector2(17,56),
]
const HEADS := {"saw": 0, "blade": 1, "axe": 2, "guillotine": 3, "block": 4, "crusher": 5}
const SPELLS := {"flame": 16, "blood": 20, "poison": 24, "rune": 28, "frost": 16}
const SETTINGS := {
	"guillotine": [0.96, 0.68, "#cbb6bf"],
	"spikes": [0.23, 0.42, "#cba67e"],
	"blade": [0.88, 0.82, "#b4bec4"],
	"axe": [0.9, 0.95, "#b59681"],
	"block": [1.05, 0.68, "#a79084"],
	"collapse": [0.82, 1.85, "#aa9065"],
	"flame": [0.92, 0.55, "#ff974b"],
	"blood": [0.94, 0.56, "#df4f5a"],
	"poison": [0.93, 1.12, "#b0bd69"],
	"rune": [0.21, 0.38, "#dd79aa"],
	"hands": [0.24, 0.54, "#a388bb"],
	"arrow": [0.87, 0.55, "#debf86"],
	"saw": [0.87, 0.86, "#bfb4a7"],
	"pressure": [0.20, 0.55, "#ce934e"],
	"crusher": [1.04, 0.88, "#b89682"],
	"roots": [0.45, 0.54, "#9cb28f"],
	"cinder": [1.18, 0.51, "#ff7c55"],
	"icicle": [1.0, .48, "#b4e0fc"],
	"frost": [.79, .64, "#acd6fd"],
	"ice_spikes": [.30, .52, "#9dc2ed"],
}
const INFERNAL := ["flame", "blood", "poison", "rune", "hands", "roots", "cinder"]
const AUDIO_ALIASES := {"roots": "hands", "cinder": "flame", "frost": "rune", "icicle": "flame", "ice_spikes": "spikes"}
const REST := 1.65
const FLOOR_APPEAR := 0.075
const FLOOR_RETRACT := 0.22
const FLOOR_APPROACH := 34.0
const SPIKE_HEIGHT := 68.0
const HAND_HEIGHT := 76.0
const HAND_OFFSETS := [-20.0, -7.0, 7.0, 20.0]
const HAND_REACH := [0.84, 1.0, 0.92, 0.87]

var kind := "spikes"
var damage := 12.0
var backwards := false
var controlled := false
var concealed := false
var disabled := false
var travel := Vector2.ZERO
var cycle_speed := 1.0
var motif := ""
var circle := 0
var _art: Texture2D
var floor_span := 54.0
var floor_knockup := 0.0
var affects_enemies := false
var _struck_enemies: Dictionary
var phase := 0
var elapsed := 0.0
var _player: CharacterBody2D
var _settings: Array
var _color: Color
var rotation_angle := 0.0
var _spent := false
var _deck: CollisionShape2D
var _arrow_stopped := false


func _ready() -> void:
	_settings = SETTINGS[kind]
	_color = Color(_settings[2])
	z_index = 1
	if concealed:
		hide()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art = TRAP_ART[clampi(circle, 0, TRAP_ART.size() - 1)]
	if kind == "collapse":
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		_deck = CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(88, 9)
		_deck.shape = shape
		_deck.position.y = 4.5
		_deck.one_way_collision = true
		body.add_child(_deck)
		add_child(body)


func _physics_process(delta: float) -> void:
	if phase == 0 and (controlled or disabled):
		return
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
		if _player == null:
			return
	var offset := _player.global_position - global_position
	if phase == 0:
		if _player.dead or not _should_start(offset):
			return
		trigger()
	rotation_angle = fmod(rotation_angle + delta * (12.0 if phase == 2 else 4.0), TAU)
	var previous := elapsed
	var quick_warning := phase == 1 and (_springs_from_floor() or kind in ["rune", "pressure"])
	elapsed += delta if quick_warning else delta * cycle_speed
	match phase:
		1:
			if elapsed >= float(_settings[0]):
				phase = 2
				elapsed = 0.0
				_spent = false
				_arrow_stopped = false
				_struck_enemies.clear()
				var cue: String = AUDIO_ALIASES.get(kind, kind)
				var effect := "traps/%s/active" % cue
				if motif in ["branch", "bridge"]:
					effect = "traps/" + motif
				var source := global_position + (_moving_head() if kind in ["blade", "axe", "saw"] else Vector2.ZERO)
				Sfx.play_at(effect, source, 3)
				FX.dust(get_parent(), global_position, 5)
				if motif in ["branch", "column", "bridge"] and _player.global_position.distance_to(global_position) < 200.0:
					GameState.shake(1.7)
				if _deck != null:
					_deck.set_deferred("disabled", true)
		2:
			if kind == "saw" and previous < .48 and elapsed >= .48:
				Sfx.play_at("traps/saw/active", global_position + _moving_head(), 1, -6.0)
			_check_hit(previous)
			if affects_enemies:
				_hit_enemies()
			if kind in ["block","guillotine","crusher"] and previous < float(_settings[1])*0.68 and elapsed >= float(_settings[1])*0.68:
				FX.dust(get_parent(), global_position, 9)
				Sfx.play_at("traps/%s/impact" % kind, global_position, 2)
			if elapsed >= float(_settings[1]):
				phase = 3
				elapsed = 0.0
				Sfx.play_at("traps/reset", global_position, 1, -5.0)
		3:
			if kind in ["blade","axe","saw"] or (_springs_from_floor() and _stroke() > 0.0):
				_check_hit(previous)
				if affects_enemies:
					_hit_enemies()
			if elapsed >= REST:
				if _deck != null:
					_deck.set_deferred("disabled", false)
				phase = 0
				elapsed = 0.0
				if concealed:
					hide()
	queue_redraw()


func trigger() -> bool:
	if disabled or phase != 0 or not is_physics_processing():
		return false
	elapsed = 0.0
	phase = 1
	show()
	Sfx.play_at("traps/%s/warn" % AUDIO_ALIASES.get(kind, kind), global_position, 3)
	FX.dust(get_parent(), global_position, 4)
	queue_redraw()
	return true


func _hit_enemies() -> void:
	if _player.global_position.distance_to(global_position) > 240.0:
		return
	for foe in get_tree().get_nodes_in_group("enemies"):
		if foe.is_in_group("boss") or foe.dead or foe.hp <= 8.0:
			continue
		var id: int = foe.get_instance_id()
		if _struck_enemies.has(id):
			continue
		var offset: Vector2 = foe.global_position - global_position
		if absf(offset.x) > 160.0 or absf(offset.y) > 100.0:
			continue
		var bounds := Rect2(offset - Vector2(12, 57), Vector2(24, 54))
		if _shape_hits(bounds):
			_struck_enemies[id] = true
			# El entorno debilita a los enemigos. El jugador conserva la baja.
			foe.take_damage(minf(damage * 0.58, foe.hp - 7.0), global_position)


func _shape_hits(body: Rect2) -> bool:
	if kind in ["blade", "axe", "saw"]:
		var center := _moving_head()
		return center.distance_squared_to(center.clamp(body.position, body.end)) < _radius() * _radius()
	if kind == "hands":
		var height := HAND_HEIGHT * _stroke()
		for i in HAND_OFFSETS.size():
			var reach: float = height * HAND_REACH[i]
			if reach > 0.0 and body.intersects(Rect2(HAND_OFFSETS[i] - 7.0, -reach, 14.0, reach)):
				return true
		return false
	var zone := _zone()
	return zone.has_area() and body.intersects(zone)


func _should_start(offset: Vector2) -> bool:
	if _springs_from_floor() or kind in ["rune", "pressure"]:
		var half_width := floor_span * 0.5 if kind == "spikes" else (40.0 if kind == "rune" else 27.0)
		return absf(offset.x) <= half_width + FLOOR_APPROACH and absf(offset.y) < 16.0
	if kind == "collapse":
		return absf(offset.x) < 43.0 and absf(offset.y) < 11.0 and _player.is_on_floor()
	if kind in ["blade","axe","saw","guillotine","crusher","block"]:
		return absf(offset.x) < 680.0 and absf(offset.y) < 360.0
	return absf(offset.x) < (162.0 if kind == "arrow" else 118.0) and absf(offset.y) < 74.0


func _check_hit(previous: float) -> void:
	if _spent or _player.dead or kind == "collapse":
		return
	var offset := _player.global_position - global_position
	var height := 41.0 if _player.crouching else 65.0
	var body := Rect2(offset - Vector2(14, height), Vector2(28, height-3.0))
	var contact := false
	if kind in ["arrow", "pressure"]:
		var start := _arrow(previous)
		var end := _arrow(elapsed)
		var query := PhysicsRayQueryParameters2D.create(global_position + start, global_position + end, 1)
		if not _arrow_stopped and start != end and not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
			_arrow_stopped = true
		contact = not _arrow_stopped and body.intersects(Rect2(start, end - start).abs().grow(4.0))
	else:
		contact = _shape_hits(body)
		if contact:
			var source := global_position + (_moving_head() if kind in ["blade", "axe", "saw"] else Vector2(0, -13))
			var ray := PhysicsRayQueryParameters2D.create(source, _player.global_position - Vector2(0, 34), 1)
			contact = get_world_2d().direct_space_state.intersect_ray(ray).is_empty()
	if contact and _player.invuln <= 0.0:
		_spent = true
		if (_springs_from_floor() or kind == "rune") and _player.dodge_guard > 0.0:
			return
		var cue: String = AUDIO_ALIASES.get(kind, kind)
		Sfx.play_at("traps/%s/impact" % cue, _player.global_position, 2)
		_player.take_damage(damage, global_position, 0, kind not in INFERNAL)
		if floor_knockup > 0.0 and not _player.dead:
			_player.velocity.y = -floor_knockup
		if kind in ["hands", "frost"]:
			_player.apply_slow(1.35 if kind == "hands" else .82)


func _arrow(time: float) -> Vector2:
	return Vector2((140.0 - time * 505.0) * (-1.0 if backwards else 1.0), -35.0)


func _radius() -> float:
	return 21.0 if kind == "axe" else 16.0


func _springs_from_floor() -> bool:
	return kind in ["spikes", "hands", "roots", "ice_spikes"]


func _stroke() -> float:
	if _springs_from_floor():
		if phase == 2:
			return smoothstep(0.0, FLOOR_APPEAR, elapsed)
		if phase == 3:
			return 1.0 - smoothstep(0.0, FLOOR_RETRACT, elapsed)
		return 0.0
	if kind in ["axe","saw","blade"] and phase in [1,2]:
		var outward := float(_settings[0])+float(_settings[1])
		var age := elapsed + (float(_settings[0]) if phase == 2 else 0.0)
		return 0.5 - 0.5*cos(PI*clampf(age/outward,0,1))
	if phase == 2:
		var t := clampf(elapsed / float(_settings[1]),0,1)
		if kind in ["block","crusher","guillotine"]:
			return pow(minf(1,t/0.68),2.0)
		return 0.5 - 0.5*cos(t*PI)
	if phase == 3:
		return 0.5 + 0.5*cos(clampf(elapsed/REST,0,1)*PI)
	return 0.0


func _moving_head() -> Vector2:
	var progress := _stroke()
	if travel != Vector2.ZERO:
		return _rail_center() + travel * (2.0 * progress - 1.0)
	if kind == "saw":
		return Vector2(lerpf(-56.0, 56.0, progress), -22.0)
	var angle := lerpf(-0.78, 0.78, progress)
	return Vector2(0, -145) + Vector2(0, 126).rotated(angle)


func _rail_center() -> Vector2:
	return Vector2(0,-25-absf(travel.y)) if motif == "rail_v" else Vector2(0,-25)


func _zone() -> Rect2:
	match kind:
		"block","guillotine":
			return Rect2(-31, lerpf(-143.0, -54.0, _stroke()), 62, 54)
		"crusher":
			return Rect2(lerpf(-96.0, -23.0, _stroke()), -67, 24, 66)
		"flame", "blood":
			return Rect2(-21, -80.0 * sin(PI * clampf(elapsed / float(_settings[1]), 0.0, 1.0)), 42, 80.0 * sin(PI * clampf(elapsed / float(_settings[1]), 0.0, 1.0)))
		"spikes", "hands", "roots", "ice_spikes":
			var span := floor_span if kind == "spikes" else 54.0
			var reach := (SPIKE_HEIGHT if kind == "spikes" else HAND_HEIGHT) * _stroke()
			return Rect2(-span * 0.5, -reach, span, reach)
		"cinder", "icicle":
			return Rect2(-24, -84, 48, 84)
		"poison":
			return Rect2(-52, -52, 104, 50)
		"rune", "frost":
			return Rect2(-40, -52, 80, 51)
		_:
			return Rect2(-27, -28, 54, 28)


func _draw() -> void:
	if _settings.is_empty():
		return
	var warning := phase == 1
	var tint := _color.lightened(0.28) if warning else _color
	var active := phase == 2
	var pulse := 0.5 + 0.35 * sin(elapsed * 25.0)
	var signal_color := Color(tint, pulse)
	var lit := Color(1.18, 1.13, 1.07) if warning else Color.WHITE
	match kind:
		"blade", "axe", "saw":
			var center := _moving_head()
			if travel != Vector2.ZERO:
				_draw_rail(_rail_center() - travel, _rail_center() + travel)
			elif kind == "saw":
				_draw_rail(Vector2(-67, -22), Vector2(67, -22))
			else:
				var mount := Vector2(0, -145)
				_chain(mount, center)
				_draw_part(12, Rect2(mount - Vector2(12, 11), Vector2(24, 22)), lit)
			var angle := (center - Vector2(0, -145)).angle() - PI * 0.5
			var size := Vector2.ONE * _radius() * 2.0
			draw_set_transform(center, rotation_angle if kind == "saw" else angle)
			_draw_part(HEADS[kind], Rect2(-size * 0.5, size), lit)
			draw_set_transform(Vector2.ZERO)
		"arrow", "pressure":
			var source := _arrow(0)
			var facing := -1.0 if backwards else 1.0
			draw_set_transform(source, 0, Vector2(facing, 1))
			_draw_part(6, Rect2(-5, -7, 32, 42), lit)
			draw_set_transform(Vector2.ZERO)
			if kind == "pressure":
				_draw_part(8, Rect2(-27, -5, 54, 6), lit)
			if warning:
				draw_dashed_line(source, _arrow(0.55), signal_color, 1.0, 7.0)
			if active and not _arrow_stopped:
				draw_set_transform(_arrow(elapsed), 0, Vector2(facing, 1))
				_draw_part(7, Rect2(-4, -4, 26, 8))
				draw_set_transform(Vector2.ZERO)
		"block", "crusher", "guillotine":
			var head := _zone()
			if kind == "crusher":
				_draw_rail(Vector2(-98, -37), Vector2(0, -37))
			else:
				for x in [-45, 31]:
					for section in range(3):
						_draw_part(15, Rect2(x, -154 + section * 51, 14, 52))
				_chain(Vector2(0, -152), Vector2(0, head.position.y + 4))
				_draw_part(13, Rect2(-43, -158, 86, 10))
				_draw_part(12, Rect2(-11, -163, 22, 22), lit)
			var slot: int = HEADS[kind]
			if kind == "block":
				slot = {"branch": 32, "column": 33}.get(motif, slot)
			_draw_part(slot, head, lit)
		"collapse":
			var descent := minf(1.0, elapsed * 2.2) if active else _stroke()
			for i in range(4):
				var dy := descent * descent * (51 + i % 3 * 12)
				_draw_part(34 if motif == "bridge" else 9, Rect2(-44 + i * 22, dy, 22, 10), lit)
		"cinder", "icicle":
			var zone := _zone()
			_draw_part(14, Rect2(-25,-4,50,6))
			if warning:
				var drop := smoothstep(0.0, float(_settings[0]), elapsed)
				_draw_part(16 + int(elapsed * 13) % 4, Rect2(-14, lerpf(-230,-32,drop),28,48))
				draw_dashed_line(Vector2(-24,-2), Vector2(24,-2), signal_color, 2, 5)
			elif active:
				_draw_part(16 + mini(3,int(elapsed * 10)), zone, Color(1,1,1,1.0 - elapsed / float(_settings[1])))
		"spikes", "hands", "roots", "ice_spikes":
			_draw_floor_trap(lit, signal_color, warning)
		_:
			var zone := _zone()
			_draw_part(14, Rect2(zone.position.x, -5, zone.size.x, 7), lit)
			if active and zone.size.y > 1.0:
				var frame := elapsed * 18.0
				var current := floori(frame) % 4
				var first: int = SPELLS[kind]
				var blend := smoothstep(0.2, 1.0, fposmod(frame, 1.0))
				_draw_part(first + current, zone, Color(1, 1, 1, 1.0 - blend))
				_draw_part(first + (current + 1) % 4, zone, Color(1, 1, 1, blend))
			elif phase == 3 and kind in ["poison", "rune", "frost"] and elapsed < 0.26:
				var fade := 0.42 * (1.0 - smoothstep(0.0, 0.26, elapsed))
				var first: int = SPELLS[kind]
				_draw_part(first + 3, zone, Color(1, 1, 1, fade))
			elif warning:
				var rune: int = SPELLS[kind]
				var ring := _region(rune)
				ring.position.y += ring.size.y - 12
				ring.size.y = 12
				draw_texture_rect_region(_art, Rect2(zone.position.x, -10, zone.size.x, 12), ring, Color(1, 1, 1, pulse))
	if warning:
		var half_width := 42.0 if kind in ["block", "crusher", "rune", "poison"] else 27.0
		if kind == "spikes":
			half_width = floor_span * 0.5
		draw_dashed_line(Vector2(-half_width, 1), Vector2(half_width, 1), signal_color, 2.0, 6.0)


func _region(slot: int) -> Rect2:
	var size := Vector2(56, 62)
	if slot < 16:
		size = PART_SIZE[slot]
	elif slot >= 32:
		size = {34: Vector2(22, 13), 35: Vector2(56, 62)}.get(slot, Vector2(62, 54))
	return Rect2(Vector2((slot % 8) * 64, (slot >> 3) * 64), size)


func _draw_part(slot: int, target: Rect2, tint := Color.WHITE) -> void:
	draw_texture_rect_region(_art, target, _region(slot), tint)


func _draw_rail(start: Vector2, finish: Vector2) -> void:
	var distance := start.distance_to(finish)
	var count := maxi(1, ceili(distance / 24.0))
	var width := distance / count
	draw_set_transform(start, (finish - start).angle())
	for i in range(count):
		_draw_part(13, Rect2(i * width, -4, width, 8))
	draw_set_transform(Vector2.ZERO)


func _chain(a: Vector2, b: Vector2) -> void:
	var links := maxi(1, ceili(a.distance_to(b) / 8.0))
	draw_line(a, b, Color("#302831"), 3)
	for i in range(links):
		var pos := a.lerp(b, (i + 0.5) / links)
		_draw_part(12, Rect2(pos - Vector2(3, 4), Vector2(6, 8)))


func _draw_floor_trap(lit: Color, signal_color: Color, warning: bool) -> void:
	var zone := _zone()
	var count := ceili(zone.size.x / 27.0)
	var width := zone.size.x / count
	for i in range(count):
		_draw_part(14, Rect2(zone.position.x + i * width, -4, width, 6), lit)
	if kind in ["hands","roots"]:
		if warning:
			var ring := _region(28)
			ring.position.y += 50
			ring.size.y = 12
			draw_texture_rect_region(_art, Rect2(-27, -11, 54, 13), ring, signal_color)
		if kind == "roots":
			_reveal(35, zone.position.x, zone.size.x, zone.size.y, HAND_HEIGHT)
			return
		for i in HAND_OFFSETS.size():
			var height: float = zone.size.y * HAND_REACH[i]
			_reveal(11, HAND_OFFSETS[i] - 7.0, 14.0, height, HAND_HEIGHT * HAND_REACH[i])
	else:
		for i in range(count):
			_reveal(10, zone.position.x + width * i, width, zone.size.y, SPIKE_HEIGHT)


func _reveal(slot: int, x: float, width: float, height: float, full_height: float) -> void:
	if height < 1.0:
		return
	var crop := _region(slot)
	crop.size.y *= height / full_height
	draw_texture_rect_region(_art, Rect2(x, -height, width, height), crop)


func suspend_for_boss(suspended: bool) -> void:
	set_physics_process(not suspended and not disabled)
	visible = not suspended and not disabled and not concealed
	phase = 0
	elapsed = 0.0
	if _deck != null:
		_deck.set_deferred("disabled", false)
	queue_redraw()
