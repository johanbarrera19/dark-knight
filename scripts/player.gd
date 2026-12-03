extends CharacterBody2D
## Caballero encapuchado del nuevo protagonista.
## Movimiento, espada, combos, guardia y técnicas de energía.

const SPEED := 220.0
const RUN_SPEED := 265.0
const DASH_EXIT_SPEED := 320.0
const ACCEL := 2000.0
const AIR_ACCEL := 1300.0
const FRICTION := 2400.0
const AIR_FRICTION := 500.0
const GRAVITY := 1500.0
const MAX_FALL := 820.0
const JUMP_VELOCITY := -610.0
const COYOTE_TIME := 0.10
const JUMP_BUFFER := 0.12
const INVULN_TIME := 0.9
const CHARGE_TIME := 0.85
enum ComboStat { WINDUP, ACTIVE, RECOVERY, DAMAGE, REACH, HEIGHT }
const RAEL_CUT_HEIGHTS := [42.0, 52.0, 54.0]
const RAEL_CUT_PATHS := [Vector2(-36, -32), Vector2(-60, -67), Vector2(-33, -22)]
const LEGACY_COMBO := [
	[1.0, 1.0, 1.0, 1.0, 1.0, 1.0],
	[0.82, 0.82, 0.82, 1.10, 1.0, 1.0],
	[0.72, 0.72, 0.72, 1.25, 1.0, 1.0],
]
const COMBO_BUFFER := 0.20
const RAEL_COMBO_BUFFER := 0.28
const SKILL_ENERGY := preload("res://scripts/skill_energy.gd")
const RECHARGE_AURA := preload("res://scripts/recharge_aura.gd")
const SKILL_WAVE := preload("res://scripts/skill_wave.gd")
const POWER_SPRITE := preload("res://scripts/power_sprite.gd")
const STRIKE := preload("res://scripts/combat_strike.gd")

const RAEL_CHARGE_GLOW := Color("#e13a40")
const RAEL_WALK_STRIDE := 102.0
const RAEL_RUN_STRIDE := 116.0
var _gait_phase := 0.0

const SPRITE_SCALE := 0.40
const SPRITE_BASE_Y := -48.0

const SHADOW_TEX := preload("res://Assets/fx/shadow.png")
const LIGHT_TEX := preload("res://Assets/fx/light.png")
const SWORD_FRAMES := preload("res://Assets/player_new/espada/frames.tres")
const SWORD_DRINK_POSE := preload("res://Assets/player_new/espada/drink_pose.png")

var facing := 1
var slow_time := 0.0
var _drink_id := -1
var _drink_remaining := 0.0
var _flask: Sprite2D
var _ward_glimmer := 0.0
var _ward_aura: Sprite2D
var state := "normal"  # normal, attack, special, charge, block, hurt, dead
var attack_phase := ""
var attack_kind := "normal"
var attack_variant := 0
var attack_timer := 0.0
var attack_hits: Dictionary = {}
var attack_cooldown := 0.0
var strike_damage := 0.0
var strike_knockback := 0.0
var combo_index := 0
var combo_window := 0.0
var attack_buffer := 0.0
var charge_timer := 0.0
var charge_ratio := 0.0
var _charge_device := -1
var invuln := 0.0
var hurt_timer := 0.0
var coyote := 0.0
var jump_buffer := 0.0
var dead := false
var shake_time := 0.0
var shake_power := 0.0
var was_on_floor := false
var anim_time := 0.0
var land_squash := 0.0
var turn_squash := 0.0
var hit_jitter := 0.0
var prev_facing := 1
var lean := 0.0
var bob := 0.0
var visual_push := 0.0
var charge_fx_timer := 0.0
var skill_energy := SKILL_ENERGY.new()
var _power_textures: Dictionary = {}
var _power_preparation: Sprite2D
var _skills: Dictionary
var _special: Dictionary = {}
var _special_rank := 0
var _special_hit := 0
var _special_direction := 1
var _special_damage := 0.0
var _special_sound := ""
var _queued_spell := -1
var _spell_buffer := 0.0
var _special_shape := RectangleShape2D.new()
var _combo_step: Array = []
var _aerial := false
var dodge_guard := 0.0
var crouching := false
var _recharge_left := 0.0
var _recharge_start_energy := 0.0
const RECHARGE_TIME := 3.0
const RECHARGE_AMOUNT := 34.0
const RECHARGE_CANCEL_HELD := ["move_left", "move_right", "run", "block", "crouch"]
const RECHARGE_CANCEL_PRESSED := ["jump", "dash", "attack", "charge_attack"]
var _recharge_input := 0.0
var _recharge_aura
var _dash_remaining := 0.0
var _dash_cooldown := 0.0
@onready var body: CollisionShape2D = $Body

var sprite: AnimatedSprite2D
var attack_area: Area2D
var attack_shape: CollisionShape2D
var camera: Camera2D
var light: PointLight2D
var charge_light: PointLight2D


func _ready() -> void:
	GameState.controller.controller_disconnected.connect(_controller_disconnected)
	add_to_group("player")
	_skills = GameState.SKILLS.for_hero(GameState.selected_character)
	for id in _skills:
		_power_textures[id] = POWER_SPRITE.atlas(GameState.selected_character, id)
	_power_textures["recharge"] = POWER_SPRITE.atlas(GameState.selected_character, "recharge")
	z_index = 2
	sprite = $Sprite
	sprite.frame_changed.connect(_gait_contact)
	attack_area = $AttackArea
	attack_shape = $AttackArea/Shape
	camera = $Camera
	light = $Light
	charge_light = get_node_or_null("ChargeLight")
	attack_shape.shape = attack_shape.shape.duplicate()
	body.shape = body.shape.duplicate()
	sprite.sprite_frames = SWORD_FRAMES
	_install_recharge_clips()
	sprite.position = Vector2(0, SPRITE_BASE_Y)
	sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	sprite.play("idle")
	if not has_node("Shadow"):
		_add_shadow()
	light.texture = LIGHT_TEX
	light.energy = 0.75
	light.color = Color(1.0, 0.85, 0.62)
	light.texture_scale = 0.9
	if charge_light != null:
		charge_light.texture = LIGHT_TEX
		charge_light.color = RAEL_CHARGE_GLOW if GameState.selected_character == GameState.KNIGHT else Color(0.55, 0.25, 1.0)
		charge_light.energy = 0.0
		charge_light.texture_scale = 0.8
	GameState.shake_requested.connect(_on_shake)
	GameState.health_changed.emit(GameState.health, GameState.max_health())


