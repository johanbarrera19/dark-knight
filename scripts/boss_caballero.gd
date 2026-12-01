extends CharacterBody2D
## Caballero Carmesí: jefe de espada y bola de fuego.  Sin audio propio.
## Usa exclusivamente la hoja Assets/BOSS/caballero.png.

const FRAMES := preload("res://Assets/BOSS/caballero_frames.tres")
const SLASH_FX := preload("res://Scenes/Boss/CaballeroSlash.tscn")
const FIREBALL := preload("res://Scenes/Boss/CaballeroFireball.tscn")
const SHADOW_TEX := preload("res://Assets/fx/shadow.png")
const LIGHT_TEX := preload("res://Assets/fx/light.png")
const SWORD_TEX := preload("res://Assets/BOSS/caballero_sword.png")

const BOSS_NAME := "CABALLERO CARMESÍ"
const MAX_HP := 1000.0
const BODY_SIZE := Vector2(34.0, 76.0)
const SPRITE_SCALE := 0.55
const SPRITE_OFFSET_Y := -71.3
const GRAVITY := 1600.0
const WALK_SPEED := 76.0
const RUN_SPEED := 190.0
const JUMP_VELOCITY := -520.0
const ATTACK_RANGE := 96.0
const FIREBALL_RANGE := 680.0
const CONTACT_RANGE := 42.0
const CONTACT_DAMAGE := 8.0

const ATTACK_DATA := {
	"slash_h": {"windup": 0.25, "active": 0.18, "recover": 0.10, "cd": 0.12, "damage": 22.0},
	"slash_down": {"windup": 0.25, "active": 0.18, "recover": 0.10, "cd": 0.12, "damage": 24.0},
	"combo": {"windup": 0.20, "active": 0.30, "recover": 0.10, "cd": 0.15, "damage": 20.0},
	"fireball": {"windup": 0.42, "active": 0.32, "recover": 0.38, "cd": 2.4, "damage": 18.0},
}

@export var max_hp := MAX_HP
@export var attack_damage_mult := 1.0

var hp := MAX_HP
var active := false
var dead := false
var player: Node2D
var sprite: AnimatedSprite2D
var glow: AnimatedSprite2D
var body_shape: CollisionShape2D
var sword: Sprite2D
var shadow: Sprite2D
var light: PointLight2D
var spawn_position := Vector2.ZERO
var ground_y := 0.0
var facing := -1
var state := "dormant"
var state_timer := 0.0
var attack_id := ""
var attack_serial := 0
var attack_cd := 0.0
var combo_cd := 0.0
var attacks_left := 0
var fireball_cd := 0.0
var attack_hit_timer := 0.0
var attack_hit_done := true
var fireball_spawned := true
var contact_cd := 0.0
var hurt_timer := 0.0
var invuln := 0.0
var flash := 0.0
var anim_time := 0.0
var was_on_floor := true
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	z_index = 8
	collision_layer = 4
	collision_mask = 1
	spawn_position = global_position
	ground_y = global_position.y
	hp = max_hp
	player = get_tree().get_first_node_in_group("player")
	rng.randomize()

	sprite = get_node_or_null("Sprite") as AnimatedSprite2D
	if sprite == null:
		sprite = AnimatedSprite2D.new()
		sprite.name = "Sprite"
		add_child(sprite)
	sprite.sprite_frames = FRAMES
	sprite.centered = true
	sprite.offset = Vector2(0.0, SPRITE_OFFSET_Y)
	sprite.position = Vector2.ZERO
	sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.play("idle")

	glow = AnimatedSprite2D.new()
	glow.name = "Glow"
	glow.sprite_frames = FRAMES
	glow.centered = true
	glow.offset = Vector2(0.0, SPRITE_OFFSET_Y)
	glow.scale = Vector2(SPRITE_SCALE * 1.04, SPRITE_SCALE * 1.04)
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	glow.modulate = Color(1.0, 0.05, 0.04, 0.28)
	glow.z_index = -1
	glow.play("idle")
	add_child(glow)

	sword = Sprite2D.new()
	sword.name = "Sword"
	sword.texture = SWORD_TEX
	sword.centered = true
	sword.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	sword.z_index = 1
	sword.visible = false
	add_child(sword)

	body_shape = get_node_or_null("Body") as CollisionShape2D
	if body_shape == null:
		body_shape = CollisionShape2D.new()
		body_shape.name = "Body"
		add_child(body_shape)
	if body_shape.shape is RectangleShape2D:
		body_shape.shape = body_shape.shape.duplicate()
		(body_shape.shape as RectangleShape2D).size = BODY_SIZE
	else:
		var rect := RectangleShape2D.new()
		rect.size = BODY_SIZE
		body_shape.shape = rect
	body_shape.position = Vector2(0.0, -BODY_SIZE.y * 0.5)

	_add_helpers()
	_play("idle", true)


