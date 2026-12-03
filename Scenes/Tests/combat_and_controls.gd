extends Node2D
## Run with isolated user:// storage. Optional --preview-mobile-hud checks touch handoff.

const WAVE := preload("res://scripts/skill_wave.gd")
const MENU := preload("res://Scenes/UI/MainMenu.tscn")
const MAP := preload("res://scripts/inferno_map.gd")
const CHARACTERS := preload("res://scripts/character_select.gd")
const SANCTUARY := preload("res://scripts/rest_altar.gd")
const ENEMY := preload("res://Scenes/Enemies/Enemy.tscn")
const TOUCH := preload("res://scripts/screen_layout.gd")

var _failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	_balance()
	await _menus()
	await _combat(GameState.KAEL)
	await _combat(GameState.KNIGHT)
	for circle in range(4):
		await _arena(circle)
	Sfx.stop_music()
	await _wait(0.35)
	print("Combat and controls: %d failures" % _failures)
	get_tree().quit(int(_failures != 0))


func _balance() -> void:
	for hero in [GameState.KAEL, GameState.KNIGHT]:
		GameState.selected_character = hero
		var weapon: String = GameState._upgrade_key(-1)
		var previous: Array[float] = [0.0, 0.0, 0.0]
		var powers := GameState.SKILLS.for_hero(hero).values()
		for rank in range(8):
			GameState.weapon_upgrades[weapon] = rank
			var base: float = GameState.get_weapon().damage
			var current: Array[float] = []
			for slot in powers.size():
				var power: Dictionary = powers[slot]
				var multiplier: float = power.hits - 1 + power.get("finisher", 1.0)
				current.append(base * float(power.damage) * multiplier)
				_check(current[slot] > previous[slot], "weapon rank raises skill damage")
			_check(base < current[0] and current[0] < current[1] and current[1] < current[2], "skills increase in strength by slot")
			previous = current
		_check(powers[0].energy == 15 and powers[1].energy == 25 and powers[2].energy == 40, "base skill energy costs")
		_check(powers[0].cooldown < powers[1].cooldown and powers[1].cooldown < powers[2].cooldown, "cooldowns increase by slot")
	GameState.weapon_upgrades.clear()


func _menus() -> void:
	var controller := GameState.controller
	controller.reset_preferences()
	var menu := MENU.instantiate()
	add_child(menu)
	await get_tree().process_frame
	var initial := get_viewport().gui_get_focus_owner()
	await _tap(JOY_BUTTON_DPAD_DOWN)
	_check(get_viewport().gui_get_focus_owner() != initial, "D-pad moves title focus")
	await _tap(JOY_BUTTON_A)
	await _wait(0.4)
	var options: Control = menu._options_root
	_check(is_instance_valid(options) and options.visible, "A opens options from title")
	if is_instance_valid(options):
		await _tap(JOY_BUTTON_DPAD_RIGHT)
		_check(options._pad_button.has_focus(), "D-pad reaches controller settings")
		await _tap(JOY_BUTTON_A)
		_check(options._pad_panel.visible, "A opens controller settings")
		await _tap(JOY_BUTTON_A)
		await _tap(JOY_BUTTON_X)
		_check(controller.bindings.jump == JOY_BUTTON_X and controller.bindings.attack == JOY_BUTTON_A, "remapping swaps conflicting buttons")
		var saved := ConfigFile.new()
		_check(saved.load(controller.SAVE_PATH) == OK and saved.get_value("bindings", "jump", -1) == JOY_BUTTON_X, "remapping persists")
		await _tap(JOY_BUTTON_B)
		_check(options.visible and not options._pad_panel.visible, "B returns to general options")
		await _tap(JOY_BUTTON_B)
		await _wait(0.2)
		_check(not options.visible, "B returns to title")
	controller.reset_preferences()
	menu.queue_free()
	await get_tree().process_frame
	var map := MAP.new()
	add_child(map)
	var selected: int = map._active
	await _tap(JOY_BUTTON_DPAD_RIGHT)
	_check(map._active != selected, "D-pad selects a map seal")
	await _tap(JOY_BUTTON_B)
	await _wait(0.4)
	var characters := CHARACTERS.new()
	add_child(characters)
	var first := get_viewport().gui_get_focus_owner()
	_axis(JOY_AXIS_LEFT_X, 0.95)
	await get_tree().process_frame
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_check(get_viewport().gui_get_focus_owner() != first, "stick selects the other hero")
	await _tap(JOY_BUTTON_B)
	if is_instance_valid(characters):
		characters.queue_free()
	await get_tree().process_frame