func _add_shadow() -> void:
	var shadow := Sprite2D.new()
	shadow.name = "Shadow"
	shadow.texture = SHADOW_TEX
	shadow.position = Vector2(0, 2)
	shadow.scale = Vector2(0.95, 0.75)
	shadow.modulate = Color(0, 0, 0, 0.5)
	shadow.z_index = -2
	add_child(shadow)


# ---------------------------------------------------------------- main loop
func _input(event: InputEvent) -> void:
	if state != "recharge":
		return
	for action in RECHARGE_CANCEL_HELD + RECHARGE_CANCEL_PRESSED + GameState.SKILLS.ACTIONS:
		if event.is_action_pressed(action, false, true):
			_cancel_recharge()
			return


func _physics_process(delta: float) -> void:
	if dead:
		_dead_process(delta)
		return

	invuln = maxf(0.0, invuln - delta)
	dodge_guard = maxf(0.0, dodge_guard - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	skill_energy.tick(delta)
	_recharge_input = 0.35 if Input.is_action_just_pressed("recharge_energy") else maxf(0,_recharge_input-delta)
	_spell_buffer = maxf(0,_spell_buffer-delta)
	for slot in GameState.SKILLS.ACTIONS.size():
		if Input.is_action_just_pressed(GameState.SKILLS.ACTIONS[slot]):
			_queued_spell = slot
			_spell_buffer = 0.55
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	combo_window = maxf(0.0, combo_window - delta)
	if combo_window <= 0.0 and state != "attack":
		combo_index = 0
	attack_buffer = maxf(0.0, attack_buffer - delta)
	charge_fx_timer = maxf(0.0, charge_fx_timer - delta)
	anim_time += delta
	land_squash = move_toward(land_squash, 0.0, delta * 5.5)
	turn_squash = maxf(0.0, turn_squash - delta * 9.0)
	hit_jitter = maxf(0.0, hit_jitter - delta * 7.0)

	if state == "hurt":
		hurt_timer -= delta
		if hurt_timer <= 0.0:
			state = "normal"

	if state == "attack" and attack_kind == "normal" and Input.is_action_just_pressed("attack"):
		attack_buffer = RAEL_COMBO_BUFFER if _is_rael_swing() else COMBO_BUFFER

	if state != "drink" and is_instance_valid(_flask) and _flask.visible:
		_flask.hide()
	if is_instance_valid(_ward_aura):
		_ward_aura.visible = GameState.potion_ward > 0.0
	if GameState.potion_ward > 0.0:
		_update_ward_aura()
		_ward_glimmer -= delta
		if _ward_glimmer <= 0.0:
			_ward_glimmer = 0.24
			FX.spark(get_parent(), global_position + Vector2(randf_range(-16, 16), randf_range(-62, -16)), GameState.POTIONS.ITEMS[2].tint, 2)
	if state == "recharge" and _recharge_interrupted():
		_cancel_recharge()
	if state == "drink":
		_update_drink(delta)
	elif state == "recharge":
		_update_recharge(delta)
	elif state == "attack":
		_update_attack(delta)
	elif state == "special":
		_update_special(delta)
	elif state == "charge":
		_update_charge(delta)
	else:
		_handle_move(delta)

	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)

	slow_time = maxf(0.0, slow_time - delta)
	if slow_time > 0.0:
		velocity.x = clampf(velocity.x, -145.0, 145.0)
	var was_falling := velocity.y > 145.0
	move_and_slide()
	var floor_now := is_on_floor()
	if floor_now and not was_on_floor:
		land_squash = 1.0
		FX.dust(get_parent(), global_position + Vector2(0, -4), 5)
		if was_falling:
			Sfx.hero("land", global_position, 1)
			_foot_contact(false, -5.0)
			if state == "normal" and GameState.selected_character == GameState.KNIGHT:
				_fit_clip("land", 0.16)
	was_on_floor = floor_now
	_update_visuals(delta)


func _gait_contact() -> void:
	if state != "normal" or dead or not is_on_floor() or absf(velocity.x) < 25.0:
		return
	if sprite.animation not in [&"walk", &"run"]:
		return
	var frames := sprite.sprite_frames.get_frame_count(sprite.animation)
	if sprite.frame == 1 or sprite.frame == floori(frames * .5) + 1:
		_foot_contact(sprite.animation == &"run")


func _foot_contact(running: bool, gain := 0.0) -> void:
	var material := "stone"
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_normal().dot(up_direction) > 0.71:
			material = Sfx.surface(hit.get_collider())
			break
	Sfx.hero("steps/%s/%s" % [material, "run" if running else "walk"], global_position, 1, gain)


func start_drink(id: int) -> bool:
	if dead or state != "normal" or not is_on_floor() or crouching or not GameState.can_drink(id):
		return false
	state = "drink"
	_drink_id = id
	_drink_remaining = GameState.POTIONS.DRINK_TIME
	if not is_instance_valid(_flask):
		_flask = Sprite2D.new()
		_flask.z_index = 2
		_flask.scale = Vector2.ONE * 0.31
		add_child(_flask)
	_flask.texture = GameState.POTIONS.icon(id)
	_flask.position = Vector2(facing * 24, -24)
	_flask.rotation = 0.0
	_flask.show()
	_add_drink_clip()
	_fit_clip("drink_potion", _drink_remaining)
	Sfx.hero("drink", global_position, 2)
	return true


func _add_drink_clip() -> void:
	if sprite.sprite_frames.has_animation("drink_potion"):
		return
	# Keep every texture in its original hero canvas and pivot.
	var frames := sprite.sprite_frames.duplicate() as SpriteFrames
	frames.add_animation("drink_potion")
	frames.set_animation_loop("drink_potion", false)
	if GameState.selected_character == GameState.KNIGHT:
		var idle := frames.get_frame_texture("idle", 0)
		frames.add_frame("drink_potion", idle, 2.0)
		frames.add_frame("drink_potion", SWORD_DRINK_POSE, 5.0)
		frames.add_frame("drink_potion", idle)
		sprite.sprite_frames = frames
		return
	for key in [["idle",0,1.0],["weapon_guard",0,1.0],["weapon_guard",2,4.0],["guard_recovery",0,1.0],["idle",0,1.0]]:
		var clip: String = key[0] if frames.has_animation(key[0]) else "block"
		var frame := mini(int(key[1]), frames.get_frame_count(clip) - 1)
		frames.add_frame("drink_potion", frames.get_frame_texture(clip, frame), key[2])
	sprite.sprite_frames = frames


