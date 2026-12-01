extends Node2D
## Cada ciclo emite una advertencia y puede acertar una sola vez.

const RAZOR := preload("res://Assets/world/mechanisms/razor.png")
const WINCH := preload("res://Assets/world/mechanisms/winch.png")
const GUILLOTINE := preload("res://Assets/world/mechanisms/guillotine.png")
const MASONRY := preload("res://Assets/world/cathedral/arena_floor.png")
const OMENS := preload("res://Assets/fx/infernal_invocations.png")
const EMBERS := preload("res://Assets/fx/ember_ribbon.png")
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
}
const INFERNAL := ["flame", "blood", "poison", "rune", "hands"]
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
var spike_strip: Texture2D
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
	if spike_strip != null:
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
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
				var effect := "traps/%s/active" % ("blade" if kind == "guillotine" else kind)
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
			_check_hit(previous)
			if affects_enemies:
				_hit_enemies()
			if kind in ["block","guillotine","crusher"] and previous < float(_settings[1])*0.68 and elapsed >= float(_settings[1])*0.68:
				FX.dust(get_parent(), global_position, 9)
				Sfx.play_at("traps/impact",global_position,2)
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
	Sfx.play_at("traps/%s/warn" % ("blade" if kind == "guillotine" else kind), global_position, 3)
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
		Sfx.play_at("traps/impact", _player.global_position, 2)
		_player.take_damage(damage, global_position, 0, kind not in INFERNAL)
		if floor_knockup > 0.0 and not _player.dead:
			_player.velocity.y = -floor_knockup
		if kind == "hands":
			_player.apply_slow(1.35)


func _arrow(time: float) -> Vector2:
	return Vector2((140.0 - time * 505.0) * (-1.0 if backwards else 1.0), -35.0)


func _radius() -> float:
	return 21.0 if kind == "axe" else 16.0


func _springs_from_floor() -> bool:
	return kind in ["spikes", "hands"]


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
		"spikes", "hands":
			var span := floor_span if kind == "spikes" else 54.0
			var reach := (SPIKE_HEIGHT if kind == "spikes" else HAND_HEIGHT) * _stroke()
			return Rect2(-span * 0.5, -reach, span, reach)
		"poison":
			return Rect2(-52, -52, 104, 50)
		"rune":
			return Rect2(-40, -52, 80, 51)
		_:
			return Rect2(-27, -28, 54, 28)


