extends Node
## Estado global de la partida, armas, progreso y ajustes.

signal health_changed(current: float, maximum: float)
signal weapon_changed(index: int)
signal boss_visibility(visible: bool, boss_name: String)
signal boss_health_changed(current: float, maximum: float)
signal boss_energy_changed(current: float, maximum: float)
signal boss_phase_changed(phase: int, pattern: String, miniboss: bool)
signal player_died
signal game_won
signal shake_requested(strength: float)
signal settings_changed
signal level_started(index: int)
signal souls_changed(balance: int)
signal souls_lost(amount: int)
signal potions_changed
signal weapon_progress_changed(index: int)

const CONTROLLER_INPUT := preload("res://scripts/controller_input.gd")
const POTIONS := preload("res://scripts/potion_data.gd")
const MAX_HEALTH := 100.0
const SAVE_PATH := "user://dark_knight.cfg"
const MENU_SCENE := "res://Scenes/UI/MainMenu.tscn"
const MAX_CHECKPOINT_SECTION := 2
const LEVEL_SCENES := [
	"res://Scenes/Levels/Level1.tscn",
	"res://Scenes/Levels/Level2.tscn",
	"res://Scenes/Levels/Level3.tscn",
	"res://Scenes/Levels/Level4.tscn",
	"res://Scenes/Levels/Level5.tscn",
	"res://Scenes/Levels/Level6.tscn",
	"res://Scenes/Levels/Level7.tscn",
	"res://Scenes/Levels/Level8.tscn",
	"res://Scenes/Levels/Level9.tscn",
]

const WEAPON_DATA := preload("res://scripts/weapon_data.gd")
const CINEMATIC := "res://scripts/inferno_cinematic.gd"
const INFERNO_MAP := "res://scripts/inferno_map.gd"
const WEAPONS := WEAPON_DATA.WEAPONS
const KNIGHT := "knight"
const KAEL := "kael"

var selected_character := KAEL
var _katana: Dictionary = WEAPONS[0].merged({
	"name": "KATANA",
	"icon": "res://Assets/kael/katana.png",
	"windup": 0.12,
	"active": 0.10,
	"recovery": 0.16,
	"slash_fx": false,
	"combo_window": 0.29,
	"sequence": [
		[1.0, 1.0, 1.0, 1.0, 1.0, 1.0],
		[0.70, 0.9, 0.70, 1.07, 0.91, 1.24],
		[0.70, 0.9, 0.67, 1.12, 1.0, 0.95],
		[1.54, 1.15, 1.30, 1.28, 1.18, 1.05],
	],
}, true)
var health := MAX_HEALTH
var health_upgrades: Dictionary = {}
var potions := PackedInt64Array([0, 0, 0])
var selected_potion := 0
var potion_cooldown := 0.0
var potion_ward := 0.0
var hero_energy := 100.0
var weapon_index := 0
var level_index := 0
var zone_id := ""
var max_level_reached := 0
var kills := 0
var souls := 0
var rest_souls := 0
var level_entry_souls := 0
var rest_soul_sources: Dictionary = {}
var checkpoint_section := -1
var checkpoint_position := Vector2.ZERO
var checkpoint_flags: Dictionary = {}
var _keepsakes: Dictionary = {}
var embers := 0
var relics: Dictionary = {}
var exploration_flags: Dictionary = {}
var ECONOMY := preload("res://Assets/progression.tres")
var SKILLS := preload("res://Assets/skills.tres")
const SWORD_ID := "knight:sword"
const KATANA_ID := "kael:katana"

var armor_rank := 0
var guard_rank := 0
var weapon_upgrades: Dictionary = {}
var skill_upgrades: Dictionary = {}
var skill_loadouts: Dictionary = {}
# The first completed run of each circle fixes its exit and the next entry.
var _circle_entries: Dictionary = {}
var _circle_clears: Dictionary = {}
var _rest_progress: Dictionary = {}
var sanctuary := ""
var retry_at_sanctuary := false
var deaths := 0
var game_time := 0.0
var attempt_time := 0.0
var attempt_kills := 0
var run_active := false

var sfx_volume := 0.8
var music_volume := 0.55
var master_volume := 1.0
var ambience_volume := 0.72
var ui_volume := 0.68
var audio_muted := false
var screen_shake := true
var blood_enabled := true
var handheld := OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
enum Encounter { TRAIL, CHECKPOINT, DEFEATED }
var boss_portrait_id := ""
var boss_is_final := false
var encounter := Encounter.TRAIL
var _starting_visit := false
var fullscreen := false

var has_save := false
var transitioning := false

var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _hitstop_active := false
var _seen_circles := 0
var _completed_circles := 0
var _cinematic: CanvasLayer
var _map: CanvasLayer
var _settings_timer: Timer
var controller := CONTROLLER_INPUT.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	add_child(controller)
	_create_fade()
	load_all()
	_apply_window_mode()
	_settings_timer = Timer.new()
	_settings_timer.one_shot = true
	_settings_timer.wait_time = 0.28
	_settings_timer.timeout.connect(save_settings)
	add_child(_settings_timer)
	game_won.connect(_record_victory)


func _process(delta: float) -> void:
	if run_active and not transitioning and not get_tree().paused:
		game_time += delta
		if health > 0.0:
			attempt_time += delta
		potion_cooldown = maxf(0.0, potion_cooldown - delta)
		potion_ward = maxf(0.0, potion_ward - delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or (what == NOTIFICATION_APPLICATION_PAUSED and OS.has_feature("android")):
		if run_active and (what == NOTIFICATION_WM_CLOSE_REQUEST or not transitioning):
			save_game()
		elif is_instance_valid(_settings_timer) and not _settings_timer.is_stopped():
			save_settings()


func _setup_input() -> void:
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("jump", [KEY_SPACE, KEY_W, KEY_UP])
	_add_action("attack", [KEY_J, KEY_X])
	_add_action("charge_attack", [KEY_L, KEY_V])
	_add_action("block", [KEY_K, KEY_C])
	_add_action("run", [KEY_SHIFT])
	_add_action("crouch", [KEY_S, KEY_DOWN])
	_add_action("dash", [KEY_R])
	_add_action("heal", [KEY_H])
	_add_action("potion_energy", [])
	_add_action("potion_ward", [])
	_add_action("inventory", [])
	_add_action("potion_next", [KEY_U])
	_add_action("potion_use", [KEY_I])
	_add_action("recharge_energy", [KEY_G])
	_add_action("pause", [KEY_ESCAPE])
	_add_action("explore_interact", [KEY_F])
	for slot in SKILLS.ACTIONS.size():
		_add_action(SKILLS.ACTIONS[slot], [[KEY_Z, KEY_B, KEY_N][slot]])
	if not OS.has_feature("android"):
		_add_mouse_action("attack", MOUSE_BUTTON_LEFT)
	_add_mouse_action("charge_attack", MOUSE_BUTTON_MIDDLE)
	_add_mouse_action("block", MOUSE_BUTTON_RIGHT)


func _add_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var exists := false
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey and ev.physical_keycode == key:
				exists = true
				break
		if not exists:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)


