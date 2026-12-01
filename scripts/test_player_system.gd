extends Node2D
## Prueba de movimiento, espada, defensa y técnicas de Rael.

const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const ENEMY_SCENE := preload("res://Scenes/Enemies/Enemy.tscn")
const REQUIRED := [
	"idle", "walk", "run", "jump", "fall",
	"attack_windup", "attack_strike", "attack_recovery",
	"combo2_windup", "combo2_strike", "combo2_recovery",
	"combo3_windup", "combo3_strike", "combo3_recovery",
	"attack", "combo2", "combo3",
	"charged_windup", "charged_strike", "charged_recovery", "charged",
	"weapon_guard", "guard_hold", "guard_impact", "guard_recovery", "hurt", "death",
]

var failures: Array[String] = []
var checks := 0
var player
var dummy


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)
		print("  FALLO: ", msg)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _ready() -> void:
	print("==================================================")
	print("  PRUEBA DE COMBATE DE RAEL")
	print("==================================================")
	GameState.selected_character = GameState.KNIGHT
	GameState.health = GameState.MAX_HEALTH
	GameState.weapon_index = 0
	_build_floor()
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(0, 0)
	add_child(player)
	dummy = ENEMY_SCENE.instantiate()
	dummy.set("enemy_type", 2)
	dummy.position = Vector2(120, 0)
	add_child(dummy)
	await get_tree().process_frame
	await wait(0.3)
	dummy.set_physics_process(false)
	dummy.hp = 9999.0
	dummy.max_hp = 9999.0
	player.set("invuln", 0.0)

	test_weapon()
	await test_movement()
	await test_block()
	await test_melee_combo()
	await test_charged()
	await test_techniques()
	await test_death()
	await wait(1.8)
	print("\n--------------------------------------------------")
	if failures.is_empty():
		print("OK: %d comprobaciones superadas." % checks)
		print("ESPADA, DEFENSA Y TÉCNICAS DE RAEL FUNCIONAN.")
		get_tree().quit(0)
	else:
		print("FALLOS: %d de %d comprobaciones." % [failures.size(), checks])
		for f in failures:
			print(" - ", f)
		get_tree().quit(1)


func _build_floor() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(4000, 80)
	shape.shape = rect
	shape.position = Vector2(0, 40)
	body.add_child(shape)
	add_child(body)


func _reset_input() -> void:
	for action in ["move_left", "move_right", "jump", "attack", "charge_attack", "block", "run"]:
		if InputMap.has_action(action):
			Input.action_release(action)


func test_weapon() -> void:
	print("\n[1] Espada y biblioteca de animación")
	check(GameState.WEAPONS.size() == 1, "Rael debe tener una sola arma")
	check(GameState.get_weapon().name == "ESPADA", "Rael debe empezar con la espada")
	check(GameState.skill_slots() == ["soul_cut", "reaper_storm", "judgement"], "Orden de Z, B y N")
	var frames: SpriteFrames = player.sprite.sprite_frames
	for clip in REQUIRED:
		check(frames.has_animation(clip), "Falta " + clip)
		for index in frames.get_frame_count(clip):
			check(frames.get_frame_texture(clip, index) != null, "Fotograma ausente de " + clip)