func _update_drink(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 1250.0 * delta)
	_drink_remaining = maxf(0.0, _drink_remaining - delta)
	var progress := 1.0 - _drink_remaining / GameState.POTIONS.DRINK_TIME
	var lifted := smoothstep(0.0, 0.38, progress) * (1.0 - smoothstep(0.74, 1.0, progress))
	var kael := GameState.selected_character == GameState.KAEL
	var mouth := Vector2(4, -47) if kael else Vector2(8, -59)
	_flask.position = Vector2(facing * lerpf(24.0, mouth.x, lifted), lerpf(-24.0, mouth.y, lifted))
	_flask.rotation = facing * lerpf(-0.18, -1.05, lifted)
	if _drink_remaining > 0.0:
		return
	if GameState.drink_potion(_drink_id):
		var tint: Color = GameState.POTIONS.ITEMS[_drink_id].tint
		FX.spark(get_parent(), global_position + Vector2(0, -49), tint, 18)
		FX.invocation(get_parent(), global_position + Vector2(0, -34), [5, 0, 3][_drink_id], 67, 0.38)
		Sfx.hero(["heal", "recharge", "ward"][_drink_id], global_position, 3)
	_flask.hide()
	state = "normal"


func _update_ward_aura() -> void:
	if not is_instance_valid(_ward_aura):
		_ward_aura = Sprite2D.new()
		_ward_aura.texture = LIGHT_TEX
		_ward_aura.position = Vector2(0, -35)
		_ward_aura.scale = Vector2(66, 94) / LIGHT_TEX.get_size()
		_ward_aura.z_index = -1
		var glow := CanvasItemMaterial.new()
		glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_ward_aura.material = glow
		add_child(_ward_aura)
	var alpha := minf(1.0, GameState.potion_ward) * (0.29 + 0.08 * sin(anim_time * 7.0))
	_ward_aura.modulate = Color(GameState.POTIONS.ITEMS[2].tint, alpha)


func _handle_move(delta: float) -> void:
	if state == "hurt":
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
		return

	var on_floor := is_on_floor()
	var wants_low := on_floor and Input.is_action_pressed("crouch")
	if wants_low != crouching and (wants_low or not test_move(global_transform,Vector2.UP * 26.0)):
		crouching = wants_low
		Sfx.hero("crouch", global_position, 1, 0.0 if crouching else -4.0)
		body.shape.size.y = 44.0 if crouching else 70.0
		body.position.y = -body.shape.size.y * 0.5
		if not crouching and GameState.selected_character == GameState.KNIGHT:
			_fit_clip("crouch_release", 0.13)
	if state == "dash":
		_dash_remaining -= delta
		if _dash_remaining > 0 and not is_on_wall():
			return
		state = "normal"
		dodge_guard = 0
		velocity.x = clampf(velocity.x,-DASH_EXIT_SPEED,DASH_EXIT_SPEED)
	if on_floor and _dash_cooldown <= 0 and Input.is_action_just_pressed("dash"):
		var direction := GameState.controller.movement()
		if absf(direction) > 0.01:
			facing = 1 if direction > 0 else -1
		var has_dash := sprite.sprite_frames.has_animation("dash")
		var nimble := has_dash and GameState.selected_character == GameState.KAEL
		state = "dash"
		_dash_remaining = 0.16 if nimble else 0.20
		_dash_cooldown = 0.39 if nimble else 0.55
		dodge_guard = 0.085 if nimble else 0.10
		velocity.x = facing * (430.0 if nimble else 355.0)
		combo_index = 0
		combo_window = 0
		attack_buffer = 0
		jump_buffer = 0
		_fit_clip("dash" if has_dash else "run", _dash_remaining)
		Sfx.hero("dash", global_position, 3)
		return
	if on_floor:
		coyote = COYOTE_TIME
	else:
		coyote = maxf(0.0, coyote - delta)

	if Input.is_action_just_pressed("jump"):
		jump_buffer = JUMP_BUFFER
	else:
		jump_buffer = maxf(0.0, jump_buffer - delta)

	var axis := GameState.controller.movement()
	if absf(axis) > 0.01:
		facing = 1 if axis > 0.0 else -1

	if Input.is_action_pressed("block") and on_floor:
		if state != "block":
			_play("weapon_guard" if sprite.sprite_frames.has_animation("weapon_guard") else "block",true)
			Sfx.hero("guard", global_position, 2)
		elif GameState.selected_character == GameState.KNIGHT and sprite.animation in [&"weapon_guard", &"guard_impact"] and not sprite.is_playing():
			_play("guard_hold")
		elif sprite.animation == &"guard_impact" and not sprite.is_playing():
			# Return to the raised weapon after recoil, without restarting the entry.
			_play("weapon_guard" if sprite.sprite_frames.has_animation("weapon_guard") else "block", true)
			if sprite.animation == &"weapon_guard":
				sprite.frame = sprite.sprite_frames.get_frame_count("weapon_guard") - 1
		state = "block"
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		return
	elif state == "block":
		if sprite.sprite_frames.has_animation("guard_recovery"):
			state = "guard_recovery"
			attack_timer = 0.22 if GameState.selected_character == GameState.KNIGHT else 0.17
			_fit_clip("guard_recovery",attack_timer)
		elif sprite.sprite_frames.has_animation("block"):
			state = "guard_recovery"
			attack_timer = 0.18
			sprite.frame = sprite.sprite_frames.get_frame_count("block") - 1
			sprite.play_backwards("block")
		else:
			state = "normal"
	elif state == "guard_recovery":
		attack_timer -= delta
		if attack_timer > 0:
			return
		state = "normal"

	if on_floor and _recharge_input > 0.0 and not _recharge_interrupted() and skill_energy.energy < GameState.SKILLS.max_energy:
		_recharge_input = 0.0
		state = "recharge"
		_recharge_left = RECHARGE_TIME
		_recharge_start_energy = skill_energy.energy
		_fit_clip("recharge_entry", 0.52)
		if is_instance_valid(_recharge_aura):
			_recharge_aura.queue_free()
		_recharge_aura = RECHARGE_AURA.new()
		_recharge_aura.texture = _power_textures["recharge"]
		add_child(_recharge_aura)
		Sfx.recharge(_recharge_aura)
		return

	if Input.is_action_just_pressed("attack") and (attack_cooldown <= 0.0 or combo_window > 0.0):
		if combo_window > 0.0:
			combo_index += 1
		else:
			combo_index = 0
		combo_window = 0.0
		_try_jump(on_floor)
		_begin_attack(false)
		_update_movement(delta, axis, on_floor, 0.75)
		return

	if attack_cooldown <= 0.0 and _poll_special():
		return

	if Input.is_action_just_pressed("charge_attack") and attack_cooldown <= 0.0 and skill_energy.energy >= GameState.SKILLS.CHARGED_COST:
		_begin_charge()
		return

	_try_jump(on_floor)
	_update_movement(delta, axis, on_floor)