func _add_mouse_action(action: String, button: int) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventMouseButton and ev.button_index == button:
			return
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _create_fade() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 128
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)


# ---------------------------------------------------------------- progress
func new_game(character: String = KAEL) -> void:
	if transitioning:
		return
	transitioning = true
	retry_at_sanctuary = false
	run_active = false
	selected_character = KAEL if character == KAEL else KNIGHT
	encounter = Encounter.TRAIL
	max_level_reached = 0
	level_index = 0
	zone_id = ""
	_seen_circles = 0
	_completed_circles = 0
	kills = 0
	health_upgrades.clear()
	souls = 0
	rest_souls = 0
	level_entry_souls = 0
	rest_soul_sources.clear()
	checkpoint_section = -1
	checkpoint_position = Vector2.ZERO
	checkpoint_flags.clear()
	_reset_potions()
	_keepsakes.clear()
	embers = 0
	relics.clear()
	exploration_flags.clear()
	weapon_upgrades.clear()
	skill_upgrades.clear()
	skill_loadouts.clear()
	_circle_entries.clear()
	_circle_clears.clear()
	_rest_progress.clear()
	armor_rank = 0
	guard_rank = 0
	sanctuary = ""
	deaths = 0
	game_time = 0.0
	weapon_index = 0
	health = max_health()
	hero_energy = SKILLS.max_energy
	has_save = true
	save_game()
	weapon_changed.emit(weapon_index)
	Sfx.play_prologue()
	await _present(InfernoStory.OPENING[selected_character], 0, "PRÓLOGO", 5.8)
	await _load_level(0)


func continue_game() -> void:
	if not has_save or transitioning:
		return
	if health <= 0.0:
		_prepare_retry(encounter == Encounter.CHECKPOINT)
	await goto_level(level_index)


func play_circle(idx: int) -> void:
	if transitioning or idx < 0 or idx > max_level_reached or idx >= LEVEL_SCENES.size():
		return
	_starting_visit = true
	retry_at_sanctuary = false
	await goto_level(idx)


func begin_level(idx: int) -> void:
	attempt_time = 0.0
	attempt_kills = 0
	hide_boss()
	if idx != level_index or _starting_visit:
		_begin_circle_progress(idx)
		var prefix := "%d:" % idx
		for id in exploration_flags.keys():
			if String(id).begins_with(prefix):
				exploration_flags.erase(id)
		if _starting_visit:
			souls = 0
			potion_cooldown = 0.0
			potion_ward = 0.0
			health = max_health()
			hero_energy = SKILLS.max_energy
		encounter = Encounter.TRAIL
		sanctuary = ""
		rest_souls = 0
		rest_soul_sources.clear()
		checkpoint_section = -1
		checkpoint_position = Vector2.ZERO
		checkpoint_flags.clear()
		level_entry_souls = souls
		_starting_visit = false
		zone_id = ""
	level_index = clampi(idx, 0, LEVEL_SCENES.size() - 1)
	if not sanctuary.is_empty() and not sanctuary.begins_with("%d:" % level_index):
		sanctuary = ""
		rest_souls = 0
		rest_soul_sources.clear()
		checkpoint_section = -1
		checkpoint_position = Vector2.ZERO
		checkpoint_flags.clear()
	max_level_reached = maxi(max_level_reached, level_index)
	run_active = true
	save_game()
	health_changed.emit(health, max_health())
	level_started.emit(level_index)
	souls_changed.emit(souls)


func goto_level(idx: int) -> void:
	if transitioning or idx < 0 or idx >= LEVEL_SCENES.size():
		return
	transitioning = true
	await _load_level(idx)


func advance_level(idx: int) -> void:
	if encounter != Encounter.DEFEATED or transitioning or idx != level_index + 1 or idx >= LEVEL_SCENES.size():
		return
	sanctuary = ""
	rest_souls = 0
	rest_soul_sources.clear()
	checkpoint_section = -1
	checkpoint_position = Vector2.ZERO
	checkpoint_flags.clear()
	await goto_level(idx)


func _load_level(idx: int) -> void:
	get_tree().paused = true
	Engine.time_scale = 1.0
	var path: String = LEVEL_SCENES[idx]
	var previous := get_tree().current_scene
	var release_before_load := handheld and is_instance_valid(previous) and previous.scene_file_path in LEVEL_SCENES
	await fade_to(1.0, 0.28)
	if release_before_load:
		# Release the previous level's atlases before Android allocates the next
		# scene. The transition overlay persists independently of either level.
		get_tree().unload_current_scene()
		await get_tree().process_frame
	# Resolve GDScript and dynamic dependencies on the main thread behind
	# the fade so a stalled worker cannot leave the game paused indefinitely.
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		_starting_visit = false
		push_error("No se pudo cargar el nivel %d (error %d)" % [idx, err])
		if release_before_load:
			run_active = false
			if get_tree().change_scene_to_file(MENU_SCENE) == OK:
				await get_tree().scene_changed
		await fade_to(0.0, 0.35)
		get_tree().paused = false
		transitioning = false
		return
	await get_tree().scene_changed
	await fade_to(0.0, 0.35)
	if not has_seen_circle(idx):
		await _present([InfernoStory.entry(idx)], idx, "", 3.5)
		_seen_circles |= 1 << idx
		save_game()
	get_tree().paused = false
	transitioning = false


func restart_level(in_boss := false) -> void:
	if transitioning:
		return
	_prepare_retry(in_boss)
	await goto_level(level_index)


func _prepare_retry(in_boss := false) -> void:
	retry_at_sanctuary = not in_boss
	if not in_boss:
		for flag in exploration_flags.keys():
			if _checkpoint_flag(str(flag)) and not checkpoint_flags.has(flag):
				exploration_flags.erase(flag)
		for flag in checkpoint_flags.keys():
			exploration_flags[flag] = true
	souls = 0 if in_boss else (rest_souls if checkpoint_section >= 0 or not sanctuary.is_empty() else level_entry_souls)
	potion_cooldown = 0.0
	potion_ward = 0.0
	if not _rest_progress.is_empty():
		_apply_progress(_rest_progress)
	deaths += 1
	zone_id = ""
	health = max_health()
	save_game()
	souls_changed.emit(souls)
	potions_changed.emit()


