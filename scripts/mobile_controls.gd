extends Control

const KEYS := ["jump","attack","charge_attack","skill_one","dash","crouch","potion_use","explore_interact","pause","block","skill_two","skill_three","recharge_energy"]
const SCREEN_LAYOUT := preload("res://scripts/screen_layout.gd")
const PAD_SCALE := 1.45
const BUTTON_RADIUS := 20.0
const STICK_RADIUS := 49.0
const POTION_BUTTON := 6
# Columns count inward from the right edge, rows from the bottom.
const SLOTS := [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(2,1),Vector2(1,0),Vector2(2,0),Vector2(3,2),Vector2(3,0),Vector2.ZERO,Vector2(0,2),Vector2(1,2),Vector2(2,2),Vector2(3,1)]
# Separate strokes preserve the guard of the sword, the book spine and the
# interior of the rune when the controls are drawn at phone resolutions.
const GLYPHS := [
	[[0,9,0,-9],[-7,-2,0,-9,7,-2]],
	[[-4,2,6,-8,10,-10,8,-4,-2,5,-4,2],[-7,0,0,7],[-4,4,-9,9]],
	[[-4,1,1,-6,10,-10,7,-1,-1,5,-4,1],[-8,-1,1,8],[-4,4,-9,9]],
	[[4,-10,-6,1,0,1,-4,10,8,-3,2,-3,4,-10]],
	[[-3,-8,9,-2,1,7],[-10,0,0,-2],[-8,5,-3,4]],
	[[-8,8,8,8],[-7,4,-4,-2,1,-1,5,3,2,7],[-5,-7,-3,-9,0,-8,0,-5,-3,-4,-5,-7]],
	[[-4,-9,4,-9,3,-6,3,-2,8,4,6,9,-6,9,-8,4,-3,-2,-3,-6,-4,-9],[-4,4,4,4]],
	[[0,-6,-4,-8,-9,-7,-9,7,-4,6,0,9,4,6,9,7,9,-7,4,-8,0,-6,0,9]],
	[[-5,-8,-5,8], [5,-8,5,8]],
	[[-8,-7,0,-10,8,-7,7,2,0,10,-7,2,-8,-7],[0,-6,0,6]],
	[[0,-10,3,-3,9,0,3,3,0,10,-3,3,-9,0,-3,-3,0,-10],[0,-2,0,2]],
	[[-7,7,-8,2,-3,-4,-3,0,2,-10,2,-3,6,-5,8,1,5,7,0,9,-7,7]],
	[[0,-10,7,-1,5,7,0,10,-5,7,-7,-1,0,-10],[0,5,0,-3],[-3,0,0,-3,3,0]]
]
var fingers := {}
var stick := -1
var displacement := 0.0
var held := {}
var hud: CanvasLayer
var _safe := Rect2()
var _actor: Node
var _suspended := false
var _glyph_points: Array[Array] = []
const SPELL_ART := preload("res://Assets/fx/hero_invocations.png")
const SPELL_ROWS := {"soul_cut":0,"reaper_storm":2,"judgement":3,"shadow_cut":3,"steel_dance":4,"blood_moon":5}
var _meter_tick := 0.0
var _potion_pointer := -1
var _potion_hold := 0.0
var _potion_picker := false
const POTION_HOLD_TIME := 0.42
var _potion_icons: Array[AtlasTexture] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id in GameState.POTIONS.ITEMS.size():
		_potion_icons.append(GameState.POTIONS.icon(id))
	for glyph: Array in GLYPHS:
		var strokes: Array[PackedVector2Array] = []
		for stroke: Array in glyph:
			var points := PackedVector2Array()
			for i in range(0, stroke.size(), 2):
				points.append(Vector2(stroke[i], stroke[i + 1]))
			strokes.append(points)
		_glyph_points.append(strokes)
	GameState.potions_changed.connect(queue_redraw)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	_clear()
	_safe = SCREEN_LAYOUT.safe_rect(get_viewport(), Rect2(Vector2.ZERO, size))
	queue_redraw()


func center() -> Vector2:
	return Vector2(_safe.position.x + 83, _safe.end.y - 80)


func button_pos(i: int) -> Vector2:
	if KEYS[i] == "pause":
		return Vector2(_safe.end.x - 36, _safe.position.y + 35)
	return _safe.end - (Vector2(25, 25) + SLOTS[i] * Vector2(46, 45)) * PAD_SCALE


func _input(event: InputEvent) -> void:
	if not _can_interact():
		return
	if event is InputEventScreenTouch:
		if _pointer_button(event.index, event.position, event.pressed and not event.canceled, event.canceled):
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == stick:
		_move_stick(_local_pointer(event.position))
		_sync()
		get_viewport().set_input_as_handled()


func _can_interact() -> bool:
	return not _suspended and not GameState.transitioning and not GameState.modal_active() and not get_tree().paused and not hud.ended


