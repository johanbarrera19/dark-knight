extends CharacterBody2D
## Sistema de enemigos animados. Cinco arquetipos:
## Esqueleto (rápido y saltarín), Vampiro (lunge), Zombi (tanque lento),
## Hombre Lobo (embestida) y Curandero infectado (apoyo).

enum Type { SKELETON, VAMPIRE, ZOMBIE, WEREWOLF, SOLDIER }

const DATA := [
	{
		"name": "Esqueleto",
		"frames": "res://Assets/enemies/esqueletos new/frames.tres",
		"texture": "res://Assets/enemies/esqueletos new/preview.png",
		"scale": 0.42, "hp": 35.0, "speed": 155.0, "damage": 13.0,
		"detect": 350.0, "range": 48.0, "windup": 0.20, "cooldown": 0.85,
		"bw": 24.0, "bh": 58.0,
	},
	{
		"name": "Vampiro",
		"frames": "res://Assets/enemies/vampiro new/frames.tres",
		"texture": "res://Assets/enemies/vampiro new/preview.png",
		"scale": 0.42, "hp": 80.0, "speed": 95.0, "damage": 16.0,
		"detect": 320.0, "range": 52.0, "windup": 0.28, "cooldown": 1.10,
		"bw": 28.0, "bh": 62.0,
	},
	{
		"name": "Zombi",
		"frames": "res://Assets/enemies/zombies new/frames.tres",
		"texture": "res://Assets/enemies/zombies new/preview.png",
		"scale": 0.38, "hp": 55.0, "speed": 72.0, "damage": 11.0,
		"detect": 270.0, "range": 54.0, "windup": 0.32, "cooldown": 1.35,
		"bw": 26.0, "bh": 62.0,
	},
	{
		"name": "Hombre Lobo",
		"frames": "res://Assets/enemies/hombres lobo new/frames.tres",
		"texture": "res://Assets/enemies/hombres lobo new/preview.png",
		"scale": 0.52, "hp": 70.0, "speed": 140.0, "damage": 15.0,
		"detect": 360.0, "range": 52.0, "windup": 0.24, "cooldown": 1.00,
		"bw": 30.0, "bh": 64.0,
	},
	{
		"name": "Curandero infectado",
		"frames": "res://Assets/enemies/zombies soldados new/frames.tres",
		"texture": "res://Assets/enemies/zombies soldados new/preview.png",
		"scale": 0.50, "hp": 75.0, "speed": 70.0, "damage": 14.0,
		"detect": 280.0, "range": 56.0, "windup": 0.35, "cooldown": 1.40,
		"bw": 28.0, "bh": 64.0,
	},
]

const SHADOW_TEX := preload("res://Assets/fx/shadow.png")
const LIGHT_TEX := preload("res://Assets/fx/light.png")
const DOT_TEX := preload("res://Assets/fx/dot_red.png")

## Personalidad visual y de combate por arquetipo.
const STYLE := [
	{"bob": 7.0, "amp": 1.5, "lean": 4.0, "aura": Color(0.90, 0.85, 0.65), "guard": true, "hop": true},
	{"bob": 4.0, "amp": 2.0, "lean": 3.5, "aura": Color(0.80, 0.18, 0.28), "guard": false, "hop": true},
	{"bob": 5.5, "amp": 1.2, "lean": 2.2, "aura": Color(0.55, 0.78, 0.55), "guard": false, "hop": false},
	{"bob": 6.0, "amp": 1.8, "lean": 4.2, "aura": Color(0.95, 0.30, 0.18), "guard": true, "hop": false},
	{"bob": 3.2, "amp": 1.0, "lean": 2.0, "aura": Color(0.55, 0.75, 0.60), "guard": true, "hop": false},
]

signal died

@export var enemy_type: Type = Type.SKELETON

