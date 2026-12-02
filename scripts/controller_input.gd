extends Node
## Persists controller preferences and installs bindings in the shared Input Map.

signal presentation_changed
signal controller_disconnected(device: int)

const SAVE_PATH := "user://controller.cfg"
const TRIGGER := 256
const DEFAULT_DEADZONE := 0.22
const DEFAULT_BINDINGS := {
	"jump": JOY_BUTTON_A, "attack": JOY_BUTTON_X, "charge_attack": JOY_BUTTON_Y,
	"dash": JOY_BUTTON_B, "block": JOY_BUTTON_LEFT_SHOULDER,
	"skill_one": JOY_BUTTON_RIGHT_SHOULDER,
	"skill_two": TRIGGER + JOY_AXIS_TRIGGER_LEFT, "skill_three": TRIGGER + JOY_AXIS_TRIGGER_RIGHT,
	"recharge_energy": JOY_BUTTON_DPAD_UP, "crouch": JOY_BUTTON_DPAD_DOWN,
	"heal": JOY_BUTTON_DPAD_LEFT, "potion_energy": JOY_BUTTON_DPAD_RIGHT,
	"potion_ward": JOY_BUTTON_LEFT_STICK, "explore_interact": JOY_BUTTON_RIGHT_STICK,
	"pause": JOY_BUTTON_START, "inventory": JOY_BUTTON_BACK,
}
const ACTION_NAMES := [
	"Saltar", "Ataque básico", "Ataque potenciado", "Esquivar", "Defenderse",
	"Habilidad especial 1", "Habilidad especial 2", "Habilidad especial 3",
	"Recargar energía", "Agacharse", "Poción de vida", "Poción de energía",
	"Poción de protección", "Interactuar", "Pausar", "Inventario",
]
const UI_DIRECTIONS := {
	"ui_left": [JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0],
	"ui_right": [JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0],
	"ui_up": [JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1.0],
	"ui_down": [JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1.0],
}
const BUTTON_NAMES := {
	JOY_BUTTON_A: ["A", "×"], JOY_BUTTON_B: ["B", "○"],
	JOY_BUTTON_X: ["X", "□"], JOY_BUTTON_Y: ["Y", "△"],
	JOY_BUTTON_LEFT_SHOULDER: ["LB", "L1"], JOY_BUTTON_RIGHT_SHOULDER: ["RB", "R1"],
	JOY_BUTTON_LEFT_STICK: ["L3", "L3"], JOY_BUTTON_RIGHT_STICK: ["R3", "R3"],
	JOY_BUTTON_START: ["Start", "Options"], JOY_BUTTON_BACK: ["Select", "Share"],
	JOY_BUTTON_DPAD_UP: ["↑", "↑"], JOY_BUTTON_DPAD_DOWN: ["↓", "↓"],
	JOY_BUTTON_DPAD_LEFT: ["←", "←"], JOY_BUTTON_DPAD_RIGHT: ["→", "→"],
	TRIGGER + JOY_AXIS_TRIGGER_LEFT: ["LT", "L2"], TRIGGER + JOY_AXIS_TRIGGER_RIGHT: ["RT", "R2"],
}