func go_to_menu() -> void:
	if transitioning:
		return
	if run_active:
		save_game()
	get_tree().paused = false
	Engine.time_scale = 1.0
	run_active = false
	transitioning = true
	await fade_to(1.0, 0.28)
	get_tree().change_scene_to_file(MENU_SCENE)
	await get_tree().process_frame
	await get_tree().process_frame
	await fade_to(0.0, 0.35)
	transitioning = false


func fade_to(target_alpha: float, duration: float) -> void:
	if _fade_rect == null:
		return
	var tween := create_tween().set_ignore_time_scale()
	tween.tween_property(_fade_rect, "color", Color(0, 0, 0, target_alpha), duration)
	await tween.finished


func has_seen_circle(index: int) -> bool:
	return (_seen_circles & (1 << index)) != 0


func is_descent_complete() -> bool:
	return (_completed_circles & (1 << (LEVEL_SCENES.size() - 1))) != 0


func circle_status(index: int) -> String:
	if index >= LEVEL_SCENES.size():
		return "En desarrollo"
	if (_completed_circles & (1 << index)) != 0:
		return "Completado"
	if has_save and index == level_index:
		return "Actual"
	return "Disponible" if index <= max_level_reached else "Bloqueado"


func modal_active() -> bool:
	return is_instance_valid(_cinematic) or is_instance_valid(_map)


func open_map(selectable := false) -> int:
	if transitioning or modal_active():
		return -1
	_map = load(INFERNO_MAP).new()
	_map.selectable = selectable
	Sfx.score.map_open = true
	add_child(_map)
	await _map.closed
	Sfx.score.map_open = false
	var selected: int = _map.selected_index
	_map = null
	return selected


func present_epilogue() -> void:
	if not is_descent_complete() or modal_active():
		return
	Sfx.play_prologue()
	await _present(InfernoStory.ending(selected_character), level_index, "", 8.1)
	Sfx.stop_music()


func _present(pages: Array, index: int, caption: String, hold: float) -> void:
	var previously_paused := get_tree().paused
	get_tree().paused = true
	_cinematic = load(CINEMATIC).new()
	var theme: String = LevelData.get_level(index).theme
	var backdrop: Texture2D = load("res://Assets/world/%s/panorama.png" % theme)
	_cinematic.setup(pages, backdrop, caption, hold)
	add_child(_cinematic)
	await _cinematic.finished
	_cinematic = null
	get_tree().paused = previously_paused


func _record_victory() -> void:
	if level_index != LEVEL_SCENES.size() - 1:
		return
	_completed_circles |= 1 << level_index
	run_active = false
	save_game()


# ---------------------------------------------------------------- combat
func apply_damage(amount: float, ward_applies := true) -> void:
	var was_alive := health > 0.0
	if ward_applies and potion_ward > 0.0:
		amount *= 0.75
	health = clampf(health - amount, 0.0, max_health())
	if was_alive and health <= 0:
		var lost := souls
		var scene := get_tree().current_scene
		var boss_fight: bool = is_instance_valid(scene) and scene.get("_arena_started") == true
		if not boss_fight:
			lost = maxi(0, souls - (rest_souls if checkpoint_section >= 0 or sanctuary.begins_with("%d:" % level_index) else level_entry_souls))
		souls = 0
		potion_cooldown = 0.0
		potion_ward = 0.0
		save_game()
		potions_changed.emit()
		souls_changed.emit(souls)
		if lost > 0:
			souls_lost.emit(lost)
	health_changed.emit(health, max_health())


func heal(amount: float) -> bool:
	if health >= max_health():
		return false
	health = clampf(health + amount, 0.0, max_health())
	health_changed.emit(health, max_health())
	return true


func add_kill(count_in_history := true) -> void:
	if count_in_history:
		kills += 1
	if health > 0.0:
		attempt_kills += 1


func defeat_guardian(reward_key: String, reward: int) -> bool:
	if encounter != Encounter.CHECKPOINT or not exploration_flags.has("%d:route:arena_access" % level_index):
		return false
	var previous_unlock := max_level_reached
	var previous_completion := _completed_circles
	var previous_encounter := encounter
	encounter = Encounter.DEFEATED
	_completed_circles |= 1 << level_index
	max_level_reached = maxi(max_level_reached, mini(level_index + 1, LEVEL_SCENES.size() - 1))
	var clear_key := _progress_key(level_index)
	var next_key := _progress_key(level_index + 1)
	var first_clear := not _circle_clears.has(clear_key)
	var had_next_entry := _circle_entries.has(next_key)
	var previous_entry: Dictionary = _circle_entries.get(next_key, {})
	var recorded_entry := false
	if first_clear:
		var earned := _capture_progress()
		_circle_clears[clear_key] = earned
		if level_index + 1 < ECONOMY.EQUIPMENT_RANKS.size() and not _circle_clears.has(next_key):
			if had_next_entry:
				# Technique training keeps its existing inheritance rule. The
				# equipment that this hero entered the next circle with is fixed.
				var next_entry := previous_entry.duplicate(true)
				next_entry["skills"] = earned["skills"].duplicate(true)
				_circle_entries[next_key] = next_entry
			else:
				_circle_entries[next_key] = earned.duplicate(true)
			recorded_entry = true
	if claim_discovery(reward_key, reward):
		if max_level_reached > previous_unlock:
			Sfx.play("ui/unlock")
		return true
	if first_clear:
		_circle_clears.erase(clear_key)
	if recorded_entry:
		if had_next_entry:
			_circle_entries[next_key] = previous_entry
		else:
			_circle_entries.erase(next_key)
	max_level_reached = previous_unlock
	_completed_circles = previous_completion
	encounter = previous_encounter
	return false


func claim_discovery(id: String, reward := 0, item := "") -> bool:
	if id.is_empty() or reward < 0 or (reward > 0 and health <= 0.0) or exploration_flags.has(id):
		return false
	exploration_flags[id] = true
	souls += reward
	var new_item := not item.is_empty() and not _keepsakes.has(id)
	if new_item:
		_keepsakes[id] = true
		if item == "ember":
			embers += 1
		else:
			relics[id] = item
	if not save_game():
		exploration_flags.erase(id)
		souls -= reward
		if new_item:
			_keepsakes.erase(id)
			if item == "ember":
				embers -= 1
			else:
				relics.erase(id)
		return false
	souls_changed.emit(souls)
	return true