func test_movement() -> void:
	print("\n[2] Movimiento, orientación, carrera y salto")
	_reset_input()
	await wait(0.1)
	Input.action_press("move_right")
	await wait(0.35)
	check(int(player.get("facing")) == 1, "derecha: facing=%d" % int(player.get("facing")))
	check(player.velocity.x > 40.0, "derecha: velocidad=%.1f" % player.velocity.x)
	check(player.sprite.flip_h == false, "derecha: flip_h debería ser false")
	check(player.sprite.animation == "walk", "derecha: animación=%s (esperaba walk)" % player.sprite.animation)
	Input.action_release("move_right")

	Input.action_press("move_left")
	await wait(0.35)
	check(int(player.get("facing")) == -1, "izquierda: facing=%d" % int(player.get("facing")))
	check(player.velocity.x < -40.0, "izquierda: velocidad=%.1f" % player.velocity.x)
	check(player.sprite.flip_h == true, "izquierda: flip_h debería ser true")
	Input.action_release("move_left")

	Input.action_press("move_right")
	Input.action_press("run")
	await wait(0.4)
	check(player.velocity.x > 260.0, "correr: velocidad=%.1f" % player.velocity.x)
	check(player.sprite.animation == "run", "correr: animación=%s" % player.sprite.animation)
	Input.action_release("run")
	Input.action_release("move_right")

	Input.action_press("jump")
	await wait(0.12)
	check(player.velocity.y < 0.0, "salto: velocity.y=%.1f" % player.velocity.y)
	check(player.sprite.animation == "jump", "salto: animación=%s" % player.sprite.animation)
	Input.action_release("jump")
	await wait(0.5)
	# Caída: colocar al jugador en el aire con velocidad descendente.
	player.global_position += Vector2(0, -90)
	player.velocity = Vector2(0, 220)
	await wait(0.06)
	check(player.sprite.animation == "fall", "caída: animación=%s" % player.sprite.animation)
	await wait(0.7)
	print("  OK movimiento en ambos sentidos, carrera, salto y caída")


func test_block() -> void:
	print("\n[3] Defensa")
	_reset_input()
	await wait(0.2)
	player.set("facing", 1)
	Input.action_press("block")
	await wait(0.15)
	check(String(player.get("state")) == "block", "defensa: estado=%s" % String(player.get("state")))
	check(player.sprite.animation == "weapon_guard", "defensa: animación=%s" % player.sprite.animation)
	await wait(0.20)
	check(player.sprite.animation == "guard_hold", "La guardia se mantiene al terminar la entrada")
	var before := GameState.health
	player.set("invuln", 0.0)
	player.take_damage(20.0, player.global_position + Vector2(40, 0))
	var lost := before - GameState.health
	check(lost <= 5.0, "defensa: daño recibido=%.1f" % lost)
	check(player.sprite.animation == "guard_impact", "Reacción de bloqueo")
	await wait(0.35)
	check(player.sprite.animation == "guard_hold", "Vuelve a la guardia tras el impacto")
	Input.action_release("block")
	await wait(0.08)
	check(player.sprite.animation == "guard_recovery", "Recuperación al soltar la defensa")
	await wait(0.20)
	print("  OK bloqueo reduce el daño (%.1f)" % lost)


func test_melee_combo() -> void:
	print("\n[4] Combo rápido con entradas anticipadas")
	_reset_input()
	await wait(0.35)
	player.set("facing", 1)
	player.sprite.flip_h = false
	dummy.global_position = player.global_position + Vector2(58, 0)
	dummy.hp = 9999.0
	dummy.max_hp = 9999.0
	var prior_health: float = dummy.hp
	var impacts: Array[float] = []
	var windups := ["attack_windup", "combo2_link_windup", "combo3_link_windup"]
	var strikes := ["attack_strike", "combo2_strike", "combo3_strike"]
	var queued := -1
	var ticks := 0
	Input.action_press("attack")
	await get_tree().physics_frame
	Input.action_release("attack")
	for step in 60:
		await get_tree().physics_frame
		ticks = step + 1
		if Input.is_action_pressed("attack"):
			Input.action_release("attack")
		var swing: int = player.attack_variant
		if dummy.hp < prior_health:
			impacts.append(prior_health - dummy.hp)
			prior_health = dummy.hp
			check(player.attack_phase == "active" and player.sprite.animation == strikes[swing],
				"El daño del golpe %d coincide con su fotograma de contacto" % (swing + 1))
		if player.state == "attack" and player.attack_phase == "windup" and swing < 2 and queued < swing:
			check(player.sprite.animation == windups[swing], "El enlace no regresa al reposo")
			queued = swing
			Input.action_press("attack")
		if not impacts.is_empty() and player.state != "attack":
			break
	_reset_input()
	check(impacts.size() == 3, "El combo enlaza tres impactos sin pasar por reposo")
	if impacts.size() == 3:
		check(impacts[2] > impacts[1] and impacts[1] > impacts[0], "El remate conserva el mayor impacto")
	check(ticks <= 55, "El combo acaba en menos de 0.92 s a 60 Hz, incluida la pausa de impacto")
	print("  Combo de %d impactos en %d pasos de física" % [impacts.size(), ticks])


