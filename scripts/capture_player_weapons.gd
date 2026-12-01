extends Node
## Captura a Rael y su espada dentro del nivel 1.

const OUT_DIR := "res://tools/showcase_player"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	GameState.selected_character = GameState.KNIGHT
	var lvl: Node = (load("res://Scenes/Levels/Level1.tscn") as PackedScene).instantiate()
	add_child(lvl)
	await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	var player: Node = get_tree().get_first_node_in_group("player")
	player.set("invuln", 999.0)
	player.global_position = Vector2(900, 528)
	for c in lvl.get_node("Entities").get_children():
		if c.is_in_group("enemies"):
			c.set_physics_process(false)
	await get_tree().create_timer(0.4).timeout

	await capture("level1_rael_espada")
	player.set("facing", 1)
	Input.action_press("attack")
	await get_tree().create_timer(0.22).timeout
	Input.action_release("attack")
	await get_tree().create_timer(0.08).timeout
	await capture("level1_rael_corte")
	get_tree().quit(0)


func capture(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("%s/%s.png" % [OUT_DIR, tag])
