extends Node2D
## Herramienta temporal de verificación visual. No forma parte del juego.

const SHOT_DIR := "C:/Users/johan/AppData/Local/Temp/opencode/shots/run/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	GameState.selected_character = GameState.KNIGHT
	var level: Node = load("res://Scenes/Levels/Level1.tscn").instantiate()
	add_child(level)
	await get_tree().create_timer(1.2).timeout
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await get_tree().process_frame
	var p: CharacterBody2D = get_tree().get_first_node_in_group("player")
	var home := p.global_position
	await _shot("menu_free_idle")

	p.global_position = home
	p.velocity = Vector2.ZERO
	await get_tree().create_timer(0.35).timeout
	await _shot("rael_idle")

	Input.action_press("move_right")
	await _wait_anim(p, "walk", 1.0)
	await _shot("rael_walk")
	Input.action_press("run")
	await _wait_anim(p, "run", 1.0)
	await _shot("rael_run")
	Input.action_release("run")
	Input.action_release("move_right")
	await get_tree().create_timer(0.4).timeout

	p.global_position = home
	p.velocity = Vector2.ZERO
	await get_tree().create_timer(0.2).timeout
	Input.action_press("jump")
	await get_tree().process_frame
	Input.action_release("jump")
	await _wait_anim(p, "jump", 0.6)
	await get_tree().create_timer(0.12).timeout
	await _shot("rael_jump")

	await get_tree().create_timer(1.0).timeout
	p.global_position = home
	p.velocity = Vector2.ZERO
	await get_tree().create_timer(0.25).timeout
	Input.action_press("attack")
	await _wait_anim(p, "attack_windup", 0.6)
	await _shot("rael_atk_windup")
	await _wait_anim(p, "attack_strike", 0.6)
	await _shot("rael_atk_strike")
	Input.action_release("attack")
	await get_tree().create_timer(0.7).timeout
	p.global_position = home
	p.velocity = Vector2.ZERO

	Input.action_press("block")
	await _wait_anim(p, "weapon_guard", 0.6)
	await get_tree().create_timer(0.1).timeout
	await _shot("rael_block")
	Input.action_release("block")
	await get_tree().create_timer(0.3).timeout

	Input.action_press("move_left")
	await get_tree().create_timer(0.35).timeout
	Input.action_release("move_left")
	await get_tree().create_timer(0.45).timeout
	await _shot("rael_left")
	print("Rael pos=%s anim=%s frame=%d weapon_tex=%s" % [
		p.global_position, p.sprite.animation, p.sprite.frame,
		String(GameState.get_weapon().icon),
	])
	get_tree().quit()


func _wait_anim(p: Node, anim: String, timeout: float) -> void:
	var t := 0.0
	while p.sprite.animation != anim and t < timeout:
		await get_tree().process_frame
		t += get_process_delta_time()


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(SHOT_DIR + tag + ".png")
