extends Node
## Capturas de la campaña con sus encuentros.

const LEVELS := GameState.LEVEL_SCENES
const OUT_DIR := "res://tools/showcase"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for idx in LEVELS.size():
		var lvl: Node = (load(LEVELS[idx]) as PackedScene).instantiate()
		add_child(lvl)
		await get_tree().process_frame
		await get_tree().create_timer(0.6).timeout
		var player: Node = get_tree().get_first_node_in_group("player")
		if player != null:
			player.set("invuln", 999.0)
		var enemies: Array = []
		for c in lvl.get_node("Entities").get_children():
			if c.is_in_group("enemies") and not c.is_in_group("boss"):
				enemies.append(c)
		enemies.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
		if enemies.is_empty():
			print("NIVEL %d SIN ENEMIGOS" % (idx + 1))
			lvl.queue_free()
			await get_tree().process_frame
			continue
		# Coloca al jugador junto al grupo central de enemigos.
		var anchor: Node = enemies[clampi(enemies.size() / 2, 0, enemies.size() - 1)]
		if player != null:
			player.global_position = anchor.global_position + Vector2(-70, -20)
			player.set("velocity", Vector2.ZERO)
		await get_tree().create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img != null:
			img.save_png("%s/level%d.png" % [OUT_DIR, idx + 1])
		var types := {}
		var states := {}
		for e in enemies:
			var t := int(e.get("enemy_type"))
			types[t] = int(types.get(t, 0)) + 1
			states[str(e.get("state"))] = int(states.get(str(e.get("state")), 0)) + 1
		print("NIVEL %d: %d enemigos tipos=%s estados=%s" % [idx + 1, enemies.size(), str(types), str(states)])
		lvl.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	get_tree().quit(0)