func _draw() -> void:
	if _settings.is_empty():
		return
	var warning := phase == 1
	var tint := _color.lightened(0.28) if warning else _color
	var active := phase == 2
	var dim := _color.darkened(0.64)
	var trace := Color(tint, (0.45 + 0.26 * sin(elapsed * 25.0)) if warning else 0.34)
	match kind:
		"blade", "axe", "saw":
			var center := _moving_head()
			if travel != Vector2.ZERO:
				draw_line(_rail_center() - travel, _rail_center() + travel, dim, 5)
				if warning:
					draw_line(_rail_center() - travel, _rail_center() + travel, trace, 2)
			elif kind == "saw":
				draw_line(Vector2(-67, -18), Vector2(67, -18), dim, 5)
			else:
				var mount := Vector2(0, -145)
				draw_rect(Rect2(-20, -151, 40, 12), dim)
				draw_circle(mount, 6, tint.darkened(0.35))
				_chain(mount, center)
				draw_texture_rect(WINCH, Rect2(mount-Vector2(10,10),Vector2(20,20)), false)
			_draw_head(center, tint, dim)
		"arrow", "pressure":
			var source := _arrow(0)
			if motif == "launcher":
				draw_line(source + Vector2(0, 5), Vector2(source.x, 0), dim, 5)
				draw_line(Vector2(source.x - 9, -2), Vector2(source.x + 9, -2), dim, 3)
			draw_rect(Rect2(source - Vector2(9, 8), Vector2(18, 16)), dim)
			draw_circle(source, 5, tint)
			if warning:
				draw_line(source, _arrow(0.55), trace, 1)
			if kind == "pressure":
				draw_rect(Rect2(-27, -5, 54, 5), tint.darkened(0.28))
			if active and not _arrow_stopped:
				var tip := _arrow(elapsed)
				draw_line(tip, tip + Vector2(14 if not backwards else -14, 0), tint, 3)
				draw_line(tip, tip + Vector2(5 if not backwards else -5, -4), tint, 1)
		"block", "crusher", "guillotine":
			var stone := _zone()
			if kind == "guillotine" or kind == "block":
				_drop_frame(tint)
				_chain(Vector2(0,-152),Vector2(0,stone.position.y+4))
				if kind == "guillotine":
					draw_texture_rect(GUILLOTINE,stone,false)
					return
			if motif == "branch":
				draw_line(stone.position + Vector2(1, 30), stone.position + Vector2(60, 52), dim, 12)
				draw_line(stone.position + Vector2(14, 35), stone.position + Vector2(34, 16), tint, 6)
			else:
				draw_texture_rect_region(MASONRY,stone,Rect2(38,2,100,96),Color.WHITE.lightened(.15) if warning else Color.WHITE)
			draw_rect(stone.grow(-2), tint.darkened(0.53), false, 1)
			if motif == "column":
				for x in range(10, 57, 9):
					draw_line(stone.position + Vector2(x, 5), stone.position + Vector2(x, 50), tint.darkened(0.17), 2)
			for y in range(11, int(stone.size.y), 12):
				draw_line(stone.position + Vector2(0, y), stone.position + Vector2(stone.size.x, y), Color("#23181c"), 2)
		"collapse":
			var descent := minf(1.0,elapsed*2.2) if active else _stroke()
			for i in 8:
				var dy := descent*descent*(48+i%3*9)
				draw_rect(Rect2(-44+i*11,dy,10,8),tint.darkened(0.28+0.08*(i%2)))
				draw_line(Vector2(-44+i*11,dy+1),Vector2(-35+i*11,dy+1),tint,1)
		"spikes", "hands":
			_draw_floor_trap(tint, dim, trace, warning)
		_:
			draw_line(Vector2(-27, 0), Vector2(27, 0), dim, 3)
			if active:
				var zone := _zone()
				for i in 7:
					var x := zone.position.x + (i + 0.5) * zone.size.x / 7.0
					var height := zone.size.y * (0.65 + 0.28 * sin(i * 4.0 + elapsed * 16.0))
					if kind == "poison":
						draw_texture_rect_region(EMBERS,Rect2(x-15,-height*.65,30,height*.65),Rect2((i+int(elapsed*18))%8*128,0,128,96),Color(tint,0.65))
					elif height > 1.0:
						draw_texture_rect_region(EMBERS,Rect2(x-14,-height,28,height),Rect2((i+int(elapsed*22))%8*128,0,128,96),tint)
			elif kind in ["rune", "flame", "blood", "poison"]:
				var style := int({"poison":2,"flame":2,"rune":3,"blood":1}[kind])
				draw_texture_rect_region(OMENS,Rect2(-31,-12,62,17),Rect2(int(elapsed*12)%4*128,style*128,128,128),trace.lightened(.35))
	if warning:
		var half_width := 42.0 if kind in ["block", "crusher", "rune", "poison"] else 27.0
		if kind == "spikes":
			half_width = floor_span * 0.5
		draw_line(Vector2(-half_width, 1), Vector2(half_width, 1), tint, 2)
		for mark in range(-2, 3):
			var x := half_width * mark / 2.0
			var wobble := sin(mark + elapsed * 31.0)
			draw_line(Vector2(x, -2), Vector2(x + wobble * 3.0, -7), trace, 1.4)


func _drop_frame(tint: Color) -> void:
	var iron := Color("#342c33")
	var edge := tint.darkened(0.50)
	for x in [-37.0, 37.0]:
		draw_texture_rect_region(MASONRY, Rect2(x - 7, -154, 14, 154), Rect2(40, 2, 19, 96), Color(0.76, 0.69, 0.68))
		draw_line(Vector2(x, -151), Vector2(x, -8), edge, 2)
		for y in [-137.0, -95.0, -52.0, -11.0]:
			draw_rect(Rect2(x - 5, y, 10, 4), iron)
			draw_circle(Vector2(x, y + 2), 1.5, edge)
		draw_rect(Rect2(x - 9, -7, 18, 7), iron)
	draw_rect(Rect2(-43, -158, 86, 13), iron)
	draw_line(Vector2(-41, -156), Vector2(41, -156), edge, 2)
	draw_texture_rect(WINCH, Rect2(-11, -163, 22, 22), false)