func select_potion(id: int) -> void:
	selected_potion = posmod(id, POTIONS.ITEMS.size())
	potions_changed.emit()


func _reset_potions() -> void:
	potions.fill(0)
	selected_potion = 0
	potion_cooldown = 0
	potion_ward = 0
	potions_changed.emit()


func purchase_potion(id: int) -> bool:
	if id < 0 or id >= POTIONS.ITEMS.size() or health <= 0:
		return false
	var item: Dictionary = POTIONS.ITEMS[id]
	if souls < item.price:
		return false
	souls -= item.price
	potions[id] += 1
	var prior_rest_souls := rest_souls
	var prior_entry_souls := level_entry_souls
	_spend_rest_souls(item.price)
	if not save_game():
		souls += item.price
		potions[id] -= 1
		rest_souls = prior_rest_souls
		level_entry_souls = prior_entry_souls
		return false
	souls_changed.emit(souls)
	potions_changed.emit()
	return true


func can_drink(id: int) -> bool:
	if id < 0 or id >= POTIONS.ITEMS.size() or health <= 0 or potions[id] == 0 or potion_cooldown > 0.0:
		return false
	match id:
		0: return health < max_health()
		1: return hero_energy < SKILLS.max_energy
		2: return potion_ward <= 0.0
	return false


func drink_potion(id: int) -> bool:
	if not can_drink(id):
		return false
	var previous_health := health
	var previous_energy := hero_energy
	var previous_ward := potion_ward
	potions[id] -= 1
	potion_cooldown = POTIONS.COOLDOWN
	match id:
		0: health = minf(max_health(), health + max_health() * 0.35)
		1: hero_energy = minf(SKILLS.max_energy, hero_energy + SKILLS.max_energy * 0.5)
		2: potion_ward = POTIONS.WARD_TIME
	if not save_game():
		potions[id] += 1
		potion_cooldown = 0.0
		health = previous_health
		hero_energy = previous_energy
		potion_ward = previous_ward
		return false
	health_changed.emit(health, max_health())
	potions_changed.emit()
	return true


func _spend_rest_souls(amount: int) -> void:
	# Purchases must never restore the portion of the checkpoint wallet spent
	# on a permanent upgrade or a consumable, even after later soul pickups.
	if checkpoint_section >= 0 or not sanctuary.is_empty():
		rest_souls = maxi(0, rest_souls - amount)
	else:
		level_entry_souls = maxi(0, level_entry_souls - amount)


func _checkpoint_flag(key: String) -> bool:
	var prefix := "%d:" % level_index
	return key.begins_with(prefix) and (key.contains(":route:") or key.contains(":enemy:") or key.contains(":zone:"))


func activate_checkpoint(id: String, section: int, at: Vector2) -> bool:
	if section < -1 or section > MAX_CHECKPOINT_SECTION or (section < checkpoint_section and checkpoint_section >= 0):
		return false
	var previous := [sanctuary, rest_souls, checkpoint_section, checkpoint_position, checkpoint_flags.duplicate(), rest_soul_sources.duplicate()]
	var previous_progress := _rest_progress
	_rest_progress = _capture_progress()
	var activated := id.is_empty() or exploration_flags.has(id)
	sanctuary = id
	if not id.is_empty():
		exploration_flags[id] = true
	rest_souls = souls
	checkpoint_section = section
	checkpoint_position = at
	checkpoint_flags.clear()
	rest_soul_sources.clear()
	for flag in exploration_flags.keys():
		var key := str(flag)
		if _checkpoint_flag(key):
			checkpoint_flags[key] = true
		if key.begins_with("%d:" % level_index) and (key.contains(":enemy:") or key.contains(":foe_")):
			rest_soul_sources[key] = true
	if save_game():
		return true
	sanctuary = previous[0]
	rest_souls = previous[1]
	checkpoint_section = previous[2]
	checkpoint_position = previous[3]
	checkpoint_flags = previous[4]
	rest_soul_sources = previous[5]
	_rest_progress = previous_progress
	if not activated:
		exploration_flags.erase(id)
	return false


func save_at_sanctuary(id: String, spent := 0) -> bool:
	if spent > 0:
		var old_rest := rest_souls
		var old_entry := level_entry_souls
		_spend_rest_souls(spent)
		if save_game():
			return true
		rest_souls = old_rest
		level_entry_souls = old_entry
		return false
	var previous_flag := exploration_flags.has(id)
	exploration_flags[id] = true
	var scene := get_tree().current_scene
	var section := checkpoint_section
	var at := checkpoint_position
	var expansion: Variant = scene.get("expansion") if is_instance_valid(scene) else null
	var exploration: Variant = scene.get("exploration") if is_instance_valid(scene) else null
	if is_instance_valid(expansion) and expansion.inside and expansion.current < expansion.zones.size():
		section = expansion.current
		at = expansion.zones[section].altar
	elif is_instance_valid(exploration):
		section = -1
		at = exploration._midpoint_altar if id.ends_with("midpoint") else exploration._altar
	if section < checkpoint_section:
		if save_game():
			return true
		if not previous_flag:
			exploration_flags.erase(id)
		return false
	if activate_checkpoint(id, section, at):
		return true
	if not previous_flag:
		exploration_flags.erase(id)
	return false


func restore_at_sanctuary(id: String) -> bool:
	var previous := health
	health = max_health()
	if not save_at_sanctuary(id):
		health = previous
		return false
	health_changed.emit(health, max_health())
	return true


func armor_reduction() -> float:
	return ECONOMY.reduction(armor_rank)


func armor_cost() -> int:
	if armor_rank >= mini(ECONOMY.armor_costs.size(), ECONOMY.equipment_limit(level_index)):
		return 0
	return maxi(1, ECONOMY.armor_costs[armor_rank] - (ECONOMY.ember_discount if embers > 0 else 0))


func armor_quote() -> Dictionary:
	return {
		"rank": armor_rank, "available": ECONOMY.equipment_limit(level_index), "max_rank": ECONOMY.armor_costs.size(), "cost": armor_cost(),
		"required_circle": ECONOMY.equipment_required_circle(armor_rank),
		"current": armor_reduction(), "next": ECONOMY.reduction(armor_rank + 1),
	}


