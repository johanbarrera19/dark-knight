extends CanvasLayer
## HUD, pausa, opciones, derrota y victoria.

const SCREEN_LAYOUT := preload("res://scripts/screen_layout.gd")
const DEFEAT := preload("res://scripts/defeat_screen.gd")
const PAUSE_MENU := preload("res://scripts/pause_menu.gd")
const INVENTORY := preload("res://scripts/rest_altar.gd")
const OPTIONS_MENU := preload("res://scripts/options_menu.gd")

var ui: Control
var boss_panel: Control
var damage_flash: ColorRect
var pause_panel: Control
var options_panel: Control
var _options_layer: CanvasLayer
var gameover_panel: Control
var victory_panel: Control
var victory_stats: Label

var resume_button: Button
var pause_options_button: Button
var retry_button: Button
var play_again_button: Button
var options_back: Button
var map_button: Button

var last_health := -1.0
var ended := false
var _shared_hud: Control

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.theme = UIStyle.make_theme()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)

	_build_vignette()
	_build_hud()
	if SCREEN_LAYOUT.mobile_hud():
		var touch_layer := CanvasLayer.new()
		touch_layer.layer = 21
		touch_layer.name = "TouchLayer"
		add_child(touch_layer)
		var touch := preload("res://scripts/mobile_controls.gd").new()
		touch.name = "TouchControls"
		touch.hud = self
		touch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		touch_layer.add_child(touch)
		touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_pause()
	_build_options()
	_build_gameover()
	_build_victory()

	GameState.health_changed.connect(_on_health_changed)
	GameState.souls_lost.connect(_show_souls_lost)
	GameState.player_died.connect(_on_player_died)
	GameState.game_won.connect(_on_game_won)

	last_health = GameState.health


func _build_vignette() -> void:
	var vig := TextureRect.new()
	vig.name = "ScreenVignette"
	vig.texture = preload("res://Assets/ui/vignette.png")
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.modulate = Color(1, 1, 1, 0.85)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(vig)
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_hud() -> void:
	_shared_hud = preload("res://scripts/mobile_hud.gd").new()
	_shared_hud.name = "MobileHUD"
	_shared_hud.level = get_parent()
	_shared_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_shared_hud)
	_shared_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	boss_panel = _shared_hud.boss_portrait

	damage_flash = ColorRect.new()
	damage_flash.color = Color(0.55, 0.02, 0.03, 0.0)
	damage_flash.name = "DamageFlash"
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(damage_flash)
	damage_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _center_modal(panel: Control) -> void:
	var top_left := panel.position - Vector2(320, 180)
	var dimensions := panel.size
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = top_left.x
	panel.offset_top = top_left.y
	panel.offset_right = top_left.x + dimensions.x
	panel.offset_bottom = top_left.y + dimensions.y


func _build_pause() -> void:
	var menu := PAUSE_MENU.new()
	pause_panel = menu
	menu.name = "PauseMenu"
	menu.hide()
	ui.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resume_button = menu.buttons[0]
	resume_button.pressed.connect(_resume)
	map_button = menu.buttons[1]
	map_button.pressed.connect(_show_inferno_map.bind(pause_panel, map_button))
	pause_options_button = menu.buttons[2]
	pause_options_button.pressed.connect(_show_options)
	menu.buttons[3].pressed.connect(_go_menu)


func _build_options() -> void:
	_options_layer = CanvasLayer.new()
	_options_layer.layer = 25
	add_child(_options_layer)
	var menu := OPTIONS_MENU.new()
	options_panel = menu
	menu.hide()
	_options_layer.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	options_back = menu.back_button
	options_back.pressed.connect(_hide_options)

func _build_gameover() -> void:
	var layer_above_controls := CanvasLayer.new()
	layer_above_controls.layer = 30
	add_child(layer_above_controls)
	gameover_panel = DEFEAT.new()
	gameover_panel.name = "DefeatScreen"
	layer_above_controls.add_child(gameover_panel)
	gameover_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gameover_panel.hide()
	retry_button = gameover_panel.retry_button
	retry_button.pressed.connect(_retry)
	gameover_panel.menu_button.pressed.connect(_go_menu)


