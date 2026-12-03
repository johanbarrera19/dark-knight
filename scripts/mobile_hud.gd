extends Control

const SCREEN_LAYOUT := preload("res://scripts/screen_layout.gd")
const LAYOUT := preload("res://scripts/mobile_layout.gd")
const WORLD_ART := "res://Assets/world/interactions/"
const FONT := preload("res://Assets/ui/inferno/GrenzeGotisch.ttf")
const PORTRAIT_MASK := preload("res://scripts/portrait_mask.gdshader")
const PLAYER_FRAME_WIDTH := 156.0
const MIN_BOSS_FRAME_WIDTH := 174.0
const MAX_BOSS_FRAME_WIDTH := 276.0
const HERO_METER_EDGE := 232.0
const BOSS_FRAME_INSET := 76.0
const METER_GAP := 24.0
const INK := Color("#100b15")
const BONE := Color("#f4e6d6")
const GOLD := Color("#f3c78e")

var level: Node2D
var _safe := Rect2()
var _unit := 1.0
var _tick := 0.0
var _last: Array = []
var _assets: Dictionary = {}
var _potions: Array[AtlasTexture] = []
var _readout := ""
var _powers: Array[Vector3] = []
var _soul: AtlasTexture
var _hero_portrait: TextureRect
var boss_portrait: TextureRect
var _boss_name := ""
var _boss_pattern := ""
var _boss_final := false
var _boss_health := Vector2.ZERO
var _boss_fill_health := 0.0
var _boss_frame_width := MIN_BOSS_FRAME_WIDTH
var _boss_health_tween: Tween
var _boss_energy := Vector2.ZERO
var _portrait_time := 0.0
var _hurt := 0.0
var _lost := 0
var _loss_time := 0.0
var _last_health := -1.0
var _skill_icons: Dictionary = {}
var _slots: Array = []
var _weapon: Dictionary
var _weapon_icon: Texture2D
var _weapon_frame: Texture2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for key in ["portrait_frame", "meter_frame", "divider", "potion_slot", "life", "energy"]:
		_assets[key] = load(LAYOUT.ART + key + ".png") as Texture2D
	if GameState.selected_character == GameState.KNIGHT:
		_assets["energy_rael"] = LAYOUT.glyph("energy", true)
	_hero_portrait = _new_portrait("HeroPortrait", false)
	var hero := "cael" if GameState.selected_character == GameState.KAEL else "rael"
	_hero_portrait.texture = portrait_texture(hero)
	boss_portrait = _new_portrait("BossPortrait")
	boss_portrait.flip_h = true
	boss_portrait.hide()
	GameState.boss_visibility.connect(_show_boss)
	GameState.boss_health_changed.connect(_set_boss_health)
	GameState.boss_energy_changed.connect(_set_boss_energy)
	GameState.boss_phase_changed.connect(_set_boss_pattern)
	GameState.player_died.connect(func(): _show_boss(false, ""))
	for id in GameState.POTIONS.ITEMS.size():
		_potions.append(GameState.POTIONS.icon(id))
	_soul = FX.soul_icon()
	_weapon_frame = load(WORLD_ART + "panel.png")
	GameState.potions_changed.connect(queue_redraw)
	GameState.health_changed.connect(_on_health)
	GameState.weapon_changed.connect(_refresh_weapon)
	GameState.weapon_progress_changed.connect(_refresh_weapon)
	_last_health = GameState.health
	_refresh_weapon(GameState.weapon_index)
	resized.connect(refresh_layout)
	refresh_layout()


func _on_health(value: float, _maximum: float) -> void:
	if _last_health > value:
		_hurt = 0.40
	_last_health = value
	queue_redraw()


func flash_souls_lost(amount: int) -> void:
	_lost = amount
	_loss_time = 0.8
	queue_redraw()


func _refresh_weapon(_index: int) -> void:
	_weapon = GameState.get_weapon()
	_weapon_icon = LAYOUT.weapon_illustration()
	queue_redraw()


func refresh_layout() -> void:
	_safe = SCREEN_LAYOUT.safe_rect(get_viewport(), Rect2(Vector2.ZERO, size))
	_unit = LAYOUT.unit(_safe)
	_update_portrait()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		refresh_layout.call_deferred()