func _local_pointer(point: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * point


func _pointer_button(index: int, position_: Vector2, pressed: bool, canceled := false) -> bool:
	var point := _local_pointer(position_)
	if pressed:
		if _potion_picker:
			for id in _potion_icons.size():
				if point.distance_to(_potion_option(id)) < BUTTON_RADIUS * PAD_SCALE:
					GameState.select_potion(id)
					_potion_picker = false
					Sfx.play("ui/select")
					queue_redraw()
					return true
			_potion_picker = false
		if point.distance_to(button_pos(POTION_BUTTON)) < BUTTON_RADIUS * PAD_SCALE:
			if _potion_pointer == -1:
				_potion_pointer = index
				_potion_hold = 0.0
			return true
		if stick == -1 and point.distance_to(center()) < STICK_RADIUS * PAD_SCALE:
			stick = index
			_move_stick(point)
		else:
			var nearest := BUTTON_RADIUS * PAD_SCALE
			var action := ""
			for i in KEYS.size():
				var distance := point.distance_to(button_pos(i))
				if distance < nearest:
					nearest = distance
					action = KEYS[i]
			if action.is_empty():
				return false
			fingers[index] = action
	else:
		if index == _potion_pointer:
			_potion_pointer = -1
			if not canceled and _potion_hold < POTION_HOLD_TIME and point.distance_to(button_pos(POTION_BUTTON)) < BUTTON_RADIUS * PAD_SCALE:
				_send("potion_use", true)
				_send("potion_use", false)
			queue_redraw()
			return true
		if index != stick and not fingers.has(index):
			return false
		fingers.erase(index)
		if index == stick:
			stick = -1
			displacement = 0
	_sync()
	return true


func _move_stick(point: Vector2) -> void:
	displacement = clampf((point.x - center().x) / (32.0 * PAD_SCALE),-1,1)


func _sync() -> void:
	var next := {}
	for action in fingers.values():
		next[action] = true
	if absf(displacement) > 0.15:
		next["move_right" if displacement > 0 else "move_left"] = true
	if absf(displacement) > 0.82:
		next["run"] = true
	for action in held:
		if not next.has(action):
			_send(action,false)
	for action in next:
		if not held.has(action):
			_send(action,true)
	held = next
	queue_redraw()

func _send(action: String, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)

func _process(delta: float) -> void:
	var interactive := _can_interact()
	if visible != interactive:
		visible = interactive
		_clear()
	if not interactive:
		return
	_meter_tick -= delta
	if _meter_tick <= 0.0:
		_meter_tick = 0.09
		if not is_instance_valid(_actor):
			_actor = get_tree().get_first_node_in_group("player")
		if is_instance_valid(_actor):
			queue_redraw()
	if _potion_pointer != -1 and not _potion_picker:
		_potion_hold += delta
		if _potion_hold >= POTION_HOLD_TIME:
			_potion_picker = true
			Sfx.play("ui/select")
			queue_redraw()


func _clear() -> void:
	fingers.clear()
	_potion_pointer = -1
	_potion_picker = false
	stick = -1
	displacement = 0
	_sync()

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_suspended = true
			_clear()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_suspended = false
			if is_node_ready():
				_layout.call_deferred()
		NOTIFICATION_EXIT_TREE:
			_clear()


func _draw() -> void:
	var gold := Color("#c5aa7ca8")
	var pad := Vector2.ONE * PAD_SCALE
	draw_set_transform(center(), 0.0, pad)
	draw_circle(Vector2.ZERO,34,Color("#19141ca8"))
	draw_arc(Vector2.ZERO,34,0,TAU,48,gold,1.3,true)
	draw_circle(Vector2(displacement*22,0),14,gold)
	var slots := GameState.skill_slots()
	var catalog := GameState.SKILLS.for_hero(GameState.selected_character)
	for i in KEYS.size():
		draw_set_transform(button_pos(i), 0.0, pad)
		var p := Vector2.ZERO
		draw_circle(p,17,Color("#856861c8") if held.has(KEYS[i]) else Color("#221b26aa"))
		draw_arc(p,17,0,TAU,32,gold,1,true)
		if KEYS[i] == "potion_use":
			_draw_potion(p, GameState.selected_potion, true)
			continue
		var slot := GameState.SKILLS.ACTIONS.find(KEYS[i])
		if slot >= 0:
			var id: String = slots[slot]
			if SPELL_ROWS.has(id) and is_instance_valid(_actor):
				var skill: Dictionary = catalog[id]
				var remaining := float(_actor.skill_energy.cooldowns.get(id,0))
				var ready: bool = _actor.skill_energy.energy >= skill.energy
				draw_texture_rect_region(SPELL_ART,Rect2(p-Vector2(16,14),Vector2(32,28)),Rect2(192,SPELL_ROWS[id]*80,96,80),Color.WHITE if ready else Color(0.52,0.48,0.55))
				if remaining > 0:
					draw_arc(p,14,-PI/2,-PI/2+TAU*remaining/float(skill.cooldown),28,Color.CORAL,2,true)
				if not ready:
					draw_line(p+Vector2(-7,12),p+Vector2(7,12),Color.INDIAN_RED,2)
				continue
		for points: PackedVector2Array in _glyph_points[i]:
			draw_polyline(points, Color("#eee1bfdb"), 1.8, true)

	if _potion_picker:
		for id in _potion_icons.size():
			draw_set_transform(_potion_option(id), 0.0, pad)
			draw_circle(Vector2.ZERO, 18, Color("#231624f0"))
			draw_arc(Vector2.ZERO, 18, 0, TAU, 28, gold, 1.5, true)
			_draw_potion(Vector2.ZERO, id, false)


func _potion_option(id: int) -> Vector2:
	return button_pos(POTION_BUTTON) + Vector2((id - 1) * 46, -45) * PAD_SCALE


func _draw_potion(at: Vector2, id: int, primary: bool) -> void:
	var qty: int = GameState.potions[id]
	var tint := Color.WHITE if qty > 0 else Color("#9e979b80")
	draw_texture_rect(_potion_icons[id], Rect2(at - Vector2(13,14), Vector2(26,26)), false, tint)
	draw_string(ThemeDB.fallback_font, at + Vector2(6, 14), str(qty), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, tint)
	if primary and GameState.potion_cooldown > 0:
		draw_arc(at, 16, -PI/2, -PI/2+TAU*GameState.potion_cooldown/GameState.POTIONS.COOLDOWN, 24, Color("#d4a176"), 2, true)
