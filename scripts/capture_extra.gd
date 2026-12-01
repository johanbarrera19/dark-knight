extends Node2D
## Herramienta temporal: captura la puerta bloqueada/desbloqueada y la
## personalidad visual de los cuatro enemigos. No forma parte del juego.

const SHOT_DIR := "C:/Users/johan/AppData/Local/Temp/opencode/shots/extra/"
const ENEMY_SCENE := preload("res://Scenes/Enemies/Enemy.tscn")


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	var level: Node = load("res://Scenes/Levels/Level1.tscn").instantiate()
	add_child(level)
	await get_tree().create_timer(1.3).timeout
	var p: CharacterBody2D = get_tree().get_first_node_in_group("player")
	p.invuln = 999.0

	# --- Puerta bloqueada ---
	p.global_position = Vector2(3250, 620)
	p.velocity = Vector2.ZERO
	p.camera.reset_smoothing()
	await get_tree().create_timer(0.7).timeout
	await _shot("gate_locked")
	print("gate locked=%s label=%s" % [level.exit_locked, level.gate_label.text])

	# --- Puerta desbloqueada ---
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_in_group("boss"):
			e.take_damage(9999.0, e.global_position + Vector2(40, 0))
	await get_tree().create_timer(1.1).timeout
	p.global_position = Vector2(3250, 620)
	p.camera.reset_smoothing()
	await get_tree().create_timer(0.4).timeout
	await _shot("gate_unlocked")
	print("gate unlocked label=%s locked=%s" % [level.gate_label.text, level.exit_locked])

	# --- Fila de enemigos: un estado representativo por arquetipo ---
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await get_tree().process_frame
	p.global_position = Vector2(168, 624)
	p.velocity = Vector2.ZERO
	p.set_physics_process(false)
	p.camera.reset_smoothing()
	var lineup := Node2D.new()
	lineup.name = "Lineup"
	level.add_child(lineup)
	var specs := [
		[0, "guard", 1, 0.9],
		[1, "lunge", -1, 0.35],
		[2, "attack", 1, 0.45],
		[3, "chase", -1, 0.7],
	]
	for i in specs.size():
		var e: Node = ENEMY_SCENE.instantiate()
		e.set("enemy_type", int(specs[i][0]))
		e.position = Vector2(300.0 + 82.0 * float(i), 624.0)
		lineup.add_child(e)
		await get_tree().process_frame
		e.set_physics_process(false)
		e.dir = int(specs[i][2])
		e.state = String(specs[i][1])
		e.timer = 0.2
		e.anim_time = float(specs[i][3])
		e.guarding = e.state == "guard"
		e.velocity = Vector2.ZERO
		e._animate()
	await get_tree().create_timer(0.4).timeout
	await _shot("enemy_lineup")
	for e in lineup.get_children():
		if e is CharacterBody2D:
			print("enemigo tipo=%d estado=%s pos=%s" % [e.enemy_type, e.state, e.position])
	lineup.queue_free()
	await get_tree().process_frame

	# --- Daño y muerte del jugador: el arma debe ocultarse, sin duplicados ---
	p.set_physics_process(true)
	p.global_position = Vector2(168, 624)
	p.velocity = Vector2.ZERO
	p.invuln = 0.0
	p.take_damage(12.0, p.global_position + Vector2(60, 0))
	await get_tree().create_timer(0.12).timeout
	await _shot("player_hurt")
	print("hurt anim=%s state=%s weapon=%s" % [p.sprite.animation, p.state, String(GameState.get_weapon().name)])
	await get_tree().create_timer(0.5).timeout
	p.invuln = 0.0
	p.take_damage(9999.0, p.global_position + Vector2(60, 0))
	await get_tree().create_timer(0.45).timeout
	await _shot("player_death")
	print("death anim=%s dead=%s weapon=%s" % [p.sprite.animation, p.dead, String(GameState.get_weapon().name)])
	get_tree().quit()


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(SHOT_DIR + tag + ".png")
