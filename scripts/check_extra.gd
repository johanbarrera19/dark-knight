extends Node2D
## Herramienta temporal: comprueba que los enemigos añadidos queden sobre
## suelo sólido y fuera de pinchos, plataformas y muros.


func _ready() -> void:
	for idx in 3:
		var level: Node = load("res://Scenes/Levels/Level%d.tscn" % (idx + 1)).instantiate()
		add_child(level)
		await get_tree().create_timer(1.4).timeout
		print("NIVEL %d required=%d locked=%s" % [idx + 1, level.required_enemies, level.exit_locked])
		var body_row := String(level.map_rows[maxi(0, level.height - 3)])
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.is_in_group("boss"):
				continue
			var col := int(floor(e.global_position.x / 48.0))
			var ch := body_row[clampi(col, 0, body_row.length() - 1)]
			print("  %s tipo=%d pos=(%.0f,%.0f) piso=%s celda='%s'" % [
				e.name, e.enemy_type, e.global_position.x, e.global_position.y,
				e.is_on_floor(), ch,
			])
		level.queue_free()
		await get_tree().process_frame
	get_tree().quit()