func _try_jump(on_floor: bool) -> void:
	if jump_buffer > 0.0 and not crouching and (on_floor or coyote > 0.0):
		velocity.y = JUMP_VELOCITY
		jump_buffer = 0.0
		coyote = 0.0
		land_squash = -0.7
		Sfx.hero("jump", global_position, 1)
		FX.dust(get_parent(), global_position + Vector2(0, -4), 6)
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= 0.45


func _update_movement(delta: float, axis: float, on_floor: bool, speed_scale := 1.0) -> void:
	var w: Dictionary = GameState.get_weapon()
	var target_speed := 0.0
	if crouching:
		velocity.x = move_toward(velocity.x, 0.0, (FRICTION + ACCEL) * delta)
		return
	if GameState.controller.running(axis):
		target_speed = RUN_SPEED * float(w.run_mult)
	else:
		target_speed = SPEED * float(w.move_mult)
	target_speed *= absf(axis) * speed_scale
	var target := signf(axis) * target_speed
	if absf(axis) > 0.01:
		velocity.x = move_toward(velocity.x, target, (ACCEL if on_floor else AIR_ACCEL) * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, (FRICTION if on_floor else AIR_FRICTION) * delta)


# ---------------------------------------------------------------- attacks
func _is_rael_swing() -> bool:
	return attack_kind == "normal" and GameState.selected_character == GameState.KNIGHT


func _begin_attack(charged: bool = false) -> void:
	var w: Dictionary = GameState.get_weapon()
	state = "attack"
	attack_kind = "charged" if charged else "normal"
	attack_variant = 0 if charged else combo_index
	_aerial = not charged and (not is_on_floor() or velocity.y < 0.0)
	var sequence: Array = w.get("sequence", LEGACY_COMBO)
	_combo_step = sequence[attack_variant]
	attack_phase = "windup"
	attack_timer = float(w.charged_windup) if charged else float(w.windup) * float(_combo_step[ComboStat.WINDUP])
	if _aerial:
		attack_timer *= 0.82
	attack_hits.clear()
	velocity.x *= 0.65 if _aerial else 0.2
	_configure_attack_area(w, charged)
	if _is_rael_swing() and attack_variant == 1 and sprite.animation == &"attack_link":
		_fit_clip("combo2_link_windup", attack_timer)
	elif _is_rael_swing() and attack_variant == 2 and sprite.animation == &"combo2_link":
		_fit_clip("combo3_link_windup", attack_timer)
	else:
		_play_phase("windup", true)


func _configure_attack_area(w: Dictionary, charged: bool) -> void:
	var reach := float(w.charged_reach) if charged else float(w.reach)
	var height := float(w.charged_height) if charged else float(w.attack_height)
	if not charged:
		reach *= float(_combo_step[ComboStat.REACH])
		height *= float(_combo_step[ComboStat.HEIGHT])
	var rect := attack_shape.shape as RectangleShape2D
	rect.size = Vector2(reach, height)
	attack_area.position = Vector2((reach * 0.5 + 8.0) * facing, -30.0 if _aerial and not charged else -44.0)
	if _is_rael_swing():
		rect.size.y = RAEL_CUT_HEIGHTS[attack_variant]
		_track_rael_cut(0.0)


func _track_rael_cut(progress: float) -> void:
	var path: Vector2 = RAEL_CUT_PATHS[attack_variant]
	attack_area.position.y = lerpf(path.x, path.y, progress) + (14.0 if _aerial else 0.0)


func _update_attack(delta: float) -> void:
	var w: Dictionary = GameState.get_weapon()
	var quick := _is_rael_swing()
	var mobile_attack := attack_kind == "normal"
	if mobile_attack:
		var on_floor := is_on_floor()
		if Input.is_action_just_pressed("jump"):
			jump_buffer = JUMP_BUFFER
		else:
			jump_buffer = maxf(0.0, jump_buffer - delta)
		coyote = COYOTE_TIME if on_floor else maxf(0.0, coyote - delta)
		_try_jump(on_floor)
		_update_movement(delta, GameState.controller.movement(), on_floor, 0.75)
	attack_timer -= delta
	match attack_phase:
		"windup":
			if not mobile_attack:
				velocity.x = move_toward(velocity.x, 0.0, 1800.0 * delta)
			if attack_timer <= 0.0:
				var remaining := attack_timer if quick else 0.0
				attack_phase = "active"
				attack_timer = float(w.charged_active) if attack_kind == "charged" else float(w.active) * float(_combo_step[ComboStat.ACTIVE])
				_play_phase("active", true)
				attack_timer += remaining
				_perform_strike()
		"active":
			if not quick or attack_timer > 0.0:
				if quick:
					var window := float(w.active) * float(_combo_step[ComboStat.ACTIVE])
					_track_rael_cut(clampf(1.0 - attack_timer / window, 0.0, 1.0))
				_check_hits(strike_damage, strike_knockback, w.color)
			if attack_timer <= 0.0:
				var remaining := attack_timer if quick else 0.0
				attack_phase = "recovery"
				attack_timer = float(w.charged_recovery) if attack_kind == "charged" else float(w.recovery) * float(_combo_step[ComboStat.RECOVERY])
				if quick and attack_buffer > 0.0 and attack_variant < 2:
					_fit_clip("attack_link" if attack_variant == 0 else "combo2_link", attack_timer)
				else:
					_play_phase("recovery", true)
				attack_timer += remaining
		"recovery":
			if not mobile_attack:
				velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
			if attack_timer <= 0.0:
				var remaining := attack_timer
				_end_attack()
				if quick and state == "attack":
					attack_timer += remaining


func _current_damage(w: Dictionary) -> float:
	if attack_kind == "charged":
		return float(w.damage) * (GameState.SKILLS.CHARGED_MULTIPLIER + 0.20 * charge_ratio)
	return float(w.damage) * float(_combo_step[ComboStat.DAMAGE])


func _current_knockback(w: Dictionary) -> float:
	if attack_kind == "charged":
		return float(w.charged_knockback)
	return float(w.knockback) * (1.12 if _combo_step[ComboStat.DAMAGE] >= 1.28 else 1.0)


