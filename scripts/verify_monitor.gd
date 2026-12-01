extends Node
## Monitor temporal que sobrevive a los cambios de escena.

const SHOT_DIR := "C:/Users/johan/AppData/Local/Temp/opencode/shots/flow/"


func _ready() -> void:
	get_tree().change_scene_to_file("res://Scenes/Levels/Level1.tscn")
	for i in 3:
		await get_tree().create_timer(1.4).timeout
		var lvl := _level()
		if lvl == null:
			print("ERROR: nivel nulo en paso ", i)
			break
		await _shot("level%d" % (i + 1))
		print("paso %d scene=%s enemies=%d required=%d blocks=%d plats=%d spikes=%d locked=%s" % [
			i + 1,
			get_tree().current_scene.name,
			get_tree().get_nodes_in_group("enemies").size(),
			lvl.required_enemies,
			_count(lvl.world, "Block"),
			_count(lvl.world, "Platform"),
			_count(lvl.world, "Spikes"),
			lvl.exit_locked,
		])
		var p: Node = get_tree().get_first_node_in_group("player")
		print("  player=%s hp=%.0f anim=%s weapon=%s" % [
			p.global_position, GameState.health, p.sprite.animation, String(GameState.get_weapon().name)
		])
		if i < 2:
			await _shot("locked_level%d" % (i + 1))
			# Intentar cruzar la salida bloqueada: no debe cambiar de nivel.
			p.invuln = 99.0
			p.global_position = lvl.exit_area.global_position + Vector2(0, 40)
			await get_tree().create_timer(1.0).timeout
			print("  bloqueo activo: escena=%s barrier=%s" % [
				get_tree().current_scene.name, is_instance_valid(lvl.exit_barrier),
			])
			p.global_position = lvl.start_pos
			await get_tree().create_timer(0.3).timeout
			for e in get_tree().get_nodes_in_group("enemies"):
				if not e.is_in_group("boss"):
					e.take_damage(9999.0, e.global_position + Vector2(40, 0))
			await get_tree().create_timer(1.2).timeout
			print("  tras matar: killed=%d locked=%s label=%s barrier=%s" % [
				lvl.killed_enemies, lvl.exit_locked,
				lvl.gate_label.text if lvl.gate_label != null else "sin label",
				is_instance_valid(lvl.exit_barrier),
			])
			await _shot("unlocked_level%d" % (i + 1))
			var area: Node = lvl.exit_area
			if area != null:
				p.invuln = 99.0
				p.global_position = area.global_position + Vector2(0, 40)
				var t := 0.0
				while get_tree().current_scene == lvl and t < 6.0:
					await get_tree().process_frame
					t += get_process_delta_time()
				var g := 0
				while get_tree().current_scene == null and g < 120:
					await get_tree().process_frame
					g += 1
				print("  transicion tras %.2fs -> %s" % [
					t, get_tree().current_scene.name if get_tree().current_scene != null else "null"
				])
		else:
			var boss: Node = lvl.boss
			var p2: Node = get_tree().get_first_node_in_group("player")
			p2.invuln = 999.0
			p2.global_position = Vector2((lvl.boss_tile.x - 8) * 48, lvl.start_pos.y)
			await get_tree().create_timer(1.2).timeout
			print("  boss active=%s" % boss.active)
			await _shot("boss_active")
			boss.take_damage(2000.0, p2.global_position)
			await get_tree().create_timer(2.0).timeout
			print("  boss dead=%s" % boss.dead)
			await _shot("boss_dead")
			await get_tree().create_timer(2.2).timeout
			await _shot("victory")
			print("  victoria visible=%s kills=%d" % [
				get_tree().current_scene.get_node("GameUI").victory_panel.visible,
				GameState.kills,
			])
	print("FIN")
	get_tree().quit()


func _level() -> Node:
	var s := get_tree().current_scene
	return s if s != null and s.has_method("_adopt_baked_level") else null


func _count(node: Node, prefix: String) -> int:
	var n := 0
	if node == null:
		return 0
	for c in node.get_children():
		if String(c.name).begins_with(prefix):
			n += 1
	return n


func _shot(tag: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(SHOT_DIR + tag + ".png")
