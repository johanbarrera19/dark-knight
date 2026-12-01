extends CanvasLayer
## HUD, pausa, opciones, derrota y victoria.

var ui: Control
var health_bar: ProgressBar
var health_label: Label
var health_fill: StyleBoxFlat
var weapon_icon: TextureRect
var weapon_name: Label
var weapon_stats: Label
var section_counter: Label
var level_label: Label
var boss_panel: Control
var boss_energy: ProgressBar
var boss_bar: ProgressBar
var boss_name_label: Label
var boss_phase_label: Label
var damage_flash: ColorRect
var hint: Label
var soul_balance: Label
var _soul_icon: TextureRect
var _soul_pulse: Tween
var skill_panel: Panel
var energy_bar: ProgressBar
var energy_label: Label
var skill_labels: Array[Label] = []
var _actor: Node
var _hud_tick := 0.0
var _using_gamepad := false

var pause_panel: Control
var options_panel: Control
var _options_layer: CanvasLayer
var gameover_panel: Control
var victory_panel: Control
var gameover_stats: Label
var victory_stats: Label

var resume_button: Button
var pause_options_button: Button
var retry_button: Button
var play_again_button: Button
var options_back: Button
var map_button: Button

var _potion_icons: Array[TextureRect]
var _potion_counts: Array[Label]
var _potion_meter: ProgressBar
var last_health := -1.0
var ended := false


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
	if OS.has_feature("android"):
		_apply_touch_layout()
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
	GameState.souls_changed.connect(_show_souls)
	GameState.souls_lost.connect(_show_souls_lost)
	GameState.weapon_changed.connect(_on_weapon_changed)
	GameState.weapon_progress_changed.connect(_on_weapon_changed)
	GameState.boss_visibility.connect(_on_boss_visibility)
	GameState.boss_health_changed.connect(_on_boss_health_changed)
	GameState.boss_energy_changed.connect(func(value: float, maximum: float):
		boss_energy.visible = maximum > 0
		boss_energy.max_value = maxf(1.0, maximum)
		boss_energy.value = value)
	GameState.boss_phase_changed.connect(_on_boss_phase_changed)
	GameState.player_died.connect(_on_player_died)
	GameState.game_won.connect(_on_game_won)

	level_label.text = LevelData.get_level(GameState.level_index).name
	_on_health_changed(GameState.health, GameState.MAX_HEALTH)
	_on_weapon_changed(GameState.weapon_index)
	_show_souls(GameState.souls)
	last_health = GameState.health


func _build_vignette() -> void:
	var vig := TextureRect.new()
	vig.texture = preload("res://Assets/ui/vignette.png")
	vig.position = Vector2.ZERO
	vig.size = Vector2(640, 360)
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.modulate = Color(1, 1, 1, 0.85)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(vig)