func _process(delta: float) -> void:
	_tick -= delta
	if not _last.is_empty() and int(_last[2]) != floori(GameState.hero_energy):
		queue_redraw()
	if _tick > 0.0:
		return
	_tick = 1.0 / 12.0
	_portrait_time = fposmod(_portrait_time + _tick * 6.0, 240.0)
	_hurt = maxf(0.0, _hurt - _tick)
	_loss_time = maxf(0.0, _loss_time - _tick)
	_update_portrait()
	var actor = level.player
	var action_tint := Color.WHITE
	if is_instance_valid(actor) and actor.state == "special":
		action_tint = actor._special.get("color", Color.WHITE)
	var state: Array = [GameState.selected_character, GameState.health, floori(GameState.hero_energy),
		GameState.souls, GameState.selected_potion, _hurt, _loss_time, _portrait_time,
		GameState.potion_cooldown, action_tint]
	_slots = GameState.skill_slots()
	_powers.clear()
	for id: String in _slots:
		if not id.is_empty() and not _skill_icons.has(id):
			_skill_icons[id] = LAYOUT.glyph(id, GameState.selected_character == GameState.KNIGHT)
		_powers.append(LAYOUT.power_state(actor, id))
		state.append(floori(_powers[-1].x))
		state.append(ceili(_powers[-1].y))
	_readout = _stage_readout()
	state.append(_readout)
	if state != _last:
		_last = state
		queue_redraw()


static func portrait_texture(id: String) -> Texture2D:
	var path := "res://Assets/ui/portraits/" + id + ".png"
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _new_portrait(node_name: String, masked := true) -> TextureRect:
	var portrait := TextureRect.new()
	portrait.name = node_name
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if masked:
		var mask := ShaderMaterial.new()
		mask.shader = PORTRAIT_MASK
		portrait.material = mask
	add_child(portrait)
	return portrait


func _set_boss_pattern(phase: int, pattern: String, _mini: bool) -> void:
	_boss_pattern = "Fase %d · %s" % [phase, pattern] if not pattern.is_empty() else ""
	queue_redraw()


func _show_boss(active: bool, display_name: String) -> void:
	_boss_pattern = ""
	_boss_name = display_name if active else ""
	_boss_final = active and GameState.boss_is_final
	if _boss_health_tween and _boss_health_tween.is_valid():
		_boss_health_tween.kill()
	_boss_health = Vector2.ZERO
	_boss_fill_health = 0.0
	_boss_frame_width = MIN_BOSS_FRAME_WIDTH
	_boss_energy = Vector2.ZERO
	boss_portrait.texture = portrait_texture(GameState.boss_portrait_id) if active else null
	boss_portrait.visible = active
	_update_portrait()
	queue_redraw()


static func _boss_width(maximum: float) -> float:
	var scale := clampf(log(maxf(maximum, 400.0) / 400.0) / log(2200.0 / 400.0), 0.0, 1.0)
	var early_width := lerpf(MIN_BOSS_FRAME_WIDTH, 244.0, scale)
	return lerpf(early_width, MAX_BOSS_FRAME_WIDTH, clampf((maximum - 2200.0) / 4600.0, 0.0, 1.0))


func _boss_health_width(view_width: float) -> float:
	var available := view_width - BOSS_FRAME_INSET - HERO_METER_EDGE - METER_GAP
	return minf(_boss_frame_width, maxf(96.0, available))


func _set_boss_health(current: float, maximum: float) -> void:
	var beginning := _boss_health.y <= 0.0
	if beginning:
		_boss_frame_width = _boss_width(maximum)
	_boss_health = Vector2(current, maximum)
	if _boss_health_tween and _boss_health_tween.is_valid():
		_boss_health_tween.kill()
	if beginning or is_equal_approx(_boss_fill_health, current):
		_update_boss_fill(current)
		return
	_boss_health_tween = create_tween()
	_boss_health_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_boss_health_tween.tween_method(_update_boss_fill, _boss_fill_health, current, 0.28)


func _update_boss_fill(value: float) -> void:
	_boss_fill_health = value
	queue_redraw()


func _set_boss_energy(current: float, maximum: float) -> void:
	_boss_energy = Vector2(current, maximum)
	queue_redraw()


func _update_portrait() -> void:
	if not _hero_portrait:
		return
	var recoil := Vector2(-2, 1) * smoothstep(0.0, 0.4, _hurt)
	_hero_portrait.position = _safe.position + (Vector2(0, 2) + recoil) * _unit
	_hero_portrait.size = Vector2(85, 85) * _unit
	boss_portrait.position = Vector2(_safe.end.x - 73 * _unit, _safe.position.y + 14 * _unit)
	boss_portrait.size = Vector2(59, 59) * _unit


func _stage_readout() -> String:
	if GameState.encounter == GameState.Encounter.DEFEATED:
		return "Fase 3/3    Guardián derrotado"
	if level._arena_started:
		return "Fase 3/3    Recinto del guardián"
	var phase: int = clampi(level.expansion.current + (1 if level.level_index >= 4 else 2), 1, 3)
	var foes: int = level.remaining.get(level.expansion.current, 0)
	if level.expansion.inside and level.expansion.current == level.expansion.zones.size():
		phase = 1 if level.level_index >= 4 else 2
	return "Fase %d/3    Enemigos restantes: %d" % [phase, foes]