func upgrade_armor(id: String, expected_rank := -1, expected_cost := -1) -> bool:
	var cost := armor_cost()
	if cost <= 0 or souls < cost or (expected_rank >= 0 and armor_rank != expected_rank) or (expected_cost >= 0 and cost != expected_cost):
		return false
	var used_ember := embers > 0
	if used_ember:
		embers -= 1
	souls -= cost
	armor_rank += 1
	var saved_progress := _rest_progress
	_rest_progress = _capture_progress()
	if not save_at_sanctuary(id, cost):
		_rest_progress = saved_progress
		armor_rank -= 1
		souls += cost
		if used_ember:
			embers += 1
		return false
	souls_changed.emit(souls)
	return true


func guard_quote() -> Dictionary:
	var limit := mini(ECONOMY.guard_costs.size(), ECONOMY.equipment_limit(level_index))
	return {
		"rank": guard_rank, "max_rank": ECONOMY.guard_costs.size(), "available": limit,
		"cost": ECONOMY.guard_costs[guard_rank] if guard_rank < limit else 0,
		"required_circle": ECONOMY.equipment_required_circle(guard_rank),
		"current": 1.0 - ECONOMY.guard_chip(guard_rank), "next": 1.0 - ECONOMY.guard_chip(guard_rank + 1),
		"energy": ECONOMY.guard_energy(guard_rank, 50.0), "next_energy": ECONOMY.guard_energy(guard_rank + 1, 50.0),
	}


func upgrade_guard(id: String, expected_rank: int, expected_cost: int) -> bool:
	var offer := guard_quote()
	var cost: int = offer.cost
	if cost <= 0 or souls < cost or guard_rank != expected_rank or cost != expected_cost:
		return false
	var previous := _rest_progress
	guard_rank += 1
	souls -= cost
	_rest_progress = _capture_progress()
	if not save_at_sanctuary(id, cost):
		guard_rank -= 1
		souls += cost
		_rest_progress = previous
		return false
	souls_changed.emit(souls)
	return true


func health_rank() -> int:
	return clampi(int(health_upgrades.get(selected_character, 0)), 0, ECONOMY.health_costs.size())


func max_health() -> float:
	return MAX_HEALTH + ECONOMY.health_per_rank * health_rank()


func health_quote() -> Dictionary:
	var rank := health_rank()
	var limit := ECONOMY.health_costs.size()
	var cost := ECONOMY.health_costs[rank] if rank < limit and rank < ECONOMY.health_limit(level_index) else 0
	return {
		"rank": rank, "available": ECONOMY.health_limit(level_index), "max_rank": limit, "cost": cost,
		"required_circle": ECONOMY.health_required_circle(rank),
		"current": max_health(),
		"next": MAX_HEALTH + ECONOMY.health_per_rank * mini(rank + 1, limit),
	}


func upgrade_health(id: String, expected_rank: int, expected_cost: int) -> bool:
	var offer := health_quote()
	var cost: int = offer.cost
	if cost <= 0 or souls < cost or offer.rank != expected_rank or cost != expected_cost:
		return false
	var previous_health := health
	var previous_rank := health_rank()
	souls -= cost
	health_upgrades[selected_character] = previous_rank + 1
	health = minf(max_health(), health + ECONOMY.health_per_rank)
	if not save_at_sanctuary(id, cost):
		health_upgrades[selected_character] = previous_rank
		health = previous_health
		souls += cost
		return false
	health_changed.emit(health, max_health())
	souls_changed.emit(souls)
	return true


func _progress_key(circle: int) -> String:
	return "%s:%d" % [selected_character, circle]


func _capture_progress() -> Dictionary:
	var weapons := {}
	var skills := {}
	var keys := [KATANA_ID] if selected_character == KAEL else [SWORD_ID]
	for key in keys:
		if weapon_upgrades.has(key):
			weapons[key] = weapon_upgrades[key]
	for id in SKILLS.for_hero(selected_character):
		var key: String = selected_character + ":" + id
		if skill_upgrades.has(key):
			skills[key] = skill_upgrades[key]
	return {"weapons": weapons, "skills": skills, "armor": armor_rank, "guard": guard_rank}


func _apply_progress(progress: Dictionary, skill_limit := -1, equipment_limit := -1) -> void:
	if skill_limit < 0:
		skill_limit = ECONOMY.rank_limit(level_index)
	if equipment_limit < 0:
		equipment_limit = ECONOMY.equipment_limit(level_index)
	var weapons: Dictionary = progress.get("weapons", {})
	var skills: Dictionary = progress.get("skills", {})
	var keys := [KATANA_ID] if selected_character == KAEL else [SWORD_ID]
	for key in keys:
		weapon_upgrades[key] = clampi(int(weapons.get(key, 0)), 0, equipment_limit)
	for id in SKILLS.for_hero(selected_character):
		var key: String = selected_character + ":" + id
		skill_upgrades[key] = clampi(int(skills.get(key, 0)), 0, skill_limit)
	guard_rank = clampi(int(progress.get("guard", 0)), 0, mini(equipment_limit, ECONOMY.guard_costs.size()))
	armor_rank = clampi(int(progress.get("armor", 0)), 0, mini(equipment_limit, ECONOMY.armor_costs.size()))


func _begin_circle_progress(circle: int) -> void:
	var key := _progress_key(circle)
	var entry: Dictionary = _circle_entries.get(key, {}) if circle > 0 else {}
	if circle > 0 and not _circle_entries.has(key):
		for earlier in range(circle - 1, -1, -1):
			var clear: Dictionary = _circle_clears.get(_progress_key(earlier), {})
			if not clear.is_empty():
				entry = clear
				break
	var skill_limit := 0 if circle == 0 else ECONOMY.rank_limit(circle - 1)
	var equipment_limit := 0 if circle == 0 else ECONOMY.equipment_limit(circle - 1)
	_apply_progress(entry, skill_limit, equipment_limit)
	_rest_progress = _capture_progress()
	if not _circle_entries.has(key):
		_circle_entries[key] = _rest_progress.duplicate(true)


func _training_dict(cfg: ConfigFile, key: String) -> Dictionary:
	var stored: Variant = cfg.get_value("training", key, {})
	return stored if stored is Dictionary else {}


func _required_circle(rank: int) -> int:
	for circle in ECONOMY.CIRCLE_RANKS.size():
		if ECONOMY.rank_limit(circle) > rank:
			return circle
	return -1


func _upgrade_key(_index: int) -> String:
	return KATANA_ID if selected_character == KAEL else SWORD_ID