var data: Dictionary
var hp := 1.0
var max_hp := 1.0
var _damage_scale := 1.0
var player: Node2D
var dir := -1
var state := "patrol"
var timer := 0.0
var cooldown := 0.0
var hurt_timer := 0.0
var dead := false
var action := ""
var anim_time := 0.0
var base_sprite_y := 0.0
var guarding := false
var guard_cd := 0.0
var hop_cd := 0.0
var style: Dictionary
var phase_offset := 0.0
var _step_wait := 0.0
var support_charges := 3
var support_target: Node2D
var combo_followup := false
var attack_connected := false
var has_howled := false
var close_strikes := 0
var _awareness := 1.0
var _tempo := 1.0
var _circle := 0
var _pressure := 0.0
var _scan_interval := 0.14
var _scan_wait := 0.0
var _support_wait := 0.0

var sprite: CanvasItem
var body_shape: CollisionShape2D
var floor_ray: RayCast2D
var wall_ray: RayCast2D
var aura: PointLight2D


func _ready() -> void:
	add_to_group("enemies")
	data = DATA[int(enemy_type)]
	style = STYLE[int(enemy_type)]
	_circle = clampi(GameState.level_index, 0, GameState.ECONOMY.ENEMY_HEALTH.size() - 1)
	_pressure = mini(_circle, 3) / 3.0
	_awareness = lerpf(1.06, 1.37, _pressure)
	_tempo = lerpf(1.0, 0.70, _pressure)
	_scan_interval = lerpf(0.14, 0.06, _pressure)
	_scan_wait = randf_range(0.0, _scan_interval)
	max_hp = float(data.hp) * GameState.ECONOMY.ENEMY_HEALTH[_circle]
	_damage_scale = GameState.ECONOMY.ENEMY_DAMAGE[_circle]
	hp = max_hp
	player = get_tree().get_first_node_in_group("player")
	z_index = 1
	phase_offset = randf() * TAU

	body_shape = $Body
	body_shape.shape = body_shape.shape.duplicate()
	var rect := body_shape.shape as RectangleShape2D
	rect.size = Vector2(float(data.bw), float(data.bh))
	body_shape.position = Vector2(0, -float(data.bh) * 0.5)

	# Configuración de AnimatedSprite2D con SpriteFrames
	var existing_sprite := get_node_or_null("Sprite")
	if existing_sprite is AnimatedSprite2D:
		sprite = existing_sprite
		var sf: SpriteFrames = load(String(data.frames))
		if sf != null:
			(sprite as AnimatedSprite2D).sprite_frames = sf
		(sprite as AnimatedSprite2D).play("idle")
	elif existing_sprite is Sprite2D:
		var anim_sprite := AnimatedSprite2D.new()
		anim_sprite.name = "Sprite"
		var sf: SpriteFrames = load(String(data.frames))
		if sf != null:
			anim_sprite.sprite_frames = sf
		anim_sprite.animation = &"idle"
		anim_sprite.autoplay = "idle"
		anim_sprite.play("idle")
		var idx := existing_sprite.get_index()
		remove_child(existing_sprite)
		existing_sprite.queue_free()
		add_child(anim_sprite)
		move_child(anim_sprite, idx)
		sprite = anim_sprite
	else:
		var anim_sprite := AnimatedSprite2D.new()
		anim_sprite.name = "Sprite"
		var sf: SpriteFrames = load(String(data.frames))
		if sf != null:
			anim_sprite.sprite_frames = sf
		anim_sprite.animation = &"idle"
		anim_sprite.autoplay = "idle"
		anim_sprite.play("idle")
		add_child(anim_sprite)
		sprite = anim_sprite

	base_sprite_y = -112.0 * float(data.scale)
	sprite.scale = Vector2(float(data.scale), float(data.scale))
	sprite.position = Vector2(0, base_sprite_y)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var shadow := Sprite2D.new()
	shadow.name = "Shadow"
	shadow.texture = SHADOW_TEX
	shadow.scale = Vector2(0.75, 0.55)
	shadow.modulate = Color(0, 0, 0, 0.45)
	shadow.position = Vector2(0, 1)
	shadow.z_index = -1
	add_child(shadow)

	aura = PointLight2D.new()
	aura.name = "Aura"
	aura.texture = LIGHT_TEX
	aura.color = style.aura
	aura.energy = 0.35
	aura.texture_scale = 0.6
	aura.position = Vector2(0, -30)
	add_child(aura)
	var ambience := _add_ambience()
	if GameState.handheld:
		var view := VisibleOnScreenNotifier2D.new()
		view.rect = Rect2(-160, -190, 320, 290)
		aura.enabled = false
		ambience.emitting = false
		view.screen_entered.connect(func() -> void:
			aura.enabled = true
			ambience.emitting = not dead)
		view.screen_exited.connect(func() -> void:
			aura.enabled = false
			ambience.emitting = false)
		add_child(view)

	floor_ray = RayCast2D.new()
	# Patrol and chase force an update before using either result.
	floor_ray.enabled = false
	floor_ray.collision_mask = 1
	floor_ray.target_position = Vector2(0, 42)
	floor_ray.position = Vector2(dir * 16.0, 0)
	add_child(floor_ray)

	wall_ray = RayCast2D.new()
	wall_ray.enabled = false
	wall_ray.collision_mask = 1
	wall_ray.target_position = Vector2(dir * 28.0, -12.0)
	wall_ray.position = Vector2(0, -26)
	add_child(wall_ray)

	cooldown = randf_range(0.15, 0.68)
	_scan_wait = randf_range(0.0, 0.08)


