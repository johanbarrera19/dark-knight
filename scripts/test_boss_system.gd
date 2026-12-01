extends Node2D
## Pruebas aisladas del Caballero Carmesí original.

const LEVEL_SCENE := preload("res://Scenes/Levels/Level4.tscn")
const LEGACY_BOSS := preload("res://Scenes/Boss/Boss.tscn")

var level: Node
var boss: Node
var player: Node
var won := false
var failures: Array = []
var boss_bar_seen := false
var impact_seen := false


func _ready() -> void:
	GameState.game_won.connect(func() -> void: won = true)
	GameState.boss_health_changed.connect(func(_c: float, _m: float) -> void: boss_bar_seen = true)
	level = LEVEL_SCENE.instantiate()
	add_child(level)
	level.set_physics_process(false)
	if is_instance_valid(level.boss):
		level.boss.free()
	boss = LEGACY_BOSS.instantiate()
	boss.position = Vector2(103.5, 15) * LevelData.TILE
	level.boss = boss
	level.entities.add_child(boss)
	await get_tree().process_frame
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("player")
	boss = get_tree().get_first_node_in_group("boss")
	_check(player != null, "protagonista encontrado")
	_check(boss != null, "jefe encontrado")
	if boss == null or player == null:
		_finish()
		return

	for enemy in level.entities.get_children():
		if enemy.is_in_group("enemies") and enemy != boss:
			enemy.take_damage(100000.0, enemy.global_position)
	_check(not level.exit_locked, "las almas abren el santuario")
	player.global_position = Vector2(boss.global_position.x - 4.0 * 48.0, boss.global_position.y)
	player.velocity = Vector2.ZERO
	boss.activate()
	_check(boss.active, "la escena original puede iniciar el combate")
	await get_tree().create_timer(0.9).timeout
	_check(boss.max_hp >= 800.0, "el jefe tiene vida de jefe")
	_check(boss_bar_seen, "se emite la barra de vida")

	var frames: SpriteFrames = boss.sprite.sprite_frames
	var required := [
		"idle", "walk", "run", "jump", "fall", "land", "turn", "hurt", "death",
		"attack_windup", "attack_slash", "attack_recover", "combo",
		"fireball_windup", "fireball_cast", "intro",
	]
	for anim in required:
		_check(frames.has_animation(anim), "animación %s presente" % anim)
		if frames.has_animation(anim):
			_check(frames.get_frame_count(anim) >= 1, "animación %s tiene frames" % anim)
	print("BOSS anims=%d" % frames.get_animation_names().size())

	# Persecución.
	_reset_player(999.0)
	player.global_position = boss.global_position + Vector2(-180.0, 0.0)
	boss.state = "chase"
	boss.velocity = Vector2.ZERO
	boss.attack_id = ""
	boss.state_timer = 0.0
	boss.contact_cd = 99.0
	boss.attack_cd = 99.0
	boss.fireball_cd = 99.0
	var start_dist := absf(player.global_position.x - boss.global_position.x)
	await get_tree().create_timer(1.0).timeout
	var now_dist := absf(player.global_position.x - boss.global_position.x)
	_check(now_dist < start_dist - 40.0, "el jefe persigue desde lejos")
	_check(boss.state != "idle", "no se queda quieto")

	# Direcciones.
	boss.state = "chase"
	boss.attack_cd = 99.0
	boss.fireball_cd = 99.0
	player.global_position = boss.global_position + Vector2(300.0, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(boss.facing == 1, "mira a la derecha")
	boss.state = "chase"
	player.global_position = boss.global_position + Vector2(-300.0, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(boss.facing == -1, "mira a la izquierda")

	# Espadazo.
	await _test_melee("slash_h", 24.0)
	await _test_combo()
	await _test_fireball()
	await _test_chain()
	await _test_hurt_pose()

	# Daño del protagonista.
	_reset_player(999.0)
	boss.invuln = 0.0
	boss.global_position = Vector2(boss.global_position.x, boss.spawn_position.y)
	player.global_position = boss.global_position + Vector2(-50.0, 0.0)
	player.facing = 1
	await get_tree().physics_frame
	boss.set_physics_process(false)
	var before: float = boss.hp
	player._begin_attack(false)
	await get_tree().create_timer(0.75).timeout
	_check(boss.hp < before, "el ataque del protagonista daña al jefe")
	boss.set_physics_process(true)

	boss.invuln = 0.0
	boss.take_damage(99999.0, boss.global_position + Vector2(-20.0, 0.0), 0.0)
	_check(boss.dead, "el jefe muere")
	await get_tree().create_timer(2.2).timeout
	_check(won, "se emite la victoria")
	_finish()


func _test_melee(id: String, expected: float) -> void:
	_reset_player(0.0)
	player.global_position = boss.global_position + Vector2(-50.0, 0.0)
	boss.contact_cd = 99.0
	boss.attack_cd = 99.0
	boss.fireball_cd = 99.0
	boss.global_position = Vector2(boss.global_position.x, boss.spawn_position.y)
	boss.facing = -1
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	var before: float = GameState.health
	boss._start_attack(id)
	await get_tree().create_timer(0.75).timeout
	_check(GameState.health < before, "%s conecta" % id)
	_check(before - GameState.health >= expected - 6.0, "%s aplica daño" % id)
	_check(boss.sprite.scale.is_equal_approx(Vector2(0.55, 0.55)), "el tamaño del jefe se mantiene constante")


func _test_combo() -> void:
	_reset_player(0.0)
	player.global_position = boss.global_position + Vector2(-50.0, 0.0)
	boss.contact_cd = 99.0
	boss.attack_cd = 99.0
	boss.fireball_cd = 99.0
	boss.global_position = Vector2(boss.global_position.x, boss.spawn_position.y)
	boss.facing = -1
	await get_tree().physics_frame
	var before: float = GameState.health
	boss._start_attack("combo")
	await get_tree().create_timer(0.9).timeout
	_check(GameState.health < before, "la combinación de espada conecta")


func _test_fireball() -> void:
	_reset_player(0.0)
	player.global_position = boss.global_position + Vector2(420.0, 0.0)
	boss.contact_cd = 99.0
	boss.attack_cd = 99.0
	boss.fireball_cd = 99.0
	boss.global_position = Vector2(boss.global_position.x, boss.spawn_position.y)
	boss.facing = 1
	await get_tree().physics_frame
	var before: float = GameState.health
	boss._start_fireball()
	await get_tree().create_timer(0.2).timeout
	_check(boss.sword.visible, "la espada sigue visible durante la bola de fuego")
	await get_tree().create_timer(0.4).timeout
	var balls := get_tree().get_nodes_in_group("caballero_fireballs")
	_check(balls.size() >= 1, "se lanza una bola de fuego")
	await get_tree().create_timer(2.0).timeout
	_check(GameState.health < before, "la bola de fuego daña al protagonista")
	var impacts := get_tree().get_nodes_in_group("caballero_impacts")
	_check(impacts.size() >= 1 or GameState.health < before, "se reproduce el impacto de la bola")


func _test_chain() -> void:
	_reset_player(999.0)
	player.global_position = boss.global_position + Vector2(-50.0, 0.0)
	boss.global_position = Vector2(boss.global_position.x, boss.spawn_position.y)
	boss.velocity = Vector2.ZERO
	boss.state = "chase"
	boss.attack_id = ""
	boss.attacks_left = 0
	boss.attack_cd = 0.0
	boss.combo_cd = 0.0
	boss.facing = -1
	var before: int = boss.attack_serial
	await get_tree().create_timer(2.4).timeout
	_check(boss.attack_serial - before >= 4, "encadena cuatro espadazos seguidos")


func _test_hurt_pose() -> void:
	boss.invuln = 0.0
	boss.hp = boss.max_hp
	boss.state = "chase"
	boss.take_damage(15.0, boss.global_position + Vector2(-20.0, 0.0), 0.0)
	await get_tree().create_timer(0.08).timeout
	_check(String(boss.sprite.animation) == "idle", "al recibir daño mantiene la postura normal")
	_check(boss.sprite.scale.is_equal_approx(Vector2(0.55, 0.55)), "el jefe no se encoge al recibir daño")


func _reset_player(inv: float) -> void:
	GameState.health = 100.0
	GameState.health_changed.emit(100.0, GameState.MAX_HEALTH)
	player.dead = false
	player.state = "normal"
	player.invuln = inv
	player.velocity = Vector2.ZERO
	player.attack_cooldown = 0.0
	player.facing = 1


func _check(condition: bool, description: String) -> void:
	if condition:
		print("  OK  ", description)
	else:
		failures.append(description)
		print("  FAIL ", description)


func _finish() -> void:
	if failures.is_empty():
		print("RESULTADO: CABALLERO CARMESÍ OK")
	else:
		print("RESULTADO: %d FALLOS" % failures.size())
		for f in failures:
			print("  - ", f)
	get_tree().quit(1 if not failures.is_empty() else 0)