func upgrade_rank(index := -1) -> int:
	return clampi(int(weapon_upgrades.get(_upgrade_key(index), 0)), 0, ECONOMY.weapon_costs.size())


func upgrade_cost(index := -1) -> int:
	var rank := upgrade_rank(index)
	if rank >= mini(ECONOMY.weapon_costs.size(), ECONOMY.equipment_limit(level_index)):
		return 0
	var discount := mini(relics.size(), 3) * ECONOMY.seal_discount if rank > 0 else 0
	return maxi(1, ECONOMY.weapon_costs[rank] - discount)


func weapon_quote(index := -1) -> Dictionary:
	var rank := upgrade_rank(index)
	var base := float(_base_weapon(index).damage)
	return {
		"rank": rank, "available": ECONOMY.equipment_limit(level_index), "max_rank": ECONOMY.weapon_costs.size(), "cost": upgrade_cost(index),
		"required_circle": ECONOMY.equipment_required_circle(rank),
		"base": base, "current": base * ECONOMY.damage_multiplier(rank),
		"next": base * ECONOMY.damage_multiplier(rank + 1),
	}


func upgrade_weapon(id: String, index := -1, expected_rank := -1, expected_cost := -1) -> bool:
	var rank := upgrade_rank(index)
	var cost := upgrade_cost(index)
	if cost <= 0 or souls < cost or (expected_rank >= 0 and rank != expected_rank) or (expected_cost >= 0 and cost != expected_cost):
		return false
	var key := _upgrade_key(index)
	souls -= cost
	weapon_upgrades[key] = rank + 1
	var saved_progress := _rest_progress
	_rest_progress = _capture_progress()
	if not save_at_sanctuary(id, cost):
		_rest_progress = saved_progress
		weapon_upgrades[key] = rank
		souls += cost
		return false
	souls_changed.emit(souls)
	if index == weapon_index or index < 0:
		weapon_progress_changed.emit(weapon_index)
	return true


func _base_weapon(_index: int) -> Dictionary:
	return _katana if selected_character == KAEL else WEAPONS[0]


func skill_rank(id: String, hero := "") -> int:
	if hero.is_empty():
		hero = selected_character
	var skill: Dictionary = SKILLS.for_hero(hero).get(id, {})
	if skill.is_empty():
		return 0
	return clampi(int(skill_upgrades.get(hero + ":" + id, 0)), 0, skill.costs.size())


func skill_slots(hero := "") -> Array:
	if hero.is_empty():
		hero = selected_character
	var defaults := SKILLS.for_hero(hero).keys()
	return defaults if hero == KNIGHT else skill_loadouts.get(hero, defaults).duplicate()


func skill_quote(id: String) -> Dictionary:
	var skill: Dictionary = SKILLS.for_hero(selected_character).get(id, {})
	if skill.is_empty():
		return {}
	var rank := skill_rank(id)
	var max_rank: int = skill.costs.size()
	var damage := float(get_weapon().damage)
	var now := SKILLS.at_rank(skill, rank)
	var next := SKILLS.at_rank(skill, mini(rank + 1, max_rank))
	return {
		"rank": rank, "available": ECONOMY.rank_limit(level_index), "max_rank": max_rank,
		"cost": int(skill.costs[rank]) if rank < mini(max_rank, ECONOMY.rank_limit(level_index)) else 0,
		"required_circle": _required_circle(rank),
		"current": damage * SKILLS.total_multiplier(now), "next": damage * SKILLS.total_multiplier(next),
		"energy": now.energy, "cooldown": now.cooldown,
	}


func upgrade_skill(altar: String, id: String, expected_rank: int, expected_cost: int) -> bool:
	var quote := skill_quote(id)
	if quote.is_empty() or quote.cost <= 0 or souls < quote.cost or quote.rank != expected_rank or quote.cost != expected_cost:
		return false
	var key := selected_character + ":" + id
	var saved_progress := _rest_progress
	skill_upgrades[key] = quote.rank + 1
	_rest_progress = _capture_progress()
	souls -= quote.cost
	if not save_at_sanctuary(altar, quote.cost):
		_rest_progress = saved_progress
		skill_upgrades[key] = quote.rank
		souls += quote.cost
		return false
	souls_changed.emit(souls)
	return true


func equip_skill(altar: String, id: String, slot: int) -> bool:
	if selected_character == KNIGHT or slot < 0 or slot >= SKILLS.ACTIONS.size() or (not id.is_empty() and not SKILLS.for_hero(selected_character).has(id)):
		return false
	var previous := skill_slots()
	var slots := previous.duplicate()
	if not id.is_empty():
		var old_slot := slots.find(id)
		if old_slot >= 0:
			slots[old_slot] = slots[slot]
	slots[slot] = id
	skill_loadouts[selected_character] = slots
	if save_game():
		return true
	skill_loadouts[selected_character] = previous
	return false


func get_weapon(index := -1) -> Dictionary:
	var weapon := _base_weapon(index)
	var rank := upgrade_rank(index)
	if rank == 0:
		return weapon
	var improved := weapon.duplicate()
	var multiplier := ECONOMY.damage_multiplier(rank)
	improved.damage = float(weapon.damage) * multiplier
	improved.charged_damage = float(weapon.charged_damage) * multiplier
	return improved


func show_boss(boss_name: String, maximum: float, portrait_id := "", is_final := false) -> void:
	boss_portrait_id = portrait_id
	boss_is_final = is_final
	boss_visibility.emit(true, boss_name)
	boss_health_changed.emit(maximum, maximum)


func update_boss(current: float, maximum: float) -> void:
	boss_health_changed.emit(maxf(current, 0.0), maximum)


func hide_boss() -> void:
	boss_portrait_id = ""
	boss_is_final = false
	boss_visibility.emit(false, "")


func shake(strength: float) -> void:
	if screen_shake:
		shake_requested.emit(strength)


func hitstop(duration: float = 0.05) -> void:
	if _hitstop_active:
		return
	_hitstop_active = true
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hitstop_active = false