func _add_helpers() -> void:
	shadow = get_node_or_null("Shadow") as Sprite2D
	if shadow == null:
		shadow = Sprite2D.new()
		shadow.name = "Shadow"
		add_child(shadow)
	shadow.texture = SHADOW_TEX
	shadow.centered = true
	shadow.position = Vector2(0.0, 2.0)
	shadow.scale = Vector2(0.95, 0.65)
	shadow.modulate = Color(0.0, 0.0, 0.0, 0.55)
	shadow.z_index = -1

	light = get_node_or_null("Light") as PointLight2D
	if light == null:
		light = PointLight2D.new()
		light.name = "Light"
		add_child(light)
	light.texture = LIGHT_TEX
	light.position = Vector2(0.0, -52.0)
	light.color = Color(1.0, 0.2, 0.15)
	light.energy = 0.8
	light.texture_scale = 1.1


func activate() -> void:
	if active or dead:
		return
	active = true
	state = "intro"
	state_timer = 0.7
	GameState.show_boss(BOSS_NAME, max_hp)


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
	anim_time += delta
	flash = maxf(0.0, flash - delta * 6.0)
	invuln = maxf(0.0, invuln - delta)
	attack_cd = maxf(0.0, attack_cd - delta)
	combo_cd = maxf(0.0, combo_cd - delta)
	fireball_cd = maxf(0.0, fireball_cd - delta)
	contact_cd = maxf(0.0, contact_cd - delta)
	hurt_timer = maxf(0.0, hurt_timer - delta)

	if not active or player == null or not is_instance_valid(player):
		_gravity_move(delta)
		return
	if player.get("dead") == true and not dead:
		state = "idle"
		velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)

	if dead:
		velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
		_gravity_move(delta)
		_update_visuals(delta)
		return

	match state:
		"intro":
			velocity.x = 0.0
			state_timer -= delta
			if state_timer <= 0.0:
				_enter_chase()
		"chase":
			_state_chase(delta)
		"turn":
			state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 1800.0 * delta)
			if state_timer <= 0.0:
				_enter_chase()
		"attack_windup":
			_state_windup(delta)
		"attack_active":
			_state_active(delta)
		"recover":
			_state_recover(delta)
		"fireball_windup":
			_state_fireball_windup(delta)
		"fireball_cast":
			_state_fireball_cast(delta)
		"hurt":
			state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
			hurt_timer -= delta
			if state_timer <= 0.0:
				_enter_chase()
		"dead":
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		"land":
			state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if state_timer <= 0.0:
				_enter_chase()
		_:
			_enter_chase()

	_gravity_move(delta)
	var on_floor := is_on_floor()
	if on_floor and not was_on_floor and state in ["chase", "turn", "recover"]:
		state = "land"
		state_timer = 0.15
		_play("land", true)
		FX.dust(get_parent(), global_position + Vector2(0, -4), 6)
	was_on_floor = on_floor
	_update_anim()
	_update_visuals(delta)


func _gravity_move(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)
	elif velocity.y > 0.0:
		velocity.y = 0.0
	move_and_slide()


func _enter_chase() -> void:
	state = "chase"
	attack_id = ""
	_play("walk", true)