func _combat(hero: String) -> void:
	var level := await _load_level(0, hero)
	var actor: CharacterBody2D = level.player
	var hud := level.get_node("GameUI")
	var sanctuary := SANCTUARY.new()
	add_child(sanctuary)
	sanctuary.open_sanctuary("0:test")
	await get_tree().process_frame
	await _tap(JOY_BUTTON_DPAD_DOWN)
	await _tap(JOY_BUTTON_A)
	_check(sanctuary._mode == "weapon", "D-pad and A enter sanctuary upgrades")
	await _tap(JOY_BUTTON_B)
	_check(is_instance_valid(sanctuary) and sanctuary._mode.is_empty(), "B returns from upgrades")
	for i in 2:
		await _tap(JOY_BUTTON_DPAD_DOWN)
	await _tap(JOY_BUTTON_A)
	_check(sanctuary._mode == "guard", "controller reaches guard upgrades")
	await _tap(JOY_BUTTON_B)
	for i in 3:
		await _tap(JOY_BUTTON_DPAD_DOWN)
	await _tap(JOY_BUTTON_A)
	_check(is_instance_valid(sanctuary) and sanctuary._mode == "potion_shop", "controller reaches potion shop")
	await _tap(JOY_BUTTON_B)
	await _tap(JOY_BUTTON_B)
	_check(not is_instance_valid(sanctuary) or not get_tree().paused, "controller closes sanctuary")
	await _tap(JOY_BUTTON_START)
	_check(get_tree().paused and hud.resume_button.has_focus(), "Start pauses and focuses Resume (%s, %s)" % [
		get_tree().paused, get_viewport().gui_get_focus_owner()])
	await _tap(JOY_BUTTON_B)
	_check(not get_tree().paused, "B resumes the game")
	await _tap(JOY_BUTTON_BACK)
	_check(get_tree().paused, "Select opens potion inventory")
	await _tap(JOY_BUTTON_BACK)
	_check(not get_tree().paused, "Select closes potion inventory")

	if TOUCH.mobile_hud():
		var touch := hud.get_node("TouchLayer/TouchControls") as Control
		_check(not touch.visible, "controller input hides touch controls")
		GameState.controller._connection_changed(0, false)
		_check(touch.visible and touch.held.is_empty(), "disconnect restores released touch controls")

	actor.skill_energy.energy = 15.0
	await _tap(JOY_BUTTON_DPAD_UP)
	await _frames(18)
	var partial: float = actor.skill_energy.energy
	_check(actor.state == "recharge" and partial > 15.0 and partial < 49.0, hero + " recovers energy gradually")
	_button(JOY_BUTTON_B, true)
	Input.flush_buffered_events()
	partial = actor.skill_energy.energy
	await _frames(3)
	_check(actor.state == "dash" and is_equal_approx(actor.skill_energy.energy, partial)
		and not is_instance_valid(actor._recharge_aura), "%s dodge cancels recharge at %.3f energy (%s, %.3f)" % [
			hero, partial, actor.state, actor.skill_energy.energy])
	_button(JOY_BUTTON_B, false)
	await _wait(0.5)
	await _tap(JOY_BUTTON_DPAD_UP)
	actor.invuln = 0.0
	actor.take_damage(1.0, actor.position + Vector2(100, 0))
	var hurt_energy: float = actor.skill_energy.energy
	await _frames(42)
	_check(is_equal_approx(hurt_energy, actor.skill_energy.energy) and actor.state != "recharge", hero + " damage interrupts recharge")
	actor.invuln = 100.0
	actor.skill_energy.energy = 20.0
	await _tap(JOY_BUTTON_Y)
	await _frames(5)
	_check(is_equal_approx(actor.skill_energy.energy, 14.0), hero + " charged strike spends six energy")
	await _wait(0.55)
	actor.skill_energy.energy = 5.0
	await _tap(JOY_BUTTON_Y)
	_check(actor.state != "charge" and is_equal_approx(actor.skill_energy.energy, 5.0), hero + " insufficient charged energy")
	_axis(JOY_AXIS_LEFT_X, 0.9)
	_button(JOY_BUTTON_A, true)
	_button(JOY_BUTTON_X, true)
	await _frames(2)
	_check(actor.velocity.y < 0.0 and actor.velocity.x > 0.0 and actor.state == "attack"
		and is_equal_approx(actor.skill_energy.energy, 5.0), hero + " can move, jump and strike free on the same frame")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_button(JOY_BUTTON_A, false)
	_button(JOY_BUTTON_X, false)
	await _wait(0.7)

	var near := _enemy_at(Vector2(3136, -300))
	var far := _enemy_at(Vector2(3159, -300))
	var wave := _wave(Vector2(3090, -338), 110.0)
	await _wait(0.32)
	_check(near.hp == 80.0 and far.hp == 100.0 and not is_instance_valid(wave), hero + " first wave hits only the nearest normal enemy")
	wave = _wave(Vector2(3000, -420), 24.0)
	await _wait(0.15)
	_check(not is_instance_valid(wave), "wave despawns at maximum range")
	near.queue_free()
	far.queue_free()
	level.queue_free()
	await get_tree().process_frame