# ---------------------------------------------------------------- save / settings
func save_game() -> bool:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("progress", "level", max_level_reached)
	cfg.set_value("progress", "current_level", level_index)
	cfg.set_value("progress", "zone", zone_id)
	cfg.set_value("progress", "encounter", encounter)
	cfg.set_value("progress", "kills", kills)
	cfg.set_value("exploration", "souls", souls)
	cfg.set_value("exploration", "rest_souls", rest_souls)
	cfg.set_value("exploration", "level_entry_souls", level_entry_souls)
	cfg.set_value("exploration", "rest_soul_sources", rest_soul_sources)
	cfg.set_value("exploration", "checkpoint_section", checkpoint_section)
	cfg.set_value("exploration", "checkpoint_position", checkpoint_position)
	cfg.set_value("exploration", "checkpoint_flags", checkpoint_flags)
	cfg.set_value("exploration", "run_wallet", true)
	cfg.set_value("consumables", "stock", potions)
	cfg.set_value("consumables", "selected", selected_potion)
	cfg.set_value("consumables", "cooldown", potion_cooldown)
	cfg.set_value("consumables", "ward", potion_ward)
	for key in ["temporary_souls","replay_souls","secured_sources","pending_sources"]:
		if cfg.has_section_key("exploration",key):
			cfg.erase_section_key("exploration",key)
	cfg.set_value("exploration","keepsakes",_keepsakes)
	cfg.set_value("exploration", "embers", embers)
	cfg.set_value("exploration", "relics", relics)
	cfg.set_value("exploration", "flags", exploration_flags)
	cfg.set_value("exploration", "upgrades", weapon_upgrades)
	cfg.set_value("exploration", "skills", skill_upgrades)
	cfg.set_value("exploration", "skill_loadouts", skill_loadouts)
	cfg.set_value("exploration", "explicit_skill_loadouts", true)
	cfg.set_value("training", "entries", _circle_entries)
	cfg.set_value("training", "clears", _circle_clears)
	cfg.set_value("training", "rest", _rest_progress)
	cfg.set_value("exploration", "guard_rank", guard_rank)
	cfg.set_value("training", "version", 3)
	cfg.set_value("exploration", "armor_rank", armor_rank)
	cfg.set_value("exploration", "health_upgrades", health_upgrades)
	cfg.set_value("exploration", "sanctuary", sanctuary)
	cfg.set_value("progress", "deaths", deaths)
	cfg.set_value("progress", "health", health)
	cfg.set_value("progress", "hero_energy", hero_energy)
	cfg.set_value("progress", "weapon", weapon_index)
	cfg.set_value("progress", "seen_circles", _seen_circles)
	cfg.set_value("progress", "completed_circles", _completed_circles)
	cfg.set_value("progress", "time", game_time)
	cfg.set_value("progress", "has_save", true)
	cfg.set_value("progress", "character", selected_character)
	_write_settings(cfg)
	var result := _write_save(cfg)
	if result == OK:
		has_save = true
	else:
		push_error("No se pudo guardar la partida (error %d)" % result)
	return result == OK