func _add_ambience() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Ambience"
	p.texture = DOT_TEX
	p.amount = FX.particle_count(8)
	p.lifetime = 1.5
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 14.0
	p.position = Vector2(0, -34)
	p.direction = Vector2(0, -1)
	p.spread = 60.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 12.0
	p.gravity = Vector2(0, -6.0)
	p.scale_amount_min = 0.03
	p.scale_amount_max = 0.09
	p.color = style.aura
	p.color.a = 0.5
	p.z_index = -1
	add_child(p)
	return p


func _physics_process(delta: float) -> void:
	anim_time += delta
	cooldown = maxf(0.0, cooldown - delta)
	guard_cd = maxf(0.0, guard_cd - delta)
	hop_cd = maxf(0.0, hop_cd - delta)

	if not is_on_floor():
		velocity.y = minf(velocity.y + 1300.0 * delta, 820.0)

	if hurt_timer > 0.0:
		hurt_timer -= delta
		guarding = false
		velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
		move_and_slide()
		_animate()
		return

	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
	if not has_meta("audio_entered") and is_instance_valid(player) and global_position.distance_squared_to(player.global_position) < 330.0 ** 2:
		set_meta("audio_entered", true)
		Sfx.enemy("spawn", enemy_type, global_position, 0)

	if player == null or not is_instance_valid(player) or player.dead:
		_patrol(delta)
	else:
		_run_ai(delta)

	move_and_slide()
	if is_instance_valid(player) and absf(velocity.x) > 16.0 and is_on_floor() and global_position.distance_squared_to(player.global_position) < 102400.0:
		_step_wait -= delta
		if _step_wait <= 0.0:
			_step_wait = clampf(35.0 / absf(velocity.x), .24, .68)
			Sfx.enemy("step", enemy_type, global_position, 0)
			if state == "chase" and fmod(anim_time, 2.1) < .42:
				Sfx.enemy("chase", enemy_type, global_position, 0)
	_animate()