func _perform_strike() -> void:
	var w: Dictionary = GameState.get_weapon()
	var charged := attack_kind == "charged"
	var dmg := _current_damage(w)
	var knock := _current_knockback(w)
	strike_damage = dmg
	strike_knockback = knock
	_play_weapon_sound()
	var weapon_origin := global_position + Vector2(0, attack_area.position.y)
	var wall := STRIKE.terrain_between(get_world_2d().direct_space_state, weapon_origin, attack_area.global_position)
	if not wall.is_empty():
		Sfx.play_at("combat/stone", wall.position, 2, -4.0)
	_check_hits(dmg, knock, w.color)
	var scale_mult := float(w.slash_scale)
	if charged:
		scale_mult *= 1.55
	elif attack_variant > 0:
		scale_mult *= 1.0 + 0.12 * attack_variant
	if _show_melee_slash():
		var tilt := -0.22
		var slash_y := -33.0 if _aerial else -52.0
		if _is_rael_swing():
			tilt = [0.0, -0.64, 0.72][attack_variant]
			slash_y = attack_area.position.y
		FX.slash(
			get_parent(),
			global_position + Vector2(facing * (24.0 + 7.0 * attack_variant), slash_y),
			facing,
			w.color,
			scale_mult * (0.60 if _aerial else 1.0), tilt,
			0.56 if GameState.selected_character == GameState.KNIGHT else 1.0
		)
	if not charged and _combo_step[ComboStat.DAMAGE] >= 1.28:
		FX.spark(get_parent(), global_position + Vector2(facing * 43.0, -39.0), w.color, 7)
		if GameState.selected_character == GameState.KNIGHT:
			GameState.shake(3.5)
	if charged:
		FX.spark(get_parent(), global_position + Vector2(facing * 34.0, -54.0), w.color, 18)
		GameState.shake(4.0)


func _show_melee_slash() -> bool:
	return true


func _check_hits(damage: float, knockback: float, color: Color) -> void:
	var center := attack_area.global_position
	var rectangle := attack_shape.shape as RectangleShape2D
	for overlap in STRIKE.targets(get_world_2d().direct_space_state, center, rectangle):
		var target: Node2D = overlap.collider
		var prior_hp := float(target.get("hp")) if target.is_in_group("enemies") else 0.0
		var heavy := attack_kind == "charged" or float(_combo_step[ComboStat.DAMAGE]) >= 1.25
		if STRIKE.hit(get_parent(), overlap.collider, global_position, damage, knockback * facing, color, attack_hits, heavy):
			if attack_kind == "normal" and prior_hp > 0 and prior_hp > float(target.get("hp")):
				skill_energy.restore(5.0)
			GameState.shake(4.0 if heavy else 2.0)
			if _is_rael_swing():
				GameState.hitstop(0.027 if heavy else 0.010)
			else:
				GameState.hitstop(0.042 if heavy else 0.018)


func _end_attack() -> void:
	var w: Dictionary = GameState.get_weapon()
	state = "normal"
	attack_phase = ""
	sprite.speed_scale = 1.0
	attack_cooldown = 0.025 if _is_rael_swing() else 0.06
	var sequence: Array = w.get("sequence", LEGACY_COMBO)
	var can_chain := attack_kind == "normal" and combo_index + 1 < sequence.size()
	if can_chain:
		combo_window = float(w.combo_window)
	else:
		combo_window = 0.0
		combo_index = 0
	var chain := attack_buffer > 0.0 and can_chain
	attack_buffer = 0.0
	if chain:
		combo_index += 1
		combo_window = 0.0
		_begin_attack(false)


func _phase_anim(phase: String) -> String:
	var suffix := phase
	if phase == "active":
		suffix = "strike"
	elif phase == "windup":
		suffix = "windup"
	else:
		suffix = "recovery"
	if attack_kind == "charged":
		if GameState.selected_character == GameState.KAEL:
			return "combo4_" + suffix
		return "charged_" + suffix
	match attack_variant:
		1:
			return "combo2_" + suffix
		2:
			return "combo3_" + suffix
		3:
			return "combo4_" + suffix
		_:
			return "attack_" + suffix


func _play_phase(phase: String, _force: bool = false) -> void:
	# The first active frame is the contact pose and starts on the impact tick.
	_fit_clip(_phase_anim(phase), attack_timer)


func _fit_clip(animation: String, duration: float) -> void:
	var frames := sprite.sprite_frames
	if not frames.has_animation(animation):
		return
	_play(animation, true)
	var weight := 0.0
	for index in frames.get_frame_count(animation):
		weight += frames.get_frame_duration(animation, index)
	sprite.speed_scale = weight / (frames.get_animation_speed(animation) * duration)


func _play_weapon_sound() -> void:
	var cue := "combo_%d" % (attack_variant + 1)
	if attack_kind == "charged":
		cue = "charged"
	elif _aerial:
		cue = "aerial"
	Sfx.hero(cue, global_position, 3)


# ---------------------------------------------------------------- techniques
func _update_recharge(delta: float) -> void:
	velocity.x = move_toward(velocity.x,0.0,FRICTION*delta)
	var elapsed := minf(delta, _recharge_left)
	_recharge_left -= elapsed
	skill_energy.restore(RECHARGE_AMOUNT * elapsed / RECHARGE_TIME)
	var katana := GameState.selected_character == GameState.KAEL
	var tint := Color("#9b63ed") if katana else RAEL_CHARGE_GLOW
	if is_instance_valid(_recharge_aura):
		_recharge_aura.charge_progress = clampf(1.0 - _recharge_left / RECHARGE_TIME, 0.0, 1.0)
	if sprite.animation == &"recharge_entry" and not sprite.is_playing():
		_play("recharge_hold", true)
	if charge_light:
		charge_light.color = tint
		charge_light.energy = 0.16 + (1.0-_recharge_left / RECHARGE_TIME)*0.48
	if _recharge_left <= 0.0 or skill_energy.energy >= GameState.SKILLS.max_energy:
		skill_energy.energy = maxf(skill_energy.energy, _recharge_start_energy + RECHARGE_AMOUNT)
		state = "normal"
		_stop_recharge_visual(true)
		_fit_clip("recharge_release", 0.30)
		Sfx.hero("heal", global_position, 3, -6.0)


func _recharge_interrupted() -> bool:
	if not is_on_floor() or absf(GameState.controller.movement()) > 0.01:
		return true
	for action in RECHARGE_CANCEL_HELD:
		if Input.is_action_pressed(action):
			return true
	for action in RECHARGE_CANCEL_PRESSED + GameState.SKILLS.ACTIONS:
		if Input.is_action_just_pressed(action):
			return true
	return false


func _cancel_recharge() -> void:
	if state != "recharge":
		return
	state = "normal"
	_recharge_input = 0.0
	_recharge_left = 0.0
	_stop_recharge_visual()
	_play("idle", true)


func _stop_recharge_visual(finished := false) -> void:
	if charge_light:
		charge_light.energy = 0.0
	if is_instance_valid(_recharge_aura):
		_recharge_aura.get_node("RechargeSound").stop()
		if finished:
			_recharge_aura.release()
		else:
			_recharge_aura.hide()
			_recharge_aura.queue_free()
		_recharge_aura = null