func load_all() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	has_save = cfg.get_value("progress", "has_save", false)
	var character: Variant = cfg.get_value("progress", "character", KNIGHT if has_save else KAEL)
	selected_character = KAEL if character is String and character == KAEL else KNIGHT
	max_level_reached = clampi(int(cfg.get_value("progress", "level", 0)), 0, LEVEL_SCENES.size() - 1)
	level_index = clampi(int(cfg.get_value("progress", "current_level", max_level_reached)), 0, max_level_reached)
	zone_id = str(cfg.get_value("progress", "zone", ""))
	var legacy_circles := (1 << max_level_reached) - 1
	var playable_circles := (1 << LEVEL_SCENES.size()) - 1
	_seen_circles = int(cfg.get_value("progress", "seen_circles", legacy_circles)) & playable_circles
	_completed_circles = int(cfg.get_value("progress", "completed_circles", legacy_circles)) & playable_circles
	health_upgrades = _saved_dictionary(cfg, "health_upgrades")
	health = clampf(float(cfg.get_value("progress", "health", max_health())), 0.0, max_health())
	potions.fill(0)
	var stock: Variant = cfg.get_value("consumables", "stock", [])
	if stock is PackedInt64Array or stock is PackedInt32Array or stock is Array:
		for id in mini(stock.size(), potions.size()):
			if stock[id] is int or stock[id] is float:
				potions[id] = maxi(0, int(stock[id]))
	selected_potion = clampi(int(cfg.get_value("consumables", "selected", 0)), 0, POTIONS.ITEMS.size() - 1)
	potion_cooldown = clampf(float(cfg.get_value("consumables", "cooldown", 0.0)), 0.0, POTIONS.COOLDOWN) if health > 0 else 0.0
	potion_ward = clampf(float(cfg.get_value("consumables", "ward", 0.0)), 0.0, POTIONS.WARD_TIME) if health > 0 else 0.0
	potions_changed.emit()
	hero_energy = clampf(float(cfg.get_value("progress","hero_energy",SKILLS.max_energy)),0.0,SKILLS.max_energy)
	weapon_index = 0
	kills = int(cfg.get_value("progress", "kills", 0))
	var wallet_key := "souls" if cfg.get_value("exploration","run_wallet",false) else "temporary_souls"
	souls = maxi(0,int(cfg.get_value("exploration",wallet_key,0))) if health > 0 else 0
	embers = maxi(0,int(cfg.get_value("exploration","embers",0)))
	relics = _saved_dictionary(cfg,"relics")
	exploration_flags = _saved_dictionary(cfg,"flags")
	_keepsakes = _saved_dictionary(cfg,"keepsakes") if cfg.has_section_key("exploration","keepsakes") else exploration_flags.duplicate()
	for circle in LEVEL_SCENES.size():
		if exploration_flags.has("%d:boss:circle" % circle):
			_completed_circles |= 1 << circle
			max_level_reached = maxi(max_level_reached, mini(circle+1, LEVEL_SCENES.size()-1))
	for circle in LEVEL_SCENES.size() - 1:
		if (_completed_circles & (1 << circle)) != 0:
			max_level_reached = maxi(max_level_reached, circle + 1)
	var legacy := Encounter.TRAIL
	if exploration_flags.has("%d:boss:circle" % level_index):
		legacy = Encounter.DEFEATED
	elif exploration_flags.has("%d:boss:access" % level_index) or exploration_flags.has("%d:expedition:complete" % level_index):
		legacy = Encounter.CHECKPOINT
	encounter = clampi(int(cfg.get_value("progress","encounter",legacy)), Encounter.TRAIL, Encounter.DEFEATED)
	weapon_upgrades = _saved_dictionary(cfg, "upgrades")
	skill_upgrades = _saved_dictionary(cfg, "skills")
	_circle_entries = _training_dict(cfg, "entries")
	_circle_clears = _training_dict(cfg, "clears")
	_rest_progress = _training_dict(cfg, "rest")
	var training_version := int(cfg.get_value("training", "version", 0))
	var old_ranks := training_version == 0
	# Older saves only know the armor worn on the saved visit. Historical
	# entries without a recorded rank start with basic armor.
	var armor_limit := mini(ECONOMY.equipment_limit(level_index), ECONOMY.armor_costs.size())
	armor_rank = clampi(int(cfg.get_value("exploration", "armor_rank", 0)), 0, armor_limit)
	guard_rank = clampi(int(cfg.get_value("exploration", "guard_rank", 0)), 0, ECONOMY.equipment_limit(level_index))
	if training_version < 2 and not _rest_progress.is_empty():
		_rest_progress["armor"] = armor_rank
	if old_ranks:
		for key in skill_upgrades:
			skill_upgrades[key] = maxi(0, int(skill_upgrades[key]) - 1)
	var loadouts := _saved_dictionary(cfg, "skill_loadouts")
	skill_loadouts.clear()
	for hero in [KAEL]:
		if not loadouts.has(hero):
			continue
		var saved: Variant = loadouts[hero]
		if not saved is Array or saved.is_empty():
			continue
		var slots := ["","",""]
		var defaults := SKILLS.for_hero(hero)
		var recognized := false
		for slot in mini(saved.size(), slots.size()):
			var id: Variant = saved[slot]
			if id is String and not slots.has(id) and defaults.has(id):
				slots[slot] = id
				recognized = true
		# Empty lists written by old saves mean that no loadout was chosen.
		# A deliberately cleared loadout is saved explicitly by newer builds.
		var deliberately_empty: bool = saved.size() == slots.size() and saved.all(
			func(id): return id is String and id.is_empty())
		if recognized or (deliberately_empty and bool(cfg.get_value("exploration", "explicit_skill_loadouts", false))):
			skill_loadouts[hero] = slots
	_migrate_weapon("knight:0", SWORD_ID)
	_migrate_weapon("kael:0", KATANA_ID)
	if old_ranks:
		_apply_progress(_capture_progress())
		_rest_progress = _capture_progress()
	if encounter == Encounter.DEFEATED:
		var cleared := _progress_key(level_index)
		var following := _progress_key(level_index + 1)
		if not _circle_clears.has(cleared):
			_circle_clears[cleared] = _capture_progress()
		if not _circle_entries.has(following):
			_circle_entries[following] = _circle_clears[cleared].duplicate(true)
	sanctuary = str(cfg.get_value("exploration", "sanctuary", ""))
	rest_souls = maxi(0, int(cfg.get_value("exploration", "rest_souls", souls if not sanctuary.is_empty() else 0)))
	level_entry_souls = maxi(0, int(cfg.get_value("exploration", "level_entry_souls", 0)))
	rest_soul_sources = _saved_dictionary(cfg, "rest_soul_sources")
	checkpoint_section = clampi(int(cfg.get_value("exploration", "checkpoint_section", -1)), -1, MAX_CHECKPOINT_SECTION)
	checkpoint_position = cfg.get_value("exploration", "checkpoint_position", Vector2.ZERO)
	checkpoint_flags = _saved_dictionary(cfg, "checkpoint_flags")
	if not cfg.has_section_key("exploration", "checkpoint_flags") and not sanctuary.is_empty():
		for flag in exploration_flags.keys():
			if _checkpoint_flag(str(flag)):
				checkpoint_flags[flag] = true
	if not cfg.has_section_key("exploration", "rest_soul_sources") and not sanctuary.is_empty():
		for source in exploration_flags.keys():
			var key := str(source)
			if key.begins_with("%d:" % level_index) and (key.contains(":enemy:") or key.contains(":foe_")):
				rest_soul_sources[key] = true
	if not sanctuary.is_empty():
		exploration_flags[sanctuary] = true
	deaths = int(cfg.get_value("progress", "deaths", 0))
	game_time = float(cfg.get_value("progress", "time", 0.0))
	sfx_volume = clampf(float(cfg.get_value("settings", "sfx", 0.8)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("settings", "music", 0.55)), 0.0, 1.0)
	master_volume = clampf(float(cfg.get_value("settings", "master", 1.0)), 0.0, 1.0)
	ambience_volume = clampf(float(cfg.get_value("settings", "ambience", 0.72)), 0.0, 1.0)
	ui_volume = clampf(float(cfg.get_value("settings", "ui", 0.68)), 0.0, 1.0)
	audio_muted = bool(cfg.get_value("settings", "muted", false))
	screen_shake = bool(cfg.get_value("settings", "screen_shake", true))
	blood_enabled = bool(cfg.get_value("settings", "blood", true))
	fullscreen = bool(cfg.get_value("settings", "fullscreen", false))
	settings_changed.emit()


func _migrate_weapon(old_key: String, new_key: String) -> void:
	if weapon_upgrades.has(old_key):
		var rank := maxi(int(weapon_upgrades.get(new_key, 0)), int(weapon_upgrades[old_key]))
		weapon_upgrades[new_key] = clampi(rank, 0, ECONOMY.weapon_costs.size())
		weapon_upgrades.erase(old_key)


func _write_save(cfg: ConfigFile) -> Error:
	var pending := SAVE_PATH + ".pending"
	var result := cfg.save(pending)
	if result != OK:
		return result
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(pending), ProjectSettings.globalize_path(SAVE_PATH))


func _saved_dictionary(cfg: ConfigFile, key: String) -> Dictionary:
	var value: Variant = cfg.get_value("exploration", key, {})
	return value if value is Dictionary else {}


func save_settings() -> void:
	_settings_timer.stop()
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	_write_settings(cfg)
	_write_save(cfg)
	_apply_window_mode()
	settings_changed.emit()


func queue_audio_settings() -> void:
	settings_changed.emit()
	_settings_timer.start()


func _write_settings(cfg: ConfigFile) -> void:
	cfg.set_value("settings", "sfx", sfx_volume)
	cfg.set_value("settings", "music", music_volume)
	cfg.set_value("settings", "master", master_volume)
	cfg.set_value("settings", "ambience", ambience_volume)
	cfg.set_value("settings", "ui", ui_volume)
	cfg.set_value("settings", "muted", audio_muted)
	cfg.set_value("settings", "screen_shake", screen_shake)
	cfg.set_value("settings", "blood", blood_enabled)
	cfg.set_value("settings", "fullscreen", fullscreen)


func _apply_window_mode() -> void:
	if OS.has_feature("android") or DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