func _state_chase(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var dx := player.global_position.x - global_position.x
	var dist := absf(dx)
	var dir := 1 if dx >= 0.0 else -1
	if dir != facing:
		facing = dir
		state = "turn"
		state_timer = 0.12
		_play("turn", true)
		return

	if attack_cd <= 0.0 and dist <= ATTACK_RANGE:
		_choose_melee(dist)
		return
	if fireball_cd <= 0.0 and dist >= 240.0 and dist <= FIREBALL_RANGE and rng.randf() < 0.62:
		_start_fireball()
		return

	# Persecución en carrera, como los demás enemigos.
	velocity.x = move_toward(velocity.x, facing * RUN_SPEED, 1200.0 * delta)
	if is_on_floor() and (_wall_ahead() or (player.global_position.y < global_position.y - 55.0 and dist < 180.0)):
		velocity.y = JUMP_VELOCITY


func _choose_melee(dist: float) -> void:
	# Four consecutive sword slashes, no pause between them.
	if combo_cd <= 0.0:
		attacks_left = 4
		combo_cd = 2.0
		_start_attack("slash_h")
	elif attacks_left > 0:
		_start_attack("slash_down" if attacks_left % 2 == 0 else "slash_h")
	elif rng.randf() < 0.5:
		_start_attack("slash_h")
	else:
		_start_attack("slash_down")


func _wall_ahead() -> bool:
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(facing * 16.0, -30.0)
	var to := from + Vector2(facing * 22.0, 0.0)
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	query.exclude = [get_rid()]
	return not space.intersect_ray(query).is_empty()


func _start_attack(id: String) -> void:
	if not ATTACK_DATA.has(id):
		return
	attack_id = id
	attack_serial += 1
	var data: Dictionary = ATTACK_DATA[id]
	state = "attack_windup"
	state_timer = float(data.windup)
	velocity.x = 0.0
	_play("attack_windup", true)


func _state_windup(delta: float) -> void:
	state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
	if state_timer <= 0.0:
		state = "attack_active"
		var data: Dictionary = ATTACK_DATA[attack_id]
		state_timer = float(data.active)
		attack_hit_timer = 0.08
		attack_hit_done = false
		_play("combo" if attack_id == "combo" else "attack_slash", true)


func _perform_attack() -> void:
	var data: Dictionary = ATTACK_DATA[attack_id]
	_melee(Vector2(facing * 36.0, -42.0), Vector2(70.0, 54.0), float(data.damage), 300.0)
	_spawn_slash(Vector2(facing * 34.0, -42.0), 0.0)


func _state_active(delta: float) -> void:
	state_timer -= delta
	if not attack_hit_done:
		attack_hit_timer -= delta
		if attack_hit_timer <= 0.0:
			attack_hit_done = true
			_perform_attack()
	if state_timer <= 0.0:
		state = "recover"
		var data: Dictionary = ATTACK_DATA[attack_id]
		state_timer = float(data.recover)
		_play("attack_recover", true)


func _state_recover(delta: float) -> void:
	state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
	if state_timer <= 0.0:
		# Continue the chain immediately if the player is still in reach.
		if attacks_left > 1 and player != null and is_instance_valid(player) and absf(player.global_position.x - global_position.x) <= ATTACK_RANGE + 16.0:
			attacks_left -= 1
			_start_attack("slash_down" if attacks_left % 2 == 0 else "slash_h")
			return
		attacks_left = 0
		attack_cd = 0.12
		attack_id = ""
		_enter_chase()


func _start_fireball() -> void:
	attack_id = "fireball"
	attack_serial += 1
	state = "fireball_windup"
	state_timer = float(ATTACK_DATA.fireball.windup)
	velocity.x = 0.0
	_play("fireball_windup", true)


func _state_fireball_windup(delta: float) -> void:
	state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
	if state_timer <= 0.0:
		state = "fireball_cast"
		state_timer = float(ATTACK_DATA.fireball.active)
		_play("fireball_cast", true)
		fireball_spawned = false
		attack_hit_timer = 0.08


func _state_fireball_cast(delta: float) -> void:
	state_timer -= delta
	if not fireball_spawned:
		attack_hit_timer -= delta
		if attack_hit_timer <= 0.0:
			fireball_spawned = true
			_spawn_fireball()
	if state_timer <= 0.0:
		state = "recover"
		state_timer = float(ATTACK_DATA.fireball.recover)
		_play("attack_recover", true)
		attack_cd = 0.3


func _melee(offset: Vector2, size: Vector2, damage: float, force: float) -> void:
	var center := global_position + offset
	var shape := RectangleShape2D.new()
	shape.size = size
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = shape
	params.transform = Transform2D(0.0, center)
	params.collision_mask = 2
	params.collide_with_areas = false
	var hits := get_world_2d().direct_space_state.intersect_shape(params, 4)
	var hit := false
	for h in hits:
		var b = h.get("collider")
		if b == null or not is_instance_valid(b):
			continue
		if b.is_in_group("player"):
			b.take_damage(damage * attack_damage_mult, center, force)
			FX.spark(get_parent(), center, Color(1.0, 0.35, 0.22), 10)
			hit = true
			break
	if hit:
		GameState.shake(5.0)


func _spawn_slash(offset: Vector2, rotation: float) -> void:
	var fx := SLASH_FX.instantiate()
	get_parent().add_child(fx)
	fx.global_position = global_position + offset
	fx.rotation = rotation
	fx.scale = Vector2(1.0 if facing > 0 else -1.0, 1.0)


func _spawn_fireball() -> void:
	var ball := FIREBALL.instantiate()
	var target := player.global_position + Vector2(0.0, -36.0) if player != null else global_position + Vector2(facing * 120.0, -40.0)
	var from := global_position + Vector2(facing * 30.0, -52.0)
	var dir := (target - from).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2(facing, 0.0)
	ball.direction = dir
	ball.damage = float(ATTACK_DATA.fireball.damage) * attack_damage_mult
	get_parent().add_child(ball)
	ball.global_position = from


func take_damage(amount: float, from_pos: Vector2, _force: float = 0.0) -> void:
	if dead or invuln > 0.0:
		return
	hp = maxf(0.0, hp - amount)
	GameState.update_boss(hp, max_hp)
	flash = 1.0
	FX.damage_number(get_parent(), global_position + Vector2(0.0, -72.0), amount, Color(1.0, 0.85, 0.65))
	if hp <= 0.0:
		_die()
		return
	invuln = 0.3
	attacks_left = 0
	if state not in ["dead", "hurt"]:
		state = "hurt"
		state_timer = 0.18
		attack_id = ""
		attack_serial += 1
		# Keep the normal upright stance; only the hit flash changes.
		_play("idle", true)
		velocity.x = signf(global_position.x - from_pos.x) * 70.0


func _die() -> void:
	if dead:
		return
	dead = true
	state = "dead"
	attack_id = ""
	attack_serial += 1
	GameState.update_boss(0.0, max_hp)
	collision_layer = 0
	if body_shape != null:
		body_shape.set_deferred("disabled", true)
	velocity.x = 0.0
	_play("death", true)
	FX.blood(get_parent(), global_position + Vector2(0.0, -50.0), 0, 20)
	await get_tree().create_timer(1.8).timeout
	GameState.hide_boss()
	GameState.game_won.emit()


func _update_anim() -> void:
	if dead:
		return
	match state:
		"intro":
			_play("intro")
		"hurt":
			_play("idle")
		"turn":
			_play("turn")
		"land":
			_play("land")
		"attack_windup":
			_play("attack_windup")
		"attack_active":
			_play("combo" if attack_id == "combo" else "attack_slash")
		"recover":
			_play("attack_recover")
		"fireball_windup":
			_play("fireball_windup")
		"fireball_cast":
			_play("fireball_cast")
		"chase":
			if not is_on_floor():
				_play("jump" if velocity.y < 0.0 else "fall")
			elif absf(velocity.x) > WALK_SPEED + 20.0:
				_play("run")
			elif absf(velocity.x) > 8.0:
				_play("walk")
			else:
				_play("idle")
		_:
			_play("idle")


func _play(name: String, force: bool = false) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation(name):
		return
	if force or String(sprite.animation) != name:
		sprite.play(StringName(name))
		sprite.frame = 0
		sprite.speed_scale = 1.0


func _update_visuals(delta: float) -> void:
	if sprite == null:
		return
	sprite.flip_h = facing < 0
	glow.flip_h = sprite.flip_h
	var bob := 0.0
	var lean := 0.0
	if state == "chase":
		if String(sprite.animation) == "run":
			bob = absf(sin(anim_time * 13.0)) * 2.0
			lean = -facing * 0.035
		elif String(sprite.animation) == "walk":
			bob = absf(sin(anim_time * 8.0)) * 1.2
			lean = -facing * 0.02
	elif state == "attack_windup" or state == "fireball_windup":
		lean = -facing * 0.05
	elif state == "attack_active" or state == "fireball_cast":
		lean = facing * 0.08

	sprite.position = Vector2(0.0, bob)
	sprite.rotation = lerpf(sprite.rotation, lean, 0.25)
	# Absolute constant size: no shrinking during any animation.
	sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)

	if sword != null:
		sword.visible = state in ["fireball_windup", "fireball_cast"]
		sword.flip_h = facing < 0
		sword.position = Vector2(facing * 18.0, -28.0)
		sword.rotation = 0.0
		sword.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)

	var base := 1.25
	var tint := Color(base + flash * 2.0, base * 0.95 + flash * 0.4, base * 0.95 + flash * 0.4, 1.0)
	sprite.modulate = tint

	glow.position = sprite.position
	glow.rotation = sprite.rotation
	glow.scale = Vector2(SPRITE_SCALE * 1.04, SPRITE_SCALE * 1.04)
	glow.offset = sprite.offset
	if String(glow.animation) != String(sprite.animation):
		glow.play(sprite.animation)
	glow.frame = sprite.frame
	glow.pause()

	if shadow != null:
		var air := maxf(0.0, ground_y - global_position.y)
		shadow.position = Vector2(0.0, air + 2.0)
		var shrink := clampf(air / 500.0, 0.0, 0.5)
		shadow.scale = Vector2(0.95 * (1.0 - shrink * 0.4), 0.65 * (1.0 - shrink * 0.5))
		shadow.modulate.a = 0.55 * (1.0 - shrink * 0.7)

	if light != null:
		var target := 0.75 + sin(anim_time * 4.0) * 0.06
		if state in ["attack_windup", "attack_active", "fireball_windup", "fireball_cast"]:
			target = 1.05
		light.energy = lerpf(light.energy, target, 0.15)