func _run_ai(delta: float) -> void:
	var offset := player.global_position - global_position
	var distance := absf(offset.x)
	var on_course := distance < float(data.detect) * _awareness and absf(offset.y) < 155.0
	_scan_wait -= delta
	_support_wait -= delta
	if state in ["idle", "patrol"] and on_course and _scan_wait <= 0.0:
		_scan_wait = _scan_interval
		if _clear_path(player):
			state = "chase"
			Sfx.enemy("alert", enemy_type, global_position)
	match state:
		"idle":
			velocity.x = 0.0
			timer -= delta
			if timer <= 0.0:
				state = "patrol"
		"patrol":
			_patrol(delta)
		"chase":
			if distance > float(data.detect) * _awareness * lerpf(1.20, 1.37, _pressure) or absf(offset.y) > 180.0:
				state = "patrol"
				return
			dir = 1 if offset.x > 0.0 else -1
			var pace := 0.83 + 0.17 * sin(anim_time * 8.0) if enemy_type == Type.ZOMBIE else 1.16
			var near_height := absf(offset.y) < 58.0
			var spacing := float(data.range) * 0.62
			if enemy_type == Type.SOLDIER:
				spacing = 67.0
			var move_dir := dir
			if near_height and distance < spacing:
				move_dir = -dir if enemy_type == Type.SOLDIER and distance < 44.0 else 0
			velocity.x = move_dir * float(data.speed) * pace * (1.0 + 0.19 * _pressure) if move_dir != 0 and _safe_step(move_dir, 31.0) else 0.0
			if not _try_support(distance) and cooldown <= 0.0 and absf(offset.y) < 68.0 and distance < 184.0:
				if _scan_wait <= 0.0:
					_scan_wait = _scan_interval
					if _clear_path(player):
						_choose_attack(distance)
			if state == "chase" and offset.y < -46.0 and bool(style.hop) and hop_cd <= 0.0:
				_update_rays()
				_try_hop(offset, distance, absf(offset.y))
		"guard", "evade", "recover":
			timer -= delta
			if state != "evade" or not _safe_step(-dir, 42.0):
				velocity.x = move_toward(velocity.x, 0.0, 1900.0 * delta)
			if timer <= 0.0:
				guarding = false
				state = "chase"
				if combo_followup and distance < 91.0 and absf(offset.y) < 64.0 and _clear_path(player):
					_begin_attack("followup")
				combo_followup = false
		"attack":
			timer -= delta
			velocity.x = 0.0
			var animation := sprite as AnimatedSprite2D
			if timer <= 0.0 and animation.animation == &"attack" and animation.frame >= 2:
				_execute_action(distance, absf(offset.y))
		"lunge":
			timer -= delta
			velocity.x = dir * (320.0 if enemy_type == Type.WEREWOLF else 360.0)
			if not _safe_step(dir, 44.0):
				velocity.x = 0.0
				timer = 0.0
			if not attack_connected and distance < 52.0 and absf(offset.y) < 55.0:
				attack_connected = _strike_player(1.0)
			if timer <= 0.0:
				_recover(0.48)


func _try_support(distance: float) -> bool:
	if enemy_type != Type.SOLDIER or support_charges <= 0 or cooldown > 0.0 or _support_wait > 0.0 or distance < 37.0:
		return false
	_support_wait = 0.24
	support_target = _wounded_ally()
	if not is_instance_valid(support_target):
		return false
	_begin_attack("mend")
	return true


func _choose_attack(distance: float) -> void:
	if distance < 110.0 and player.get("state") == "attack" and guard_cd <= 0.0:
		if enemy_type == Type.VAMPIRE and _safe_step(-dir, 57.0):
			state = "evade"
			timer = 0.21
			guard_cd = 2.4
			velocity.x = -dir * 218.0
			Sfx.enemy("rush", enemy_type, global_position)
			return
		if bool(style.guard) and randf() < 0.18:
			guard_cd = 2.5
			_start_guard()
			return
	if distance <= float(data.range) + (22.0 if enemy_type == Type.SOLDIER else 0.0):
		var kind := "infection" if enemy_type == Type.SOLDIER else "melee"
		if distance < 44.0 and enemy_type in [Type.ZOMBIE, Type.WEREWOLF]:
			close_strikes += 1
			if close_strikes % 2 == 1:
				kind = "bite"
		_begin_attack(kind)
	elif enemy_type in [Type.VAMPIRE, Type.WEREWOLF] and distance > 86.0 and distance < 184.0 and _safe_step(dir, 71.0):
		_begin_attack("howl" if enemy_type == Type.WEREWOLF and not has_howled else "lunge")