func _install_recharge_clips() -> void:
	if sprite.sprite_frames.has_animation("recharge_entry"):
		return
	# Use frames from the equipped hero's own canvas; their pivot and proportions
	# remain identical for every entry, hold and exit pose.
	var frames := sprite.sprite_frames.duplicate(true) as SpriteFrames
	const SOURCE := &"idle"
	var count := frames.get_frame_count(SOURCE)
	for clip in ["recharge_entry", "recharge_hold", "recharge_release"]:
		if frames.has_animation(clip):
			frames.remove_animation(clip)
		frames.add_animation(clip)
		frames.set_animation_speed(clip, 7.0)
		frames.set_animation_loop(clip, clip == "recharge_hold")
	var idle := frames.get_frame_texture("idle", 0)
	frames.add_frame("recharge_entry", idle)
	for index in [0, 1, 2]:
		frames.add_frame("recharge_entry", frames.get_frame_texture(SOURCE, mini(index, count - 1)))
	for index in [1, 2, 1, 0]:
		frames.add_frame("recharge_hold", frames.get_frame_texture(SOURCE, mini(index, count - 1)))
	for index in [2, 1, 0]:
		frames.add_frame("recharge_release", frames.get_frame_texture(SOURCE, mini(index, count - 1)))
	frames.add_frame("recharge_release", idle)
	sprite.sprite_frames = frames


func _poll_special() -> bool:
	if _spell_buffer > 0 and _queued_spell >= 0:
		var id: String = GameState.skill_slots()[_queued_spell]
		_spell_buffer = 0
		return _begin_special(id)
	return false


func _begin_special(id: String) -> bool:
	if state != "normal":
		return false
	if not _skills.has(id):
		return false
	var rank := GameState.skill_rank(id)
	var skill := GameState.SKILLS.at_rank(_skills[id], rank)
	if (skill.get("floor", false) and not is_on_floor()) or not skill_energy.spend(id, skill):
		return false
	if jump_buffer > 0 and is_on_floor() and not skill.get("floor",false):
		velocity.y = JUMP_VELOCITY
		jump_buffer = 0.0
	state = "special"
	_special = skill
	_special_sound = id
	_special_rank = rank + 1
	_special_direction = facing
	_special_hit = 0
	_special_damage = float(GameState.get_weapon().damage) * float(skill.damage)
	combo_index = 0
	combo_window = 0.0
	attack_buffer = 0.0
	attack_phase = "windup"
	attack_timer = skill.windup
	_fit_clip(skill.poses[0], attack_timer)
	_power_preparation = POWER_SPRITE.flash(self, _power_textures[id], global_position + Vector2(facing * 19, -41),
		64.0, facing, attack_timer, 0, 4, .72)
	if charge_light != null:
		charge_light.color = skill.color
		charge_light.energy = 0.72 if _special_rank < 3 else 0.96
		charge_light.texture_scale = 0.9
	Sfx.power(id, "gather", global_position, 2, -2.0)
	return true


func _update_special(delta: float) -> void:
	attack_timer -= delta
	if Input.is_action_just_pressed("jump") and is_on_floor() and not _special.get("floor",false):
		velocity.y = JUMP_VELOCITY
	if attack_phase == "active" and is_on_floor() and _special.has("advance"):
		velocity.x = float(_special.get("advance", 0.0)) * facing
	else:
		var drift := 0.0 if _special.get("floor",false) else GameState.controller.movement() * SPEED * 0.65
		velocity.x = move_toward(velocity.x, drift, 1900.0 * delta)
	if attack_timer > 0.0:
		return
	if attack_phase == "recovery":
		if not _special.has("range"):
			Sfx.power(_special_sound, "fade", global_position, 1, -5.0)
		_cancel_special()
		attack_cooldown = 0.08
	elif _special_hit < int(_special.hits):
		attack_phase = "active"
		attack_timer = _special.interval
		if _special_hit + 1 == int(_special.hits):
			attack_timer = float(_special.get("finisher_interval", attack_timer))
		if _special.get("turn", false):
			facing = _special_direction if _special_hit == 0 else -_special_direction
		_fit_clip(_special.poses[mini(_special_hit + 1, _special.poses.size() - 2)], attack_timer)
		_special_hit += 1
		_special_impact()
	else:
		attack_phase = "recovery"
		attack_timer = _special.recovery
		facing = _special_direction
		_fit_clip(_special.poses.back(), attack_timer)


func _special_impact() -> void:
	var tint: Color = _special.color
	var extent: Vector2 = _special.size
	var grounded: bool = _special.get("floor", false)
	if grounded and not is_on_floor():
		return
	var origin := global_position + Vector2(0, float(_special.get("y", -36.0)))
	var world := get_world_2d().direct_space_state
	var contact_point := origin + Vector2(facing * 21, 0)
	if _special.has("blade_contact"):
		var blade: Vector2 = _special.blade_contact
		contact_point = origin + Vector2(facing * blade.x, blade.y)
		if not STRIKE.terrain_between(world, origin, contact_point).is_empty():
			contact_point = origin
	if is_instance_valid(_power_preparation):
		_power_preparation.queue_free()
		_power_preparation = null
	var art: Texture2D = _power_textures[_special_sound]
	Sfx.play_at("characters/skills/" + String(_special.get("sound", _special_sound)), origin, 3)
	if _special.has("range"):
		var wave := SKILL_WAVE.new()
		wave.audio_id = _special_sound
		wave.art = art
		wave.direction = facing
		wave.distance = _special.range
		wave.damage = _special_damage
		wave.color = tint
		wave.extent = extent
		wave.rank = _special_rank
		wave.stop_on_hit = _special.get("stop_on_hit", false)
		var launch := contact_point if _special.has("blade_contact") and not wave.stop_on_hit else origin
		wave.position = (get_parent() as Node2D).to_local(launch)
		get_parent().add_child(wave)
		POWER_SPRITE.flash(get_parent(), art, launch - Vector2(facing * 12, 0),
			66.0, facing, .14, 3, 8, .68, true)
		Sfx.power(_special_sound, "travel", launch, 2, -4.0)
		return

	var both: bool = _special.get("centered", false)
	var storm := _special.has("finisher")
	var final_cut := storm and _special_hit == int(_special.hits)
	var heavy := final_cut or float(_special.damage) >= 1.6
	if final_cut:
		extent *= Vector2(1.24, 1.10)
	var center := origin if both else origin + Vector2(extent.x * 0.50 * facing, 0)
	var width := extent.x * (1.06 if grounded else (.92 if final_cut else .85))
	var visual_origin := center if not grounded else Vector2(center.x, contact_point.y - width * .33)
	var flare := POWER_SPRITE.flash(get_parent(), art, visual_origin, width, facing,
		.42 if heavy else .18, 4 if heavy else 2, 11, .86 if heavy else .72)
	if storm:
		flare.rotation = [0.0, -.38, .24, -.14][_special_hit - 1] * facing
	_special_shape.size = extent
	attack_hits.clear()
	var visible_contacts := 0
	for overlap in STRIKE.targets(world, center, _special_shape):
		var target: Node2D = overlap.collider
		var contact := Vector2(target.global_position.x, origin.y)
		if STRIKE.terrain_between(world, origin, contact).is_empty():
			var direction := signf(contact.x - origin.x) if both else float(facing)
			var damage := _special_damage * float(_special.finisher) if final_cut else _special_damage
			if STRIKE.hit(get_parent(), target, origin, damage, direction * (265.0 if heavy else 62.0), tint, attack_hits, heavy, _special_sound):
				if visible_contacts < (1 if GameState.handheld else 3):
					POWER_SPRITE.flash(get_parent(), art, contact, 61.0, facing, .23, 7, 11, .80, true)
					visible_contacts += 1
	if heavy:
		GameState.shake(4.5)
		if not attack_hits.is_empty():
			GameState.hitstop(0.048)