func _build_hud() -> void:
	var hud := Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)

	# vida
	var hp := Panel.new()
	hp.position = Vector2(10, 8)
	hp.size = Vector2(204, 44)
	hp.add_theme_stylebox_override("panel", UIStyle.panel_style(0.82))
	hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hp)

	var hp_title := UIStyle.label("VIDA", 8, UIStyle.DIM)
	hp_title.position = Vector2(10, 4)
	hp_title.size = Vector2(60, 12)
	hp.add_child(hp_title)

	health_label = UIStyle.label("100 / 100", 8, UIStyle.BONE, HORIZONTAL_ALIGNMENT_RIGHT)
	health_label.position = Vector2(100, 4)
	health_label.size = Vector2(94, 12)
	hp.add_child(health_label)

	health_bar = ProgressBar.new()
	health_bar.position = Vector2(10, 21)
	health_bar.size = Vector2(184, 11)
	health_bar.max_value = GameState.MAX_HEALTH
	health_bar.value = GameState.health
	health_bar.show_percentage = false
	health_bar.add_theme_stylebox_override("background", UIStyle.box(Color(0.07, 0.025, 0.035, 0.95), Color(0.24, 0.16, 0.16), 1, 0))
	health_fill = UIStyle.box(Color(0.62, 0.08, 0.11), Color(0.9, 0.32, 0.28), 1, 0)
	health_bar.add_theme_stylebox_override("fill", health_fill)
	hp.add_child(health_bar)
	_build_skill_hud(hud)

	var flask := Panel.new()
	flask.position = Vector2(8, 141)
	flask.size = Vector2(118, 34)
	flask.add_theme_stylebox_override("panel", UIStyle.panel_style(0.82))
	flask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(flask)
	for id in GameState.POTIONS.ITEMS.size():
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture = GameState.POTIONS.icon(id)
		icon.position = Vector2(5 + id * 38, 0)
		icon.size = Vector2(25, 25)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flask.add_child(icon)
		_potion_icons.append(icon)
		var count := UIStyle.label("", 8, UIStyle.BONE, HORIZONTAL_ALIGNMENT_RIGHT)
		count.position = icon.position + Vector2(-1, 12)
		count.size = Vector2(34, 13)
		count.add_theme_constant_override("outline_size", 4)
		flask.add_child(count)
		_potion_counts.append(count)
	_potion_meter = ProgressBar.new()
	_potion_meter.position = Vector2(6, 27)
	_potion_meter.show_percentage = false
	_potion_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_potion_meter.max_value = GameState.POTIONS.COOLDOWN
	var cooldown_track := UIStyle.box(Color("#3d2832"), Color("#60464b"), 0, 1)
	var cooldown_fill := UIStyle.box(Color("#cca574"), Color("#cca574"), 0, 1)
	cooldown_track.set_content_margin_all(0)
	cooldown_fill.set_content_margin_all(0)
	_potion_meter.add_theme_stylebox_override("background", cooldown_track)
	_potion_meter.add_theme_stylebox_override("fill", cooldown_fill)
	flask.add_child(_potion_meter)
	_potion_meter.size = Vector2(106, 3)
	GameState.potions_changed.connect(_refresh_flask)
	_refresh_flask()

	# arma
	var wp := Panel.new()
	wp.position = Vector2(10, 300)
	wp.size = Vector2(232, 50)
	wp.add_theme_stylebox_override("panel", UIStyle.panel_style(0.82))
	wp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(wp)

	weapon_icon = TextureRect.new()
	weapon_icon.position = Vector2(8, 9)
	weapon_icon.size = Vector2(32, 32)
	weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wp.add_child(weapon_icon)

	weapon_name = UIStyle.label("ESPADA", 12, UIStyle.GOLD)
	weapon_name.position = Vector2(48, 6)
	weapon_name.size = Vector2(140, 16)
	wp.add_child(weapon_name)


	weapon_stats = UIStyle.label("Equilibrada", 8, UIStyle.DIM)
	weapon_stats.position = Vector2(48, 24)
	weapon_stats.size = Vector2(176, 20)
	wp.add_child(weapon_stats)

	# nivel
	level_label = UIStyle.label("", 9, Color(0.6, 0.58, 0.62), HORIZONTAL_ALIGNMENT_CENTER)
	level_label.position = Vector2(220, 10)
	level_label.size = Vector2(200, 14)
	hud.add_child(level_label)
	section_counter = UIStyle.label("", 9, UIStyle.BONE, HORIZONTAL_ALIGNMENT_CENTER)
	section_counter.position = level_label.position + Vector2(0, 15)
	section_counter.size = level_label.size
	hud.add_child(section_counter)
	soul_balance = UIStyle.label("", 10, UIStyle.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_soul_icon = TextureRect.new()
	_soul_icon.texture = FX.soul_icon()
	_soul_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_soul_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	soul_balance.add_child(_soul_icon)
	_soul_icon.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_soul_icon.offset_top = -3
	_soul_icon.offset_bottom = 20
	hud.add_child(soul_balance)
	soul_balance.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	soul_balance.offset_left = -135.0
	soul_balance.offset_right = -12.0
	soul_balance.offset_top = 10.0
	soul_balance.offset_bottom = 26.0

	# jefe
	boss_panel = Panel.new()
	boss_panel.position = Vector2(250, 30)
	boss_panel.size = Vector2(340, 46)
	boss_panel.add_theme_stylebox_override("panel", UIStyle.panel_style(0.86))
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_panel.visible = false
	hud.add_child(boss_panel)

	boss_name_label = UIStyle.label("CABALLERO CARMESÍ", 10, Color(0.92, 0.45, 0.38), HORIZONTAL_ALIGNMENT_CENTER)
	boss_name_label.position = Vector2(0, 3)
	boss_name_label.size = Vector2(340, 14)
	boss_panel.add_child(boss_name_label)
	boss_phase_label = UIStyle.label("", 8, UIStyle.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	boss_phase_label.position = Vector2(10, 33)
	boss_phase_label.size = Vector2(320, 10)

	boss_bar = ProgressBar.new()
	boss_bar.position = Vector2(10, 19)
	boss_bar.max_value = 520
	boss_bar.value = 520
	boss_bar.show_percentage = false
	var boss_track := UIStyle.box(Color(0.08, 0.02, 0.03, 0.95), Color(0.28, 0.14, 0.14), 1, 0)
	var boss_fill := UIStyle.box(Color(0.48, 0.06, 0.08), Color(0.95, 0.42, 0.3), 1, 0)
	boss_track.set_content_margin_all(1)
	boss_fill.set_content_margin_all(1)
	boss_bar.add_theme_stylebox_override("background", boss_track)
	boss_bar.add_theme_stylebox_override("fill", boss_fill)
	boss_panel.add_child(boss_bar)
	boss_bar.size = Vector2(320, 11)
	boss_energy = ProgressBar.new()
	boss_energy.show_percentage = false
	boss_energy.position = Vector2(10, 30)
	boss_energy.add_theme_stylebox_override("background", boss_track)
	boss_energy.add_theme_stylebox_override("fill", StyleBoxFlat.new())
	boss_energy.get_theme_stylebox("fill").set("bg_color", Color("#88aadc"))
	boss_panel.add_child(boss_energy)
	boss_energy.size = Vector2(320, 3)
	boss_panel.add_child(boss_phase_label)

	var controls := "J ATACAR · L CARGADO · K DEFENDER · ESC PAUSA"
	if GameState.selected_character == GameState.KAEL:
		controls = "J ATACAR · K DEFENDER · S AGACHARSE · R ESQUIVAR · ESC PAUSA"
	hint = UIStyle.label(controls, 7, Color(0.48, 0.46, 0.46, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.offset_left = -310.0
	hint.offset_top = -18.0
	hint.offset_right = -10.0
	hint.offset_bottom = -4.0
	hud.add_child(hint)

	damage_flash = ColorRect.new()
	damage_flash.color = Color(0.55, 0.02, 0.03, 0.0)
	damage_flash.position = Vector2.ZERO
	damage_flash.size = Vector2(640, 360)
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(damage_flash)


func _apply_touch_layout() -> void:
	var weapon_panel := weapon_icon.get_parent() as Control
	weapon_panel.scale = Vector2(0.76,0.76)
	weapon_panel.position = Vector2(159,313)
	soul_balance.offset_right = -54
	soul_balance.offset_left = soul_balance.offset_right-124
	hint.hide()


func _build_skill_hud(hud: Control) -> void:
	skill_panel = Panel.new()
	skill_panel.name = "SkillHUD"
	skill_panel.position = Vector2(10, 55)
	skill_panel.size = Vector2(204, 52)
	skill_panel.add_theme_stylebox_override("panel", UIStyle.panel_style(0.80))
	skill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(skill_panel)
	var title := UIStyle.label("ENERGÍA", 8, Color("#bc9cd5"))
	title.position = Vector2(10, 3)
	skill_panel.add_child(title)
	energy_label = UIStyle.label("", 8, UIStyle.BONE, HORIZONTAL_ALIGNMENT_RIGHT)
	energy_label.position = Vector2(100, 3)
	energy_label.size = Vector2(94, 12)
	skill_panel.add_child(energy_label)
	energy_bar = ProgressBar.new()
	energy_bar.position = Vector2(10, 17)
	energy_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	energy_bar.max_value = GameState.SKILLS.max_energy
	energy_bar.show_percentage = false
	var track := UIStyle.box(Color("#1c1420"), Color("#54415e"), 1, 0)
	var fill := UIStyle.box(Color("#6a467c"), Color("#a78bc2"), 1, 0)
	energy_bar.add_theme_stylebox_override("background", track)
	energy_bar.add_theme_stylebox_override("fill", fill)
	skill_panel.add_child(energy_bar)
	energy_bar.size = Vector2(184, 7)
	for slot in GameState.SKILLS.ACTIONS.size():
		var badge := UIStyle.label("", 8, UIStyle.BONE, HORIZONTAL_ALIGNMENT_CENTER)
		badge.position = Vector2(7 + slot * 63, 31)
		badge.size = Vector2(62, 16)
		skill_panel.add_child(badge)
		skill_labels.append(badge)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		_using_gamepad = true
	elif event is InputEventKey and event.pressed and not event.echo:
		_using_gamepad = false


func _process(delta: float) -> void:
	_potion_meter.value = GameState.potion_cooldown
	_hud_tick -= delta
	if _hud_tick > 0.0 or not is_instance_valid(skill_panel):
		return
	_hud_tick = 0.09
	if not is_instance_valid(_actor):
		_actor = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(_actor):
		return
	var level = get_parent()
	if level.has_method("can_enter_section"):
		var section: int = level.expansion.current
		section_counter.visible = level._boss_ready and not level._arena_started and not level.exploration.underground and section < level.expansion.zones.size()
		if section_counter.visible:
			section_counter.text = "Fase %d/3  ·  Enemigos restantes: %d" % [section + 2, level.remaining.get(section, 0)]
	var meter = _actor.skill_energy
	var slots := GameState.skill_slots()
	var catalog := GameState.SKILLS.for_hero(GameState.selected_character)
	energy_bar.value = meter.energy
	energy_label.text = "%.1fs" % _actor._recharge_left if _actor.state == "recharge" else "%d / %d" % [floori(meter.energy), GameState.SKILLS.max_energy]
	for slot in skill_labels.size():
		var id: String = slots[slot]
		var key: String = GameState.SKILLS.PAD_HINTS[slot] if _using_gamepad else GameState.SKILLS.KEY_HINTS[slot]
		if OS.has_feature("android"):
			key = str(slot+1)
		var badge := skill_labels[slot]
		if id.is_empty():
			badge.text = "%s · —" % key
			badge.modulate = Color("#a397a2")
			continue
		var skill: Dictionary = catalog[id]
		var cooldown := float(meter.cooldowns.get(id, 0.0))
		badge.text = "%s · %s" % [key, "%.1fs" % cooldown if cooldown > 0 else skill.short]
		badge.modulate = Color.WHITE if meter.energy >= skill.energy and cooldown <= 0 else Color("#b099b1")


func _build_pause() -> void:
	pause_panel = Control.new()
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_panel.visible = false
	pause_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(pause_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.005, 0.015, 0.72)
	dim.size = Vector2(640, 360)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_panel.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(166, 47)
	panel.size = Vector2(308, 266)
	panel.add_theme_stylebox_override("panel", UIStyle.panel_style())
	pause_panel.add_child(panel)

	var title := UIStyle.label("PAUSA", 22, UIStyle.GOLD)
	title.position = Vector2(20, 12)
	title.size = Vector2(268, 30)
	panel.add_child(title)

	var vbox := VBoxContainer.new()
	vbox.position = Vector2(20, 51)
	vbox.size = Vector2(268, 148)
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	resume_button = UIStyle.button("REANUDAR", 210, 32)
	resume_button.pressed.connect(_resume)
	vbox.add_child(resume_button)

	map_button = UIStyle.button("MAPA DEL INFIERNO", 210, 31)
	map_button.name = "PauseInfernoMap"
	map_button.pressed.connect(_show_inferno_map.bind(pause_panel, map_button))
	vbox.add_child(map_button)

	pause_options_button = UIStyle.button("OPCIONES", 210, 32)
	pause_options_button.pressed.connect(_show_options)
	vbox.add_child(pause_options_button)

	var menu_button := UIStyle.button("MENÚ PRINCIPAL", 210, 32)
	menu_button.pressed.connect(_go_menu)
	vbox.add_child(menu_button)
	var guide := UIStyle.label("G   Recargar energía    ·    H   Poción de vida\nF   Leer e interactuar\nZ / B / N   Poderes    ·    J / L   Ataque y carga\nU / I   Elegir / usar poción",10,UIStyle.BONE)
	guide.position = Vector2(18,207)
	guide.size = Vector2(272,50)
	panel.add_child(guide)


func _build_options() -> void:
	_options_layer = CanvasLayer.new()
	_options_layer.layer = 25
	add_child(_options_layer)
	options_panel = Control.new()
	options_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	options_panel.visible = false
	options_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	options_panel.theme = ui.theme
	_options_layer.add_child(options_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.005, 0.015, 0.78)
	dim.size = Vector2(640, 360)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	options_panel.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(94, 29)
	panel.size = Vector2(452, 302)
	panel.add_theme_stylebox_override("panel", UIStyle.panel_style())
	options_panel.add_child(panel)

	var title := UIStyle.label("OPCIONES", 18, UIStyle.GOLD)
	title.position = Vector2(20, 12)
	title.size = Vector2(412, 24)
	panel.add_child(title)

	preload("res://scripts/audio_options.gd").build(panel, UIStyle.BONE)
	_add_check(panel, 88, "VIBRACIÓN DE PANTALLA", GameState.screen_shake, func(v: bool) -> void:
		GameState.screen_shake = v
		GameState.save_settings()
	)
	_add_check(panel, 120, "SANGRE Y DECALCADOS", GameState.blood_enabled, func(v: bool) -> void:
		GameState.blood_enabled = v
		GameState.save_settings()
	)
	if not OS.has_feature("android"):
		_add_check(panel, 152, "PANTALLA COMPLETA", GameState.fullscreen, func(v: bool) -> void:
			GameState.fullscreen = v
			GameState.save_settings()
		)

	var flask_guide := UIStyle.label(GameState.POTIONS.CONTROL_GUIDE, 9, UIStyle.BONE, HORIZONTAL_ALIGNMENT_CENTER)
	flask_guide.position = Vector2(20, 207)
	flask_guide.size = Vector2(412, 26)
	panel.add_child(flask_guide)

	options_back = UIStyle.button("VOLVER", 412, 28)
	options_back.position = Vector2(20, 250)
	options_back.pressed.connect(_hide_options)
	panel.add_child(options_back)


func _add_check(parent: Control, y: float, text: String, value: bool, callback: Callable) -> void:
	var c := CheckButton.new()
	c.text = text
	c.position = Vector2(275, y)
	c.button_pressed = value
	c.add_theme_font_size_override("font_size", 9)
	c.toggled.connect(callback)
	parent.add_child(c)
	c.size = Vector2(153, 22)


func _build_gameover() -> void:
	gameover_panel = Control.new()
	gameover_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gameover_panel.visible = false
	gameover_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(gameover_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.055, 0.005, 0.01, 0.9)
	dim.size = Vector2(640, 360)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	gameover_panel.add_child(dim)

	var title := UIStyle.label("HAS CAÍDO", 40, Color(0.72, 0.13, 0.14), HORIZONTAL_ALIGNMENT_CENTER)
	title.position = Vector2(0, 74)
	title.size = Vector2(640, 50)
	title.add_theme_constant_override("outline_size", 7)
	gameover_panel.add_child(title)

	var sub := UIStyle.label("LA OSCURIDAD TE RECLAMA", 10, Color(0.55, 0.45, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	sub.position = Vector2(0, 130)
	sub.size = Vector2(640, 18)
	gameover_panel.add_child(sub)

	gameover_stats = UIStyle.label("", 10, UIStyle.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	gameover_stats.position = Vector2(0, 164)
	gameover_stats.size = Vector2(640, 40)
	gameover_panel.add_child(gameover_stats)

	var vbox := VBoxContainer.new()
	vbox.position = Vector2(205, 216)
	vbox.size = Vector2(230, 90)
	vbox.add_theme_constant_override("separation", 8)
	gameover_panel.add_child(vbox)

	retry_button = UIStyle.button("REINTENTAR", 230, 34)
	retry_button.pressed.connect(_retry)
	vbox.add_child(retry_button)

	var menu := UIStyle.button("MENÚ PRINCIPAL", 230, 34)
	menu.pressed.connect(_go_menu)
	vbox.add_child(menu)


func _build_victory() -> void:
	victory_panel = Control.new()
	victory_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	victory_panel.visible = false
	victory_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(victory_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.035, 0.025, 0.005, 0.9)
	dim.size = Vector2(640, 360)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	victory_panel.add_child(dim)

	var title := UIStyle.label("EL DESCENSO CONTINUARÁ", 29, UIStyle.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	title.position = Vector2(0, 54)
	title.size = Vector2(640, 46)
	title.add_theme_constant_override("outline_size", 7)
	victory_panel.add_child(title)

	var sub := UIStyle.label("AVARICIA SUPERADA · UMBRAL DE LA IRA", 10, Color(0.78, 0.69, 0.56), HORIZONTAL_ALIGNMENT_CENTER)
	sub.position = Vector2(0, 108)
	sub.size = Vector2(640, 18)
	victory_panel.add_child(sub)

	victory_stats = UIStyle.label("", 10, UIStyle.BONE, HORIZONTAL_ALIGNMENT_CENTER)
	victory_stats.position = Vector2(0, 144)
	victory_stats.size = Vector2(640, 40)
	victory_panel.add_child(victory_stats)

	var vbox := VBoxContainer.new()
	vbox.position = Vector2(205, 199)
	vbox.size = Vector2(230, 96)
	vbox.add_theme_constant_override("separation", 8)
	victory_panel.add_child(vbox)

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
func _show_souls(balance: int) -> void:
	var next := "Almas  %d" % balance
	if soul_balance.text == next:
		return
	soul_balance.text = next
	var font := soul_balance.get_theme_font("font")
	var text_width := font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,soul_balance.get_theme_font_size("font_size")).x
	_soul_icon.offset_right = -text_width-3
	_soul_icon.offset_left = _soul_icon.offset_right-23
	if _soul_pulse:
		_soul_pulse.kill()
	soul_balance.modulate = Color("#9affed") * 1.18
	_soul_pulse = soul_balance.create_tween()
	_soul_pulse.tween_property(soul_balance,"modulate",Color.WHITE,0.43)


func _show_souls_lost(amount: int) -> void:
	var actor := get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(actor):
		var origin := actor.global_position-Vector2(0,42)
		for i in mini(8,3+amount/25):
			var angle := float(i)*TAU/8.0
			FX.soul_trail(actor.get_parent(),origin,origin+Vector2(cos(angle)*90,sin(angle)*45-65),Color("#b78fff"))
		Sfx.play_at("ui/souls",origin,3,-3)
	var lost := UIStyle.label("−%d" % amount,12,Color("#c4aaff"),HORIZONTAL_ALIGNMENT_RIGHT)
	soul_balance.add_child(lost)
	lost.position = Vector2(soul_balance.size.x-90,13)
	lost.size.x = 87
	var dispersal := lost.create_tween().set_parallel()
	dispersal.tween_property(lost,"position:y",4.0,0.8)
	dispersal.tween_property(lost,"modulate:a",0.0,0.8)
	dispersal.chain().tween_callback(lost.queue_free)


func _on_health_changed(current: float, maximum: float) -> void:
	var decreased := last_health >= 0.0 and current < last_health
	health_bar.max_value = maximum
	health_bar.value = current
	health_label.text = "%d / %d" % [int(ceil(current)), int(maximum)]
	health_fill.bg_color = Color(0.8, 0.1, 0.08) if current <= 30.0 else Color(0.62, 0.08, 0.11)
	if decreased:
		damage_flash.color = Color(0.55, 0.02, 0.03, 0.22)
		var tw := create_tween()
		tw.tween_property(damage_flash, "color:a", 0.0, 0.4)
	last_health = current


func _on_weapon_changed(_index: int) -> void:
	var w := GameState.get_weapon()
	weapon_icon.texture = load(String(w.icon))
	weapon_name.text = String(w.name)
	var range_text := "ALC %d" % int(w.reach)
	weapon_stats.text = "%s · DAÑO %d · %s" % [String(w.desc), int(w.damage), range_text]


func _on_boss_visibility(visible: bool, boss_name: String) -> void:
	boss_panel.visible = visible
	boss_phase_label.text = ""
	if visible:
		boss_panel.pivot_offset = Vector2(170, 23)
		boss_panel.scale = Vector2(1.08, 1.08)
		boss_panel.modulate.a = 0
		var reveal := boss_panel.create_tween().set_parallel()
		reveal.tween_property(boss_panel, "modulate:a", 1.0, 0.34)
		reveal.tween_property(boss_panel, "scale", Vector2.ONE, 0.65).set_trans(Tween.TRANS_SINE)
		boss_name_label.text = boss_name
		boss_bar.value = boss_bar.max_value


func _on_boss_health_changed(current: float, maximum: float) -> void:
	boss_bar.max_value = maximum
	boss_bar.value = current


func _on_boss_phase_changed(phase: int, pattern: String, miniboss: bool) -> void:
	var prefix := "MINIJEFE · " if miniboss else ""
	boss_phase_label.text = "%sFASE %d" % [prefix, phase]
	if not pattern.is_empty():
		boss_phase_label.text += " · " + pattern.to_upper()


func _on_player_died() -> void:
	if ended:
		return
	if not bool(get_parent().get("_arena_started")):
		# Outside the boss arena, return directly to the last used altar.
		GameState.restart_level(false)
		return
	ended = true
	Sfx.stop_music()
	Sfx.play("defeat")
	GameState.save_game()
	gameover_stats.text = "ENEMIGOS VENCIDOS: %d\nTIEMPO: %s" % [GameState.kills, _format_time(GameState.game_time)]
	await get_tree().create_timer(0.35).timeout
	gameover_panel.visible = true
	get_tree().paused = true
	retry_button.grab_focus()


func _on_game_won() -> void:
	if ended:
		return
	ended = true
	Sfx.stop_music()
	get_tree().paused = true
	await GameState.present_epilogue()
	victory_stats.text = "ENEMIGOS VENCIDOS: %d\nTIEMPO: %s\nMUERTES: %d" % [
		GameState.kills,
		_format_time(GameState.game_time),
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
	if not event.is_echo() and not ended and not get_tree().paused and not GameState.transitioning and not GameState.modal_active():
		if event.is_action_pressed("potion_next"):
			GameState.select_potion(GameState.selected_potion + 1)
			Sfx.play("ui/select")
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("potion_use") or event.is_action_pressed("heal"):
			var id := 0 if event.is_action_pressed("heal") else GameState.selected_potion
			if is_instance_valid(_actor):
				_actor.start_drink(id)
			get_viewport().set_input_as_handled()
			return
	if not event.is_action_pressed("pause") or ended or GameState.transitioning or GameState.modal_active():
		return
	if options_panel.visible:
		_hide_options()
	elif pause_panel.visible:
		_resume()
	else:
		_pause()
	get_viewport().set_input_as_handled()


func _refresh_flask() -> void:
	for id in _potion_icons.size():
		var stock := GameState.potions[id]
		_potion_icons[id].modulate.a = 1.0 if stock > 0 else 0.45
		_potion_counts[id].text = "×%d" % stock
		var selected := GameState.selected_potion == id
		_potion_counts[id].modulate = GameState.POTIONS.ITEMS[id].tint if selected else UIStyle.BONE
		_potion_counts[id].modulate.a = 1.0 if selected or stock > 0 else 0.60


func _pause() -> void:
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
