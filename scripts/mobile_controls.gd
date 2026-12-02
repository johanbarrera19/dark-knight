extends Control

const SCREEN_LAYOUT := preload("res://scripts/screen_layout.gd")
const LAYOUT := preload("res://scripts/mobile_layout.gd")
const KEYS := [
	"jump", "attack", "charge_attack", "skill_one", "dash", "crouch",
	"potion_use", "explore_interact", "pause", "block", "skill_two",
	"skill_three", "recharge_energy", "heal",
]
# Each entry specifies a center measured in from the right/bottom and a radius.
const BUTTONS := [
	Vector3(34, 52, 28), Vector3(108, 72, 40), Vector3(174, 116, 27),
	Vector3(207, 206, 24), Vector3(112, 151, 25), Vector3(256, 39, 19),
	Vector3(240, 116, 24), Vector3(353, 39, 21), Vector3(27, 25, 19),
	Vector3(41, 143, 25), Vector3(152, 213, 24), Vector3(96, 212, 24),
	Vector3(304, 39, 20), Vector3(202, 47, 18),
]
const SKILL_IDS := ["shadow_cut", "steel_dance", "blood_moon", "soul_cut", "reaper_storm", "judgement"]
const POTION_BUTTON := 6
const PAUSE_BUTTON := 8
const HEAL_BUTTON := 13
const STICK_RADIUS := 62.0
const POTION_HOLD_TIME := 0.42
const NO_FINGER := -1
const GOLD := Color("#e9c29b")
const LIGHT := Color(1.30, 1.18, 1.29)
const DARK := Color("#7c6e87")

var hud: CanvasLayer
var fingers := {}
var held := {}
var stick := NO_FINGER
var displacement := 0.0
var _selectors := {}
var _stick_visual := Vector2.ZERO
var _safe := Rect2()
var _unit := 1.0
var _actor: Node
var _application_paused := false
var _focused := true
var _meter_tick := 0.0
var _potion_pointer := NO_FINGER
var _potion_hold := 0.0
var _potion_picker := false
var _potion_icons: Array[AtlasTexture] = []
var _textures: Dictionary = {}
var _slots: Array = []
var _powers: Array[Vector3] = []
var _potion_seconds := 0.0
var _drinkable: Array[bool] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for key in KEYS + SKILL_IDS + ["joystick", "stick_thumb", "plate"]:
		if not GameState.SKILLS.ACTIONS.has(key):
			_textures[key] = LAYOUT.glyph(key, GameState.selected_character == GameState.KNIGHT)
	for id in GameState.POTIONS.ITEMS.size():
		_potion_icons.append(GameState.POTIONS.icon(id))
	GameState.potions_changed.connect(queue_redraw)
	GameState.controller.presentation_changed.connect(_sync_visibility)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	_clear()
	_safe = SCREEN_LAYOUT.safe_rect(get_viewport(), Rect2(Vector2.ZERO, size))
	_unit = LAYOUT.unit(_safe)
	queue_redraw()


func center() -> Vector2:
	return Vector2(_safe.position.x + 87.0 * _unit, _safe.end.y - 83.0 * _unit)


func button_pos(i: int) -> Vector2:
	var at := Vector2(BUTTONS[i].x, BUTTONS[i].y) * _unit
	if i == PAUSE_BUTTON:
		return Vector2(_safe.end.x - at.x, _safe.position.y + (145.0 * _unit if hud.boss_panel.visible else at.y))
	return _safe.end - at


func button_radius(i: int) -> float:
	return (BUTTONS[i].z + 2.0) * _unit


func _input(event: InputEvent) -> void:
	if not visible or not _can_interact():
		return
	if event is InputEventScreenTouch:
		if _pointer_button(event.index, event.position, event.pressed and not event.canceled, event.canceled):
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == stick:
		_move_stick(_local_pointer(event.position))
		_sync()
		get_viewport().set_input_as_handled()


func _can_interact() -> bool:
	return GameState.controller.active_device < 0 and _unit > 0.0 and _focused and not _application_paused and not GameState.transitioning and not GameState.modal_active() and not get_tree().paused and not hud.ended