func test_charged() -> void:
	print("\n[5] Ataque cargado con espada")
	_reset_input()
	await wait(0.45)
	player.set("facing", 1)
	dummy.global_position = player.global_position + Vector2(85, 0)
	dummy.hp = 9999.0
	Input.action_press("charge_attack")
	await wait(0.55)
	check(player.state == "charge" and player.charge_ratio > 0.4, "La espada acumula carga")
	Input.action_release("charge_attack")
	await wait(0.8)
	check(dummy.hp < 9999.0, "La espada cargada hace daño")
	check(player.charge_light.energy < 0.2, "La luz de carga se apaga")


func test_techniques() -> void:
	print("\n[6] Técnicas oscuras de espada")
	var catalog := GameState.SKILLS.for_hero(GameState.KNIGHT)
	var slots := GameState.skill_slots()
	for slot in slots.size():
		var id: String = slots[slot]
		var skill: Dictionary = catalog[id]
		var action: String = GameState.SKILLS.ACTIONS[slot]
		var frames: SpriteFrames = player.sprite.sprite_frames
		for pose in skill.poses:
			check(frames.has_animation(pose), "Falta la pose " + pose)
		player.set("facing", 1)
		player.velocity = Vector2.ZERO
		dummy.global_position = player.global_position + Vector2([175, -65, 70][slot], 0)
		dummy.hp = 9999.0
		player.skill_energy.energy = 100.0
		Input.action_press(action)
		await wait(0.06)
		Input.action_release(action)
		check(player.state == "special", skill.name + " se activa")
		check(player.sprite.animation == skill.poses[0], skill.name + " usa su propia preparación")
		check(is_equal_approx(player.skill_energy.energy, 100.0 - skill.energy), skill.name + " consume su energía")
		check(player.skill_energy.cooldowns.has(id), skill.name + " inicia su reutilización")
		for hit in int(skill.hits):
			var waited := 0.0
			while player._special_hit <= hit and waited < 1.0:
				await wait(0.02)
				waited += 0.02
			check(player.sprite.animation == skill.poses[hit + 1], skill.name + " reproduce el golpe %d" % (hit + 1))
		await wait(0.62)
		check(dummy.hp < 9999.0, skill.name + " inflige daño")
		var energy: float = player.skill_energy.energy
		check(not player._begin_special(id) and is_equal_approx(player.skill_energy.energy, energy), skill.name + " bloquea una segunda activación durante la reutilización")


func test_death() -> void:
	print("\n[7] Daño y muerte")
	_reset_input()
	GameState.health = GameState.MAX_HEALTH
	player.set("invuln", 0.0)
	player.take_damage(5.0, player.global_position + Vector2(50, 0))
	check(String(player.get("state")) == "hurt", "daño: estado=%s" % String(player.get("state")))
	check(player.sprite.animation == "hurt", "daño: animación=%s" % player.sprite.animation)
	await wait(0.45)
	GameState.health = GameState.MAX_HEALTH
	player.set("invuln", 0.0)
	player.take_damage(9999.0, player.global_position + Vector2(50, 0))
	check(bool(player.get("dead")), "el jugador no murió")
	check(String(player.get("state")) == "dead", "estado muerte=%s" % String(player.get("state")))
	check(player.sprite.animation == "death", "animación muerte=%s" % player.sprite.animation)
	print("  OK daño, reacción y animación de muerte")