func _draw_head(center: Vector2, tint: Color, dim: Color) -> void:
	if kind == "saw":
		draw_set_transform(center, rotation_angle)
		draw_texture_rect(RAZOR,Rect2(-18,-18,36,36),false)
		draw_set_transform(Vector2.ZERO)

	else:
		var tangent := (center - Vector2(0, -145)).angle() - PI * 0.5
		var outline := PackedVector2Array([Vector2(-14, -8), Vector2(0, -5), Vector2(14, -8), Vector2(16, 4), Vector2(10, 12), Vector2(0, 15), Vector2(-10, 12), Vector2(-16, 4)])
		var edge := PackedVector2Array()
		var factor := 1.27 if kind == "axe" else 0.93
		for i in outline.size():
			outline[i] = center + (outline[i] * factor).rotated(tangent)
			if i >= 3:
				edge.append(outline[i])
		draw_colored_polygon(outline, tint.darkened(0.38))
		draw_polyline(edge, tint, 2)
	draw_circle(center, 4, dim)


func _chain(a: Vector2,b: Vector2) -> void:
	var links := maxi(1,ceili(a.distance_to(b)/7))
	draw_line(a,b,Color("#312a30"),3)
	for i in links:
		var pos := a.lerp(b,(i+0.5)/links)
		draw_arc(pos,2.7,0.25,5.6,7,Color("#a99a86"),1,true)


func _draw_floor_trap(tint: Color, dim: Color, trace: Color, warning: bool) -> void:
	var zone := _zone()
	draw_rect(Rect2(zone.position.x, -2.0, zone.size.x, 4.0), dim)
	if kind == "hands":
		if warning:
			draw_texture_rect_region(OMENS, Rect2(-27, -11, 54, 14), Rect2(0, 0, 128, 128), trace)
		for i in HAND_OFFSETS.size():
			var height: float = zone.size.y * HAND_REACH[i]
			if height > 1.0:
				_draw_hand(Vector2(HAND_OFFSETS[i], 0), height, tint)
	elif zone.size.y > 1.0:
		if spike_strip != null:
			draw_texture_rect_region(spike_strip, zone, Rect2(Vector2.ZERO, Vector2(floor_span, spike_strip.get_height())))
			return
		for i in 6:
			var x := -22.5 + i * 9.0
			var tip := Vector2(x + (-1 if i % 2 == 0 else 1), zone.position.y)
			var left := Vector2(x - 3, 0)
			var right := Vector2(x + 3, 0)
			draw_colored_polygon(PackedVector2Array([left, tip, right]), tint.darkened(0.23))
			draw_colored_polygon(PackedVector2Array([left, tip, Vector2(x, 0)]), tint.lightened(0.32))


func _draw_hand(origin: Vector2, height: float, tint: Color) -> void:
	var wrist := origin + Vector2(0, -height * 0.62)
	var palm := origin + Vector2(-1, -height * 0.80)
	draw_line(origin, wrist, tint.darkened(0.44), 5)
	draw_line(wrist, palm, tint.darkened(0.25), 6)
	for finger in range(-2, 3):
		var joint := origin + Vector2(finger * 2.4, -height * (0.93 - absf(finger) * 0.024))
		var tip := origin + Vector2(finger * 2.4 + 1, -height * (1.0 - absf(finger) * 0.03))
		draw_line(palm, joint, tint, 1.4)
		draw_line(joint, tip, tint.lightened(0.24), 1.1)


func suspend_for_boss(suspended: bool) -> void:
	set_physics_process(not suspended and not disabled)
	visible = not suspended and not disabled and not concealed
	phase = 0
	elapsed = 0.0
	if _deck != null:
		_deck.set_deferred("disabled", false)
	queue_redraw()