func _wounded_ally() -> Node2D:
	for ally in get_tree().get_nodes_in_group("enemies"):
		if ally == self or not ally.has_method("receive_support"):
			continue
		if not ally.dead and ally.hp < ally.max_hp * 0.72 and ally.global_position.distance_squared_to(global_position) < 166.0 * 166.0 and _clear_path(ally):
			return ally
	return null


func receive_support() -> void:
	hp = minf(max_hp, hp + 12.0)
	FX.spark(get_parent(), global_position - Vector2(0, 35), Color("#90c98a"), 12)


func _clear_path(target: Node2D) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position - Vector2(0, 33), target.global_position - Vector2(0, 33), 1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _safe_step(direction: int, reach: float) -> bool:
	var space := get_world_2d().direct_space_state
	var chest := global_position - Vector2(0, 30)
	var ahead := Vector2(direction * reach, 0)
	if not space.intersect_ray(PhysicsRayQueryParameters2D.create(chest, chest + ahead, 1)).is_empty():
		return false
	var floor_at := global_position + ahead
	return not space.intersect_ray(PhysicsRayQueryParameters2D.create(floor_at - Vector2(0, 24), floor_at + Vector2(0, 62), 1)).is_empty()


func _start_guard() -> void:
	state = "guard"
	guarding = true
	timer = 0.45
	velocity.x = 0.0
	sprite.modulate = Color(1.25, 1.35, 1.5)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.25)


func _try_hop(to_player: Vector2, adist: float, ydist: float) -> void:
	if not bool(style.hop) or hop_cd > 0.0 or not is_on_floor():
		return
	var wants_up := to_player.y < -46.0 and adist < 190.0
	var blocked := wall_ray.is_colliding() or not floor_ray.is_colliding()
	if wants_up and not blocked and _safe_step(dir, 62.0):
		velocity.y = -420.0 if int(enemy_type) == Type.VAMPIRE else -340.0
		hop_cd = 1.4
		if velocity.x == 0.0:
			velocity.x = dir * float(data.speed) * 0.7


func _patrol(_delta: float) -> void:
	state = "patrol"
	_update_rays()
	velocity.x = dir * float(data.speed) * 0.42
	if is_on_floor() and (wall_ray.is_colliding() or not floor_ray.is_colliding()):
		dir *= -1
		state = "idle"
		timer = 0.22
		velocity.x = 0.0


func _update_rays() -> void:
	if floor_ray == null:
		return
	floor_ray.position = Vector2(dir * 17.0, 0)
	floor_ray.force_raycast_update()
	wall_ray.target_position = Vector2(dir * 28.0, -12.0)
	wall_ray.force_raycast_update()


func _begin_attack(kind: String) -> void:
	state = "attack"
	action = kind
	timer = float(data.windup) * lerpf(1.04, 0.79, _pressure) + (0.16 if kind in ["howl", "mend", "bite"] else 0.0)
	attack_connected = false
	(sprite as AnimatedSprite2D).play("attack")
	(sprite as AnimatedSprite2D).set_frame_and_progress(0, 0.0)
	velocity.x = 0.0
	sprite.modulate = Color(1.6, 0.65, 0.65)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.18)