func _build_victory() -> void:
	victory_panel = Control.new()
	victory_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	victory_panel.visible = false
	victory_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(victory_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.035, 0.025, 0.005, 0.9)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	victory_panel.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var title := UIStyle.label("EL PACTO SE HA ROTO", 29, UIStyle.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	title.position = Vector2(0, 54)
	title.size = Vector2(640, 46)
	title.add_theme_constant_override("outline_size", 7)
	victory_panel.add_child(title)
	_center_modal(title)

	var sub := UIStyle.label("TRAICIÓN SUPERADA · FIN DEL DESCENSO", 10, Color(0.78, 0.69, 0.56), HORIZONTAL_ALIGNMENT_CENTER)
	sub.position = Vector2(0, 108)
	sub.size = Vector2(640, 18)
	victory_panel.add_child(sub)
	_center_modal(sub)

	victory_stats = UIStyle.label("", 10, UIStyle.BONE, HORIZONTAL_ALIGNMENT_CENTER)
	victory_stats.position = Vector2(0, 144)
	victory_stats.size = Vector2(640, 40)
	victory_panel.add_child(victory_stats)
	_center_modal(victory_stats)

	var vbox := VBoxContainer.new()
	vbox.position = Vector2(205, 199)
	vbox.size = Vector2(230, 96)
	vbox.add_theme_constant_override("separation", 8)
	victory_panel.add_child(vbox)
	_center_modal(vbox)

	play_again_button = UIStyle.button("JUGAR DE NUEVO", 230, 34)
	play_again_button.pressed.connect(_play_again)
	vbox.add_child(play_again_button)

	var finished_map := UIStyle.button("MAPA DEL INFIERNO", 230, 32)
	finished_map.pressed.connect(_show_inferno_map.bind(victory_panel, finished_map))
	vbox.add_child(finished_map)

	var menu := UIStyle.button("MENÚ PRINCIPAL", 230, 34)
	menu.pressed.connect(_go_menu)
	vbox.add_child(menu)


# ---------------------------------------------------------------- updates
func _show_souls_lost(amount: int) -> void:
	var actor := get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(actor):
		var origin := actor.global_position-Vector2(0,42)
		for i in mini(8,3+amount/25):
			var angle := float(i)*TAU/8.0
			FX.soul_trail(actor.get_parent(),origin,origin+Vector2(cos(angle)*90,sin(angle)*45-65),Color("#b78fff"))
		Sfx.hero("soul", origin, 3, -3.0)
	_shared_hud.flash_souls_lost(amount)


func _on_health_changed(current: float, _maximum: float) -> void:
	if last_health >= 0.0 and current < last_health:
		damage_flash.color = Color(0.55, 0.02, 0.03, 0.22)
		var tw := create_tween()
		tw.tween_property(damage_flash, "color:a", 0.0, 0.4)
	last_health = current


func _on_player_died() -> void:
	if ended:
		return
	ended = true
	pause_panel.hide()
	options_panel.hide()
	var touch := get_node_or_null("TouchLayer") as CanvasLayer
	if touch:
		touch.hide()
	Sfx.stop_music()
	Sfx.play("ui/confirm")
	GameState.save_game()
	get_tree().paused = true
	gameover_panel.show_result(GameState.attempt_kills, _format_time(GameState.attempt_time))


func _on_game_won() -> void:
	if ended:
		return
	ended = true
	Sfx.stop_music()
	get_tree().paused = true
	await GameState.present_epilogue()
	Sfx.score.accent("victory")
	victory_stats.text = "ENEMIGOS VENCIDOS: %d\nTIEMPO: %s\nMUERTES: %d" % [
		GameState.attempt_kills,
		_format_time(GameState.attempt_time),
		GameState.deaths,
	]
	victory_panel.visible = true
	get_tree().paused = true
	play_again_button.grab_focus()


func _format_time(seconds: float) -> String:
	var total := int(seconds)
	return "%02d:%02d" % [total / 60, total % 60]


# ---------------------------------------------------------------- input / buttons
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_echo() and not ended and GameState.health > 0.0 and not get_tree().paused and not GameState.transitioning and not GameState.modal_active():
		if event.is_action_pressed("potion_next"):
			GameState.select_potion(GameState.selected_potion + 1)
			Sfx.play("ui/select")
			get_viewport().set_input_as_handled()
			return
		if GameState.controller.action_pressed(event, "inventory"):
			var overlay := INVENTORY.new()
			add_child(overlay)
			overlay.open_inventory()
			get_viewport().set_input_as_handled()
			return
		for action in ["heal", "potion_energy", "potion_ward", "potion_use"]:
			if GameState.controller.action_pressed(event, action):
				var id: int = {"heal": 0, "potion_energy": 1, "potion_ward": 2, "potion_use": GameState.selected_potion}[action]
				var actor := get_tree().get_first_node_in_group("player")
				if is_instance_valid(actor):
					actor.start_drink(id)
				get_viewport().set_input_as_handled()
				return
	var cancel_menu := (options_panel.visible or pause_panel.visible) and event.is_action_pressed("ui_cancel")
	if event.is_echo() or (not GameState.controller.action_pressed(event, "pause") and not cancel_menu) or ended or GameState.health <= 0.0 or GameState.transitioning or GameState.modal_active():
		return
	if options_panel.visible:
		_hide_options()
	elif pause_panel.visible:
		GameState.controller.release_gameplay_actions(event)
		_resume()
	else:
		_pause()
	get_viewport().set_input_as_handled()


func _pause() -> void:
	if ended or GameState.health <= 0.0:
		return
	Sfx.play("ui/pause")
	pause_panel.visible = true
	get_tree().paused = true
	resume_button.grab_focus()


func _resume() -> void:
	Sfx.play("ui/resume")
	pause_panel.visible = false
	get_tree().paused = false


func _show_options() -> void:
	Sfx.play("ui/confirm")
	pause_panel.visible = false
	options_panel.visible = true
	options_back.grab_focus()


func _show_inferno_map(panel: Control, button: Button) -> void:
	panel.hide()
	Sfx.play("click")
	await GameState.open_map()
	panel.show()
	button.grab_focus()


func _hide_options() -> void:
	Sfx.play("ui/cancel")
	options_panel.visible = false
	pause_panel.visible = true
	pause_options_button.grab_focus()


func _retry() -> void:
	Sfx.play("click")
	get_tree().paused = false
	GameState.restart_level(bool(get_parent().get("_arena_started")))


func _play_again() -> void:
	Sfx.play("click")
	get_tree().paused = false
	GameState.new_game(GameState.selected_character)


func _go_menu() -> void:
	Sfx.play("click")
	get_tree().paused = false
	GameState.go_to_menu()