func _cancel_special() -> void:
	if state != "special":
		return
	if is_instance_valid(_power_preparation):
		_power_preparation.queue_free()
		_power_preparation = null
	state = "normal"
	attack_phase = ""
	attack_hits.clear()
	facing = _special_direction
	_special = {}
	if charge_light != null:
		charge_light.energy = 0.0


# ---------------------------------------------------------------- charge
func _begin_charge() -> void:
	var device := GameState.controller.active_device
	_charge_device = device if Input.get_connected_joypads().has(device) else -1
	state = "charge"
	attack_kind = "charged"
	attack_variant = 0
	attack_phase = ""
	attack_timer = 0.0
	charge_timer = 0.0
	charge_ratio = 0.0
	combo_index = 0
	combo_window = 0.0
	attack_buffer = 0.0
	velocity.x = 0.0
	if charge_light != null:
		charge_light.color = RAEL_CHARGE_GLOW if GameState.selected_character == GameState.KNIGHT else Color(0.55, 0.25, 1.0)
		charge_light.energy = 0.4
		charge_light.texture_scale = 0.8
	var katana_pose := GameState.selected_character == GameState.KAEL and sprite.sprite_frames.has_animation("katana_charge_windup")
	_play("katana_charge_windup" if katana_pose else "charged_windup", true)
	Sfx.hero("charge", global_position, 2, -3.0)


func _update_charge(delta: float) -> void:
	charge_timer += delta
	charge_ratio = clampf(charge_timer / CHARGE_TIME, 0.0, 1.0)
	velocity.x = move_toward(velocity.x, 0.0, 1600.0 * delta)
	if charge_light != null:
		charge_light.energy = 0.35 + charge_ratio * 1.35
		charge_light.texture_scale = 0.7 + charge_ratio * 0.9
	if charge_fx_timer <= 0.0:
		charge_fx_timer = 0.12
		FX.spark(get_parent(), global_position + Vector2(facing * 24.0, -50.0), RAEL_CHARGE_GLOW if GameState.selected_character == GameState.KNIGHT else Color(0.7, 0.4, 1.0), 4)
	var released := Input.is_action_just_released("charge_attack")
	if not released and not Input.is_action_pressed("charge_attack") and charge_timer > 0.05:
		released = true
	if released:
		if _charge_device >= 0 and not Input.get_connected_joypads().has(_charge_device):
			_cancel_charge()
		else:
			_release_charge()


func _release_charge() -> void:
	if state != "charge":
		return
	if not skill_energy.consume(GameState.SKILLS.CHARGED_COST):
		_cancel_charge()
		return
	var w: Dictionary = GameState.get_weapon()
	_aerial = false
	state = "attack"
	attack_kind = "charged"
	attack_variant = 0
	attack_phase = "active"
	attack_timer = float(w.charged_active)
	attack_hits.clear()
	_configure_attack_area(w, true)
	_play_phase("active", true)
	_perform_strike()
	if charge_light != null:
		charge_light.energy = 0.0
	charge_ratio = 0.0
	GameState.shake(4.0)
	GameState.controller.rumble(0.26, 0.12)


func _controller_disconnected(device: int) -> void:
	if GameState.controller.active_device == device:
		_recharge_input = 0.0
		_spell_buffer = 0.0
		attack_buffer = 0.0
		jump_buffer = 0.0
	if state == "charge" and device == _charge_device:
		_cancel_charge()


func _cancel_charge() -> void:
	if state == "charge":
		state = "normal"
	sprite.speed_scale = 1.0
	charge_ratio = 0.0
	if charge_light != null:
		charge_light.energy = 0.0


# ---------------------------------------------------------------- damage/death
func apply_slow(seconds: float) -> void:
	slow_time = maxf(slow_time, seconds)
	FX.spark(get_parent(), global_position - Vector2(0, 12), Color("#9f80b0"), 8)


func take_damage(amount: float, from_pos: Vector2, _force: float = 0.0, armor_applies := true) -> void:
	if dead or invuln > 0.0 or dodge_guard > 0.0:
		return
	var dir := signf(global_position.x - from_pos.x)
	if dir == 0.0:
		dir = -facing
	var blocked := state == "block" and dir == -facing
	if blocked and GameState.level_index >= 4:
		blocked = skill_energy.consume(GameState.ECONOMY.guard_energy(GameState.guard_rank, amount))
		if not blocked:
			skill_energy.energy = 0.0
	if blocked:
		_play("guard_impact",true)
		amount *= GameState.ECONOMY.guard_chip(GameState.guard_rank)
		invuln = 0.35
		Sfx.hero("block", global_position, 4)
		_guard_contact_fx()
		GameState.shake(2.5)
	else:
		if state == "drink":
			_flask.hide()
		_cancel_recharge()
		_cancel_special()
		_cancel_charge()
		_recharge_input = 0.0
		combo_index = 0
		combo_window = 0.0
		attack_buffer = 0.0
		attack_phase = ""
		state = "hurt"
		hurt_timer = 0.35
		invuln = INVULN_TIME
		hit_jitter = 1.0
		velocity = Vector2(dir * 190.0, -210.0)
		_play_hurt()
		Sfx.hero("hurt", global_position, 3)
		GameState.shake(6.0)
		FX.blood(get_parent(), global_position + Vector2(0, -52), dir, 16)

	GameState.controller.rumble(0.23 if blocked else 0.48, 0.15)
	GameState.apply_damage(amount * (1.0 - GameState.armor_reduction()) if armor_applies else amount)
	if GameState.health <= 0.0:
		_die()