func _local_pointer(point: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * point


func _choose_potion(pointer: int, id: int) -> void:
	_selectors[pointer] = true
	GameState.select_potion(id)
	_potion_picker = false
	Sfx.play("ui/select")
	queue_redraw()


func _pointer_button(index: int, position_: Vector2, pressed: bool, canceled := false) -> bool:
	var point := _local_pointer(position_)
	if pressed:
		for id in _potion_icons.size():
			if LAYOUT.potion_slot(_safe, id).has_point(point) or (_potion_picker and point.distance_to(_potion_option(id)) < 21.0 * _unit):
				_choose_potion(index, id)
				return true
		if point.distance_to(button_pos(POTION_BUTTON)) < button_radius(POTION_BUTTON):
			if _potion_pointer == NO_FINGER:
				_potion_pointer = index
				_potion_hold = 0.0
				queue_redraw()
			return true
		if stick == NO_FINGER and point.distance_to(center()) < (STICK_RADIUS + 4.0) * _unit:
			stick = index
			_move_stick(point)
		else:
			var action := ""
			for i in KEYS.size():
				if point.distance_to(button_pos(i)) < button_radius(i):
					action = KEYS[i]
					break
			if action.is_empty():
				return false
			fingers[index] = action
	else:
		if _selectors.erase(index):
			return true
		if index == _potion_pointer:
			_potion_pointer = NO_FINGER
			if not canceled and _potion_hold < POTION_HOLD_TIME and point.distance_to(button_pos(POTION_BUTTON)) < button_radius(POTION_BUTTON):
				_send("potion_use", true)
				_send("potion_use", false)
			queue_redraw()
			return true
		if index != stick and not fingers.has(index):
			return false
		fingers.erase(index)
		if index == stick:
			stick = NO_FINGER
			displacement = 0.0
			_stick_visual = Vector2.ZERO
	_sync()
	return true


func _move_stick(point: Vector2) -> void:
	var travel := point - center()
	displacement = clampf(travel.x / (43.0 * _unit), -1.0, 1.0)
	_stick_visual = travel.limit_length(27.0 * _unit)


func _sync() -> void:
	var next := {}
	for action in fingers.values():
		next[action] = true
	if absf(displacement) > 0.15:
		next["move_right" if displacement > 0.0 else "move_left"] = true
	if absf(displacement) > 0.82:
		next["run"] = true
	var previous := held
	held = next
	for action in previous:
		if not next.has(action):
			_send(action, false)
	for action in next:
		if held.has(action) and not previous.has(action):
			_send(action, true)
	queue_redraw()


func _send(action: String, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


func _sync_visibility() -> void:
	var interactive := _can_interact()
	if visible != interactive:
		visible = interactive
		_clear()


func _process(delta: float) -> void:
	_sync_visibility()
	if not visible:
		return
	_meter_tick -= delta
	if _meter_tick <= 0:
		_meter_tick = 0.08
		_refresh_indicators()
	if _potion_pointer != NO_FINGER and not _potion_picker:
		_potion_hold += delta
		if _potion_hold >= POTION_HOLD_TIME:
			_potion_picker = true
			Sfx.play("ui/select")
			queue_redraw()


func _refresh_indicators() -> void:
	if not is_instance_valid(_actor):
		_actor = get_tree().get_first_node_in_group("player")
	var slots := GameState.skill_slots()
	var powers: Array[Vector3] = []
	for id: String in slots:
		powers.append(LAYOUT.power_state(_actor, id))
	var drinkable: Array[bool] = []
	for id in _potion_icons.size():
		drinkable.append(GameState.can_drink(id))
	if _slots != slots or _powers != powers or _drinkable != drinkable or _potion_seconds != GameState.potion_cooldown:
		_slots = slots
		_powers = powers
		_drinkable = drinkable
		_potion_seconds = GameState.potion_cooldown
		queue_redraw()


func _clear() -> void:
	fingers.clear()
	_selectors.clear()
	_potion_pointer = NO_FINGER
	_potion_picker = false
	stick = NO_FINGER
	displacement = 0.0
	_stick_visual = Vector2.ZERO
	_sync()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_application_paused = true
			_clear()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_focused = false
			_clear()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			if what == NOTIFICATION_APPLICATION_RESUMED:
				_application_paused = false
			else:
				_focused = true
			if is_node_ready():
				_layout.call_deferred()
		NOTIFICATION_EXIT_TREE:
			_clear()


func _draw() -> void:
	if _unit <= 0.0 or _textures.is_empty():
		return
	_medallion("joystick", center(), STICK_RADIUS * _unit, Color.WHITE)
	_medallion("stick_thumb", center() + _stick_visual, 25.0 * _unit, LIGHT if stick != NO_FINGER else Color.WHITE)
	for i in KEYS.size():
		var key: String = KEYS[i]
		var at := button_pos(i)
		var radius: float = BUTTONS[i].z * _unit
		var slot := GameState.SKILLS.ACTIONS.find(key)
		var status := _powers[slot] if slot >= 0 and slot < _powers.size() else Vector3.ZERO
		var pressed := held.has(key) or (i == POTION_BUTTON and _potion_pointer != NO_FINGER)
		var tint := LIGHT if pressed else Color.WHITE
		if slot >= 0:
			var id: String = _slots[slot] if slot < _slots.size() else ""
			_medallion(id if not id.is_empty() else "plate", at, radius, tint if status.x > 0.0 else DARK)
			_cooldown(at, radius, status.y, status.z,
				Color("#ff8175") if GameState.selected_character == GameState.KNIGHT else Color("#de9bff"))
		elif i == POTION_BUTTON:
			var id: int = GameState.selected_potion
			var built_in_icon := id == 0
			_medallion("potion_use" if built_in_icon else "plate", at, radius, tint if _can_drink(id) else DARK)
			_draw_potion(at, radius, id, not built_in_icon)
			_cooldown(at, radius, _potion_seconds, GameState.POTIONS.COOLDOWN)
		else:
			if (i == HEAL_BUTTON and not _can_drink(0)) or (key == "recharge_energy" and GameState.hero_energy >= GameState.SKILLS.max_energy):
				tint = DARK
			_medallion(key, at, radius, tint)
		if pressed and tint != DARK and (slot < 0 or status.x > 0.0):
			var rael_power := GameState.selected_character == GameState.KNIGHT and (slot >= 0 or key == "recharge_energy")
			draw_arc(at, radius * 0.86, 0, TAU, 32,
				Color("#ff9687b0") if rael_power else Color("#e3aeffb0"), 1.2 * _unit, true)
	if _potion_picker:
		for id in _potion_icons.size():
			var at := _potion_option(id)
			_medallion("plate", at, 20.0 * _unit, LIGHT if id == GameState.selected_potion else Color.WHITE)
			_draw_potion(at, 20.0 * _unit, id)


func _medallion(key: String, at: Vector2, radius: float, tint: Color) -> void:
	var width := Vector2.ONE * radius
	draw_texture_rect(_textures.get(key, _textures["plate"]), Rect2(at - width, width * 2.0), false, tint)


func _cooldown(at: Vector2, radius: float, remaining: float, maximum: float, color := Color("#de9bff")) -> void:
	if remaining > 0.0 and maximum > 0.0:
		draw_arc(at, radius * 0.84, -PI / 2, -PI / 2 + TAU * clampf(remaining / maximum, 0.0, 1.0),
			32, color, 1.6 * _unit, true)


func _potion_option(id: int) -> Vector2:
	return button_pos(POTION_BUTTON) + Vector2(-(53 + id * 46), 0) * _unit


func _can_drink(id: int) -> bool:
	return id < _drinkable.size() and _drinkable[id]


func _draw_potion(at: Vector2, radius: float, id: int, show_icon := true) -> void:
	var quantity: int = GameState.potions[id]
	if show_icon:
		var icon_radius := Vector2.ONE * radius * 0.70
		draw_texture_rect(_potion_icons[id], Rect2(at - icon_radius, icon_radius * 2.0), false, Color.WHITE if _can_drink(id) else DARK)
	var font := InfernoStyle.reading()
	var number := str(quantity)
	var baseline := at + Vector2(radius * 0.45, radius * 0.55)
	var font_size := maxi(8, roundi(10 * _unit))
	draw_string_outline(font, baseline, number, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color("#140d18"))
	draw_string(font, baseline, number, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, GOLD)