var bindings := DEFAULT_BINDINGS.duplicate()
var sensitivity := 1.0
var deadzone := DEFAULT_DEADZONE
var vibration := true
var active_device := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		sensitivity = clampf(float(cfg.get_value("controller", "sensitivity", 1.0)), 0.5, 2.0)
		deadzone = clampf(float(cfg.get_value("controller", "deadzone", DEFAULT_DEADZONE)), 0.08, 0.45)
		vibration = bool(cfg.get_value("controller", "vibration", true))
		for action in bindings:
			var code := int(cfg.get_value("bindings", action, bindings[action]))
			if _valid_binding(code):
				bindings[action] = code
	_apply_bindings()
	_add_button("ui_accept", JOY_BUTTON_A)
	_add_button("ui_cancel", JOY_BUTTON_B)
	for action in UI_DIRECTIONS:
		var direction: Array = UI_DIRECTIONS[action]
		_add_button(action, direction[0])
		_add_axis(action, direction[1], direction[2])
	Input.joy_connection_changed.connect(_connection_changed)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		_activate_device(event.device)
	elif event is InputEventJoypadMotion and absf(event.axis_value) >= maxf(deadzone + 0.08, 0.32):
		_activate_device(event.device)
	elif (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed():
		_activate_device(-1)


func _activate_device(device: int) -> void:
	if active_device != device:
		active_device = device
		presentation_changed.emit()


func _connection_changed(device: int, connected: bool) -> void:
	if not connected:
		controller_disconnected.emit(device)
		if active_device == device:
			_activate_device(-1)
			return
	presentation_changed.emit()


func movement() -> float:
	var axis := Input.get_axis("move_left", "move_right")
	return signf(axis) * pow(absf(axis), 1.0 / sensitivity)


func running(axis: float) -> bool:
	return Input.is_action_pressed("run") or (active_device >= 0 and absf(axis) >= 0.88)


func rumble(strength: float, duration: float) -> void:
	if vibration and active_device >= 0 and Input.has_joy_vibration(active_device):
		Input.start_joy_vibration(active_device, strength, strength * 0.55, duration)


func action_pressed(event: InputEvent, action: String) -> bool:
	if event is InputEventJoypadMotion:
		return Input.is_action_just_pressed_by_event(action, event)
	return event.is_action_pressed(action)


func release_gameplay_actions(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		for action in bindings:
			if event.is_action_pressed(action):
				Input.action_release(action)


func display_device() -> int:
	if active_device >= 0:
		return active_device
	var connected := Input.get_connected_joypads()
	return connected.front() if not connected.is_empty() else -1


func hint(action: String) -> String:
	return button_name(int(bindings.get(action, -1)))


func button_name(code: int) -> String:
	var device := display_device()
	var model := Input.get_joy_name(device).to_lower() if device >= 0 else ""
	var sony := ("playstation" in model or "dualsense" in model or "dualshock" in model
		or "ps4" in model or "ps5" in model or "ps3" in model or model == "wireless controller")
	var names: Array = BUTTON_NAMES.get(code, ["Botón %d" % (code + 1), "Botón %d" % (code + 1)])
	return names[int(sony)]


func capture_code(event: InputEvent) -> int:
	if event is InputEventJoypadButton and event.pressed:
		return event.button_index
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and event.axis_value > 0.6:
		return TRIGGER + event.axis
	return -1


func bind_button(action: String, code: int) -> void:
	if not bindings.has(action) or not _valid_binding(code) or bindings[action] == code:
		return
	var previous: int = bindings[action]
	for other in bindings:
		if bindings[other] == code:
			bindings[other] = previous
			break
	bindings[action] = code
	_apply_bindings()
	save_preferences()


func set_deadzone(value: float) -> void:
	deadzone = value
	for action in ["move_left", "move_right"]:
		InputMap.action_set_deadzone(action, deadzone)
	save_preferences()


func reset_preferences() -> void:
	bindings = DEFAULT_BINDINGS.duplicate()
	sensitivity = 1.0
	deadzone = DEFAULT_DEADZONE
	vibration = true
	_apply_bindings()
	save_preferences()


func save_preferences() -> void:
	if not vibration and active_device >= 0:
		Input.stop_joy_vibration(active_device)
	var cfg := ConfigFile.new()
	cfg.set_value("controller", "sensitivity", sensitivity)
	cfg.set_value("controller", "deadzone", deadzone)
	cfg.set_value("controller", "vibration", vibration)
	for action in bindings:
		cfg.set_value("bindings", action, bindings[action])
	if cfg.save(SAVE_PATH) != OK:
		push_warning("No se pudieron guardar los controles.")
	presentation_changed.emit()


func _valid_binding(code: int) -> bool:
	return (code >= 0 and code < JOY_BUTTON_MAX) or code in [
		TRIGGER + JOY_AXIS_TRIGGER_LEFT, TRIGGER + JOY_AXIS_TRIGGER_RIGHT,
	]


func _apply_bindings() -> void:
	for action in bindings:
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				InputMap.action_erase_event(action, event)
		var code: int = bindings[action]
		if code >= TRIGGER:
			_add_axis(action, code - TRIGGER, 1.0)
		else:
			_add_button(action, code)
	_add_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	for action in ["move_left", "move_right"]:
		InputMap.action_set_deadzone(action, deadzone)


func _add_button(action: String, index: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.device = -1
	event.button_index = index
	InputMap.action_add_event(action, event)


func _add_axis(action: String, axis: JoyAxis, direction: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = -1
	event.axis = axis
	event.axis_value = direction
	InputMap.action_add_event(action, event)