func _draw() -> void:
	if _assets.is_empty() or _unit <= 0.0:
		return
	var scale := Vector2.ONE * _unit
	draw_set_transform(_safe.position, 0.0, scale)
	var actor = level.player
	var cast: bool = is_instance_valid(actor) and actor.state == "special"
	if GameState.health <= GameState.max_health() * 0.30 or _hurt > 0.0:
		var glow := maxf(0.10 + 0.12 * (1.0 + sin(_portrait_time * 0.65)), _hurt * 1.9)
		draw_arc(Vector2(42, 44), 31, 0, TAU, 48, Color(Color("#ef556e"), glow), 2, true)
	if cast:
		var power_tint: Color = actor._special.get("color", GOLD)
		for radius in [31.0, 33.0]:
			draw_arc(Vector2(42, 44), radius, _portrait_time * 0.34, _portrait_time * 0.34 + PI * 1.64,
				26, Color(power_tint, 0.50), 1.0, true)
	_meter("VIDA", "life", GameState.health, GameState.max_health(), 9)
	_meter("ENERGÍA", "energy", GameState.hero_energy, GameState.SKILLS.max_energy, 36)
	for slot in _powers.size():
		var rect := Rect2(81 + slot * 29.0, 62, 23, 23)
		_sprite("potion_slot", rect)
		var id: String = _slots[slot]
		if _skill_icons.has(id) and _skill_icons[id]:
			draw_texture_rect(_skill_icons[id], rect.grow(-2.0), false,
				Color.WHITE if _powers[slot].x > 0.0 else Color(0.6, 0.5, 0.64, 0.8))
		if _powers[slot].y > 0.0:
			_text(str(ceili(_powers[slot].y)), rect.position + Vector2(2, 18), 19, 10, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	for id in _potions.size():
		var rect := LAYOUT.potion_slot(_safe, id)
		rect = Rect2((rect.position - _safe.position) / _unit, rect.size / _unit)
		var selected := GameState.selected_potion == id
		_sprite("potion_slot", rect, Color(1.20, 1.15, 1.12) if selected else Color.WHITE)
		draw_texture_rect(_potions[id], Rect2(rect.position + Vector2(2, 3), Vector2(28, 28)), false,
			_potion_tint(id))
		_text(_potion_count(id), rect.position + Vector2(17, 28), 12, 9, BONE, HORIZONTAL_ALIGNMENT_RIGHT)

	var potion_progress := clampf(GameState.potion_cooldown / GameState.POTIONS.COOLDOWN, 0.0, 1.0)
	if potion_progress > 0.0:
		_sprite("energy", Rect2(10, 132, 102.0 * potion_progress, 2))
	draw_texture_rect(_weapon_frame, Rect2(8, 139, 158, 36), false)
	draw_texture_rect(_weapon_icon, Rect2(16, 144, 25, 25), false)
	_text(String(_weapon.name).capitalize(), Vector2(45, 153), 109, 12, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_text("%.1f daño   ·   %d alcance" % [_weapon.damage, _weapon.reach], Vector2(45, 167), 110, 10, BONE, HORIZONTAL_ALIGNMENT_LEFT)

	var width := _safe.size.x / _unit
	if not _boss_name.is_empty():
		if boss_portrait.texture:
			_sprite("portrait_frame", Rect2(width - 83, 2, 81, 86))
		_meter("VIDA", "life", _boss_health.x, _boss_health.y, 9, width,
			_boss_health_width(width), _boss_fill_health)
		if _boss_energy.y > 0.0 or _boss_final:
			_meter("ENERGÍA", "energy", _boss_energy.x, _boss_energy.y, 36, width)
		_text(_boss_name, Vector2(width - 314, 74 if _boss_energy.y > 0.0 or _boss_final else 47),
			233, 12, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)

		if not _boss_pattern.is_empty():
			_text(_boss_pattern, Vector2(width - 316, 91), 235, 11, BONE, HORIZONTAL_ALIGNMENT_RIGHT)

	if _boss_name.is_empty():
		_draw_stage(width)
	_draw_souls(width)


func _draw_stage(width: float) -> void:
	var heading_width := minf(253.0, width - 448.0)
	var heading_x := (width - heading_width) * 0.5
	var stage := String(level.data.name).to_upper()
	_text(stage, Vector2(heading_x, 15), heading_width, 13, BONE, HORIZONTAL_ALIGNMENT_CENTER)
	_sprite("divider", Rect2(heading_x, 17, heading_width, 12))
	var phase_name := ""
	if level.level_index >= 4 and level.expansion.inside:
		phase_name = String(level.expansion._section(level.expansion.current).spec.name)
	if not phase_name.is_empty():
		_text(phase_name, Vector2(width * 0.5 - 126, 38), 252, 11, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_text(_readout, Vector2(width * 0.5 - 114, 39 if phase_name.is_empty() else 52), 228, 11, BONE, HORIZONTAL_ALIGNMENT_CENTER)
	_sprite("divider", Rect2(width * 0.5 - 32, 42, 64, 7), Color("#ce826f"))

func _draw_souls(width: float) -> void:
	var balance := "Almas: %d" % GameState.souls
	var soul_width := FONT.get_string_size(balance, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var right := width - (10 if not _boss_name.is_empty() else 59)
	var top := 94.0 if not _boss_name.is_empty() else 7.0
	draw_texture_rect(_soul, Rect2(right - soul_width - 21, top, 19, 21), false)
	_text(balance, Vector2(right - soul_width, top + 15), soul_width + 1, 13, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	if _loss_time > 0.0:
		_text("−%d" % _lost, Vector2(right - 71, top + 27 - (0.8 - _loss_time) * 8), 71, 12,
			Color(Color("#cfafff"), _loss_time / 0.8), HORIZONTAL_ALIGNMENT_RIGHT)


func _potion_count(id: int) -> String:
	return str(GameState.potions[id])


func _potion_tint(id: int) -> Color:
	return Color.WHITE if GameState.potions[id] > 0 else Color(0.80, 0.76, 0.83, 0.70)


func _meter(title: String, key: String, value: float, maximum: float, y: float, right := 0.0,
		frame_width := PLAYER_FRAME_WIDTH, shown_value := -1.0) -> void:
	var mirrored := right > 0.0
	var frame_x := right - BOSS_FRAME_INSET - frame_width if mirrored else 76.0
	var title_x := right - 159 if mirrored else 81.0
	var value_x := frame_x + 8 if mirrored else 153.0
	_text(title, Vector2(title_x, y + 9), 78, 12, BONE,
		HORIZONTAL_ALIGNMENT_RIGHT if mirrored else HORIZONTAL_ALIGNMENT_LEFT)
	_text("%d / %d" % [ceili(value), roundi(maximum)], Vector2(value_x, y + 9), 71, 11, GOLD,
		HORIZONTAL_ALIGNMENT_LEFT if mirrored else HORIZONTAL_ALIGNMENT_RIGHT)
	var frame := Rect2(frame_x, y + 10, frame_width, 15)
	if is_equal_approx(frame_width, PLAYER_FRAME_WIDTH):
		_sprite("meter_frame", frame)
	else:
		_draw_extended_meter_frame(frame)
	var visible_health := value if shown_value < 0.0 else shown_value
	var progress := clampf(visible_health / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0
	if progress > 0.0:
		var art := "energy_rael" if not mirrored and key == "energy" and _assets.has("energy_rael") else key
		var tex: Texture2D = _assets[art]
		var fill_width := (frame_width - 33.0) * progress
		var fill_x := right - 92 - fill_width if mirrored else 92.0
		draw_texture_rect_region(tex, Rect2(fill_x, y + 15, fill_width, 6),
			Rect2(Vector2.ZERO, tex.get_size() * Vector2(progress, 1)))


func _draw_extended_meter_frame(frame: Rect2) -> void:
	var texture: Texture2D = _assets["meter_frame"]
	var original := texture.get_size()
	const CAP_WIDTH := 26.0
	var cap := original.x * CAP_WIDTH / PLAYER_FRAME_WIDTH
	var y := frame.position.y
	draw_texture_rect_region(texture, Rect2(frame.position.x, y, CAP_WIDTH, frame.size.y),
		Rect2(0, 0, cap, original.y))
	draw_texture_rect_region(texture, Rect2(frame.position.x + CAP_WIDTH, y, frame.size.x - 2.0 * CAP_WIDTH, frame.size.y),
		Rect2(cap, 0, original.x - 2.0 * cap, original.y))
	draw_texture_rect_region(texture, Rect2(frame.end.x - CAP_WIDTH, y, CAP_WIDTH, frame.size.y),
		Rect2(original.x - cap, 0, cap, original.y))


func _sprite(key: String, rect: Rect2, tint := Color.WHITE) -> void:
	draw_texture_rect(_assets[key], rect, false, tint)


func _text(value: String, at: Vector2, width: float, font_size: int, tint: Color, align: HorizontalAlignment) -> void:
	var font := FONT
	var measured := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if measured > width:
		font_size = maxi(7, floori(font_size * width / measured))
	draw_string_outline(font, at, value, align, width, font_size, 3, INK)
	draw_string(font, at, value, align, width, font_size, tint)