func _guard_contact_fx() -> void:
	var crimson := GameState.selected_character == GameState.KNIGHT
	FX.hit_spark(get_parent(), global_position + Vector2(facing * 25.0, -49.0),
		RAEL_CHARGE_GLOW if crimson else Color(0.8, 0.9, 1.0))
	FX.guard(get_parent(), global_position + Vector2(facing * 22.0, -48.0), facing, crimson)


func _play_hurt() -> void:
	_play("hurt", true)
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation("hurt"):
		sprite.frame = randi_range(0, maxi(0, sprite.sprite_frames.get_frame_count("hurt") - 1))


func _die() -> void:
	if dead:
		return
	_stop_recharge_visual()
	_cancel_special()
	dead = true
	state = "dead"
	if is_instance_valid(_ward_aura):
		_ward_aura.hide()
	if charge_light != null:
		charge_light.energy = 0.0
	collision_layer = 0
	collision_mask = 1
	velocity = Vector2(0, -190)
	_play("death", true)
	Sfx.hero("death", global_position, 4)
	GameState.shake(9.0)
	FX.blood(get_parent(), global_position + Vector2(0, -40), 0, 26)
	await get_tree().create_timer(1.5).timeout
	GameState.player_died.emit()


func _dead_process(delta: float) -> void:
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	move_and_slide()


# ---------------------------------------------------------------- visuals
func _update_visuals(delta: float) -> void:
	if facing != prev_facing:
		turn_squash = 1.0
		prev_facing = facing
	sprite.flip_h = facing < 0

	var finishing_pose := sprite.is_playing() and is_on_floor() and (
		(sprite.animation in [&"recharge_release", &"crouch_release"] and absf(velocity.x) < 12.0)
		or (sprite.animation == &"land" and not crouching))
	if state == "normal" and not finishing_pose:
		if not is_on_floor():
			if velocity.y < 0.0:
				_play("jump")
			else:
				_play("fall")
		elif crouching:
			_play("crouch" if sprite.sprite_frames.has_animation("crouch") else "idle")
		elif absf(velocity.x) > SPEED + 15.0:
			_play_gait("run", RAEL_RUN_STRIDE)
		elif absf(velocity.x) > 12.0:
			_play_gait("walk", RAEL_WALK_STRIDE)
		else:
			_play("idle")

	bob = 0.0
	lean = 0.0
	visual_push = 0.0
	match sprite.animation:
		"idle":
			bob = sin(anim_time * 2.6) * 0.9
		"walk":
			bob = absf(sin(anim_time * 8.5)) * 1.7
			lean = facing * 1.5
		"run":
			bob = absf(sin(anim_time * 12.0)) * 2.6
			lean = facing * 4.0
		"jump":
			lean = -facing * 3.0
		"fall":
			lean = facing * 3.0
			bob = sin(anim_time * 7.0) * 0.6
		"block", "weapon_guard", "guard_impact", "guard_recovery":
			bob = 0.0
			lean = 0.0
		"hurt":
			lean = -facing * 5.0
		"charged_windup":
			lean = -facing * 2.0
			bob = sin(anim_time * 6.5) * 0.6

	if state == "attack" and attack_kind == "charged":
		var target_push := 0.0
		var target_lean := 0.0
		if attack_phase == "windup":
			target_push = -facing * 2.0
			target_lean = -facing * 2.0
		elif attack_phase == "active":
			target_push = facing * 8.0
			target_lean = facing * 6.0
		else:
			target_push = facing * 3.0
			target_lean = facing * 1.0
		visual_push = target_push
		lean = target_lean
	elif state == "charge":
		lean = -facing * 2.0

	if GameState.selected_character == GameState.KNIGHT:
		# The poses already contain body rise, lean and follow-through.
		bob = 0.0
		lean = 0.0
		visual_push = 0.0
	var jitter := Vector2.ZERO
	if hit_jitter > 0.0:
		jitter = Vector2(randf_range(-2.0, 2.0), randf_range(-1.0, 1.0)) * hit_jitter
	sprite.position = Vector2(visual_push, SPRITE_BASE_Y + bob) + jitter
	if GameState.selected_character == GameState.KNIGHT:
		sprite.rotation = 0.0
	elif crouching and state == "normal":
		sprite.rotation = 0.0 if sprite.animation == &"crouch" else facing * 0.12
		if sprite.animation != &"crouch":
			sprite.position += Vector2(facing * 3.0, 9.0)
	else:
		sprite.rotation = deg_to_rad(lean)
	# Original atlas drawings keep their proportions throughout movement and combat.
	sprite.scale = Vector2.ONE * SPRITE_SCALE

	if charge_light != null:
		charge_light.position = Vector2(0, -50 + bob * 0.3)
		if state not in ["charge","recharge"] and (state != "special" or attack_phase != "windup"):
			charge_light.energy = move_toward(charge_light.energy, 0.0, delta * 4.0)

	_update_damage_and_camera_visuals(delta)


func _play_gait(animation: String, stride: float) -> void:
	_play(animation)
	if GameState.selected_character != GameState.KNIGHT:
		return
	# Advance by actual travel, so acceleration, analog movement and walls
	# cannot run the feet faster than the body.
	_gait_phase = fposmod(_gait_phase + absf(get_position_delta().x) / stride, 1.0)
	var frame := _gait_phase * sprite.sprite_frames.get_frame_count(animation)
	sprite.speed_scale = 0.0
	sprite.set_frame_and_progress(floori(frame), fposmod(frame, 1.0))


func _update_damage_and_camera_visuals(delta: float) -> void:
	if invuln > 0.0 and state != "block":
		sprite.modulate.a = 0.45 + 0.55 * absf(sin(Time.get_ticks_msec() * 0.03))
	else:
		sprite.modulate.a = 1.0

	if shake_time > 0.0:
		shake_time = maxf(0.0, shake_time - delta)
		var k := shake_time / 0.18
		camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_power * k
	else:
		camera.offset = Vector2.ZERO

	if light:
		light.energy = 0.72 + sin(Time.get_ticks_msec() * 0.007) * 0.06


func _play(anim: String, force: bool = false) -> void:
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim):
		return
	if force or sprite.animation != anim:
		if force:
			sprite.stop()
		sprite.play(anim)
	sprite.speed_scale = 1.0


func _on_shake(strength: float) -> void:
	shake_time = 0.18
	shake_power = strength


func set_camera_limits(bounds: Rect2) -> void:
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)
	camera.reset_smoothing()


func die_in_void() -> void:
	if dead or GameState.transitioning:
		return
	# Run the ordinary death flow, including soul loss, even with a potion ward.
	GameState.apply_damage(GameState.health, false)
	_die()