func _execute_action(adist: float, ydist: float) -> void:
	sprite.modulate = Color.WHITE
	match action:
		"lunge":
			state = "lunge"
			timer = 0.26
			if enemy_type == Type.WEREWOLF and _safe_step(dir, 94.0):
				velocity.y = -170.0
			Sfx.enemy("rush" if enemy_type == Type.VAMPIRE else "strike", enemy_type, global_position, 2)
		"howl":
			has_howled = true
			FX.spark(get_parent(), global_position - Vector2(0, 47), style.aura, 19)
			Sfx.enemy("howl", enemy_type, global_position, 2)
			_recover(0.45)
		"mend":
			if is_instance_valid(support_target) and not support_target.dead and _clear_path(support_target):
				support_charges -= 1
				support_target.receive_support()
				Sfx.enemy("heal", enemy_type, global_position, 2)
			_recover(0.55)
		_:
			var infection := action == "infection"
			var bite := action == "bite"
			Sfx.enemy("infect" if infection else ("bite" if bite else "strike"), enemy_type, global_position, 2)
			var tint := Color("#98b56c") if infection else Color("#ffc1a6")
			var impact := global_position + Vector2(dir * 24.0, -38.0)
			if bite:
				FX.spark(get_parent(), impact, Color("#b15554"), 8)
			else:
				FX.slash(get_parent(), impact, dir, tint, 0.8)
			var reach := 44.0 if bite else float(data.range) + (26.0 if infection else 17.0)
			if adist < reach and ydist < 62.0:
				_strike_player(1.18 if bite else (0.78 if action == "followup" else 1.0))
			combo_followup = action == "melee" and enemy_type in [Type.SKELETON, Type.VAMPIRE] and randf() < lerpf(0.44, 0.72, _pressure)
			_recover(0.32 if combo_followup else 0.50)


func _strike_player(multiplier: float) -> bool:
	if (player.global_position.x - global_position.x) * dir < -10.0 or not _clear_path(player):
		return false
	player.take_damage(float(data.damage) * multiplier * _damage_scale, global_position, dir * 120.0)
	return true


func _recover(duration: float) -> void:
	state = "recover"
	timer = maxf(0.29, duration * _tempo)
	cooldown = maxf(timer, float(data.cooldown) * _tempo * randf_range(0.94, 1.06))


func _animate() -> void:
	if sprite == null:
		return
	if "flip_h" in sprite:
		sprite.flip_h = dir < 0

	# Selección de animación correspondiente al estado del enemigo
	var target_anim := "idle"
	if dead:
		target_anim = "death"
	elif hurt_timer > 0.0:
		target_anim = "hurt"
	elif state == "guard":
		target_anim = "defend"
	elif state == "attack":
		target_anim = "attack"
	elif state == "lunge":
		target_anim = "attack"
	elif not is_on_floor() and absf(velocity.y) > 40.0:
		target_anim = "jump"
	elif state in ["chase", "evade"] and absf(velocity.x) > 5.0:
		target_anim = "run"
	elif state == "patrol":
		target_anim = "walk"
	else:
		target_anim = "idle"

	if sprite is AnimatedSprite2D:
		var asp := sprite as AnimatedSprite2D
		if asp.animation != target_anim:
			asp.play(target_anim)
		if target_anim in ["walk", "run"]:
			var stride := float(data.speed) * (0.42 if target_anim == "walk" else 1.0)
			asp.speed_scale = clampf(absf(velocity.x) / maxf(stride, 1.0), 0.35, 1.65)
			if absf(velocity.x) < 3.0:
				asp.pause()
			elif not asp.is_playing():
				asp.play()
		else:
			asp.speed_scale = 1.0 + 0.22 * _pressure if state == "attack" else 1.0

	# Movimiento orgánico y sutil de balanceo/respiración
	var bob := 0.0
	var lean := 0.0
	var t := anim_time + phase_offset
	var moving := state == "chase" or state == "patrol" or state == "lunge"
	var rate := float(style.bob) * (1.2 if moving else 1.0)

	if state != "lunge" and not dead:
		bob = sin(t * rate) * float(style.amp)
	elif state == "lunge":
		bob = sin(t * 18.0) * 0.8

	match int(enemy_type):
		Type.SKELETON:
			lean = dir * float(style.lean) * 0.5
			if moving:
				lean += dir * 1.5
		Type.VAMPIRE:
			lean = -dir * 1.5
			if state == "lunge":
				lean = dir * 10.0
		Type.ZOMBIE:
			lean = dir * float(style.lean) * 0.6
			bob += absf(sin(t * 4.0)) * 0.5
		Type.WEREWOLF:
			lean = dir * float(style.lean) * 0.45
			if state == "lunge":
				lean = dir * 12.0
				bob += 1.0
		Type.SOLDIER:
			lean = dir * float(style.lean) * 0.55
			bob += absf(sin(t * 3.2)) * 0.35

	if state == "attack":
		var k := clampf(timer / maxf(0.01, float(data.windup)), 0.0, 1.0)
		lean = -dir * (4.0 + 8.0 * k)
	elif state == "guard":
		guarding = true
		lean = -dir * 3.0
	elif state == "lunge":
		lean = dir * 10.0
	elif dead:
		lean = 0.0
		bob = 0.0

	sprite.position.y = base_sprite_y + bob
	sprite.rotation = deg_to_rad(lean)
	# Sprite proportions and the equipped weapon remain fixed throughout every pose.
	sprite.scale = Vector2.ONE * float(data.scale)

	if aura != null:
		var glow := 0.26 + sin(t * 5.0) * 0.06
		if state == "attack":
			glow += 0.25
		aura.energy = glow
		aura.position = Vector2(0, -30 + bob * 0.5)