func _arena(circle: int) -> void:
	var level := await _load_level(circle, GameState.KNIGHT)
	var route: Node2D = level.expansion
	var last: int = route.zones.size() - 1
	var portal: Dictionary = route.main_portals[last]
	_check(route.main_portals.size() == 3 and not level.exploration._targets.any(
		func(target): return String(target.prompt).begins_with("Retomar ")), "only forward progression in circle %d" % (circle + 1))
	_check(not portal.available.call(), "guardian portal starts locked")
	for section in level.rosters:
		for slot in level.rosters[section]:
			level.record_foe(section, slot)
	_check(portal.available.call(), "guardian portal unlocks after the full roster")
	var checkpoint: Vector2 = route.zones[last].start
	GameState.souls = 42
	GameState.has_save = true
	GameState.max_level_reached = circle
	var weapon: String = GameState._upgrade_key(-1)
	GameState.weapon_upgrades[weapon] = 2
	_check(GameState.activate_checkpoint("", last, checkpoint), "save the last route checkpoint")
	route._spawn_at(last, portal.marker.position)
	await _wait(0.65)
	_check(level._arena_started and level.boss.visible, "portal transports directly to the guardian")
	var saved := ConfigFile.new()
	_check(saved.load(GameState.SAVE_PATH) == OK and saved.get_value("exploration", "souls", 0) == 42
		and saved.get_value("exploration", "upgrades", {}).get(weapon, 0) == 2
		and saved.get_value("exploration", "checkpoint_position", Vector2.ZERO) == checkpoint
		and saved.get_value("progress", "encounter", -1) == GameState.Encounter.CHECKPOINT, "portal keeps souls and checkpoint")
	if level._arena_started and circle == 1:
		var boss: CharacterBody2D = level.boss
		boss.state = boss.State.IDLE
		boss.set_physics_process(false)
		var before: float = boss.hp
		var wave := _wave(boss.global_position + Vector2(-56, -44), 100.0)
		await _wait(0.25)
		_check(boss.hp < before and not is_instance_valid(wave), "first wave hits Minos and disappears")
	level.queue_free()
	await get_tree().process_frame
	if circle == 1:
		GameState.load_all()
		var resumed := await _spawn_level(circle)
		var resumed_route: Node2D = resumed.expansion
		_check(resumed_route.current == last and resumed._arena_access, "Continue restores Minos's approach")
		resumed_route._spawn_at(last, resumed_route.main_portals[last].marker.position)
		await _wait(0.5)
		_check(resumed._arena_started and GameState.souls == 42 and GameState.upgrade_rank() == 2,
			"Continue reaches Minos with the saved wallet and weapon upgrade")
		resumed.queue_free()
		await get_tree().process_frame


func _load_level(circle: int, hero: String) -> Node2D:
	GameState.level_index = circle
	GameState.selected_character = hero
	GameState.encounter = GameState.Encounter.TRAIL
	GameState.exploration_flags.clear()
	GameState.checkpoint_section = -1
	GameState.zone_id = ""
	GameState.health = GameState.MAX_HEALTH
	return await _spawn_level(circle)


func _spawn_level(circle: int) -> Node2D:
	var level: Node2D = load(GameState.LEVEL_SCENES[circle]).instantiate()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(level)
	await _wait(0.35)
	return level


func _enemy_at(at: Vector2) -> CharacterBody2D:
	var foe := ENEMY.instantiate() as CharacterBody2D
	foe.position = at
	add_child(foe)
	foe.set_physics_process(false)
	foe.hp = 100.0
	foe.max_hp = 100.0
	return foe


func _wave(at: Vector2, distance: float) -> Node2D:
	var wave := WAVE.new()
	wave.position = at
	wave.extent = Vector2(20, 50)
	wave.damage = 20.0
	wave.distance = distance
	wave.stop_on_hit = true
	add_child(wave)
	return wave


func _tap(index: JoyButton) -> void:
	await get_tree().process_frame
	_button(index, true)
	await _frames(2)
	_button(index, false)
	await _frames(2)


func _button(index: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = pressed
	Input.parse_input_event(event)


func _axis(index: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = index
	event.axis_value = value
	Input.parse_input_event(event)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _wait(duration: float) -> void:
	await get_tree().create_timer(duration, true, false, true).timeout


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)