func take_damage(amount: float, from_pos: Vector2, force: float = 0.0) -> void:
	if dead:
		return
	var from_dir := signf(from_pos.x - global_position.x)
	var facing_hit := from_dir == dir or from_dir == 0.0
	if guarding and facing_hit:
		amount *= 0.25
		hp -= amount
		GameState.shake(1.5)
		Sfx.play_at("block", global_position, 2)
		set_meta("audio_guard_contact", true)
		FX.hit_spark(get_parent(), global_position + Vector2(dir * 20.0, -40.0), style.aura)
		sprite.modulate = Color(1.8, 2.0, 2.2)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.12)
		if hp <= 0.0:
			_die()
		return
	hp -= amount
	var tw := create_tween()
	sprite.modulate = Color(3.0, 2.2, 2.2)
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.12)
	guarding = false
	velocity.x = signf(global_position.x - from_pos.x) * clampf(force * 0.7, 70.0, 430.0)
	velocity.y = -95.0
	hurt_timer = 0.22
	state = "recover"
	timer = 0.30
	combo_followup = false
	FX.blood(get_parent(), global_position + Vector2(0, -44), signf(global_position.x - from_pos.x), 12)
	GameState.shake(2.0)
	if hp <= 0.0:
		_die()
	else:
		Sfx.enemy("hurt", enemy_type, global_position, 2)


func _die() -> void:
	if dead:
		return
	dead = true
	set_physics_process(false)
	($Ambience as CPUParticles2D).emitting = false
	state = "dead"
	guarding = false
	collision_layer = 0
	collision_mask = 0
	attack_area_off()
	died.emit()
	GameState.add_kill()
	var source := str(get_meta("soul_source", ""))
	if not source.is_empty() and not GameState.exploration_flags.has(source):
		var drop := preload("res://scripts/soul_drop.gd").new()
		drop.source = source
		drop.value = GameState.ECONOMY.enemy_reward(int(enemy_type), bool(get_meta("soul_veteran", false)), _circle)
		drop.position = get_parent().to_local(global_position-Vector2(0,25))
		get_parent().add_child.call_deferred(drop)
	Sfx.enemy("death", enemy_type, global_position, 2)
	FX.blood(get_parent(), global_position + Vector2(0, -36), 0, 24)
	if sprite is AnimatedSprite2D:
		(sprite as AnimatedSprite2D).play("death")
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(sprite, "modulate:a", 0.0, 0.75)
	await get_tree().create_timer(0.85).timeout
	queue_free()


func attack_area_off() -> void:
	pass
