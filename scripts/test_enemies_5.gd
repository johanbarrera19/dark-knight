extends Node
## Verificación integral del sistema de 5 enemigos.
## - Los 5 tipos cargan SpriteFrames con las 8 animaciones.
## - Cada animación tiene varios frames distintos.
## - Las animaciones de estado y el giro izquierda/derecha funcionan.
## - Cada nivel contiene los encuentros previstos para su dificultad.

const ENEMY_SCENE := preload("res://Scenes/Enemies/Enemy.tscn")
const BOSS_SCENE := preload("res://Scenes/Boss/Boss.tscn")
const LEVELS := GameState.LEVEL_SCENES
const ENCOUNTER_TYPES := [[0, 2], [1, 2], [2, 3, 4], [0, 1, 3, 4]]
const REQUIRED := ["idle", "walk", "run", "jump", "attack", "hurt", "death", "defend"]
const TYPE_NAMES := ["Esqueleto", "Vampiro", "Zombi", "Hombre Lobo", "Curandero infectado"]

var failures: Array[String] = []
var checks := 0


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)
		print("  FALLO: ", msg)


func _ready() -> void:
	print("==================================================")
	print("  VERIFICACIÓN DEL SISTEMA DE 5 ENEMIGOS")
	print("==================================================")
	await get_tree().process_frame
	await test_types()
	await test_levels()
	await test_specific_scenes()
	await test_boss()
	Sfx.stop_music()
	await get_tree().create_timer(1.5).timeout
	print("\n--------------------------------------------------")
	if failures.is_empty():
		print("OK: %d comprobaciones superadas." % checks)
		print("LOS 5 TIPOS DE ENEMIGOS FUNCIONAN Y APARECEN EN LOS NIVELES.")
		get_tree().quit(0)
	else:
		print("FALLOS: %d de %d comprobaciones." % [failures.size(), checks])
		for f in failures:
			print(" - ", f)
		get_tree().quit(1)


func test_types() -> void:
	print("\n[1] Tipos de enemigo, animaciones y direcciones")
	for t in 5:
		var e: CharacterBody2D = ENEMY_SCENE.instantiate()
		e.set("enemy_type", t)
		add_child(e)
		await get_tree().process_frame
		var data: Dictionary = e.get("data")
		var asp := e.get_node_or_null("Sprite") as AnimatedSprite2D
		check(data.get("name", "") == TYPE_NAMES[t], "tipo %d nombre=%s" % [t, data.get("name", "?")])
		check(asp != null, "tipo %d sin AnimatedSprite2D" % t)
		if asp == null or asp.sprite_frames == null:
			check(false, "tipo %d sin SpriteFrames" % t)
			e.queue_free()
			continue
		var sf := asp.sprite_frames
		for anim in REQUIRED:
			check(sf.has_animation(anim), "tipo %d falta animación %s" % [t, anim])
			if not sf.has_animation(anim):
				continue
			var count := sf.get_frame_count(anim)
			check(count >= 2, "tipo %d animación %s tiene %d frames" % [t, anim, count])
			var hashes := {}
			for i in count:
				var tex := sf.get_frame_texture(anim, i)
				if tex == null:
					check(false, "tipo %d %s frame %d textura nula" % [t, anim, i])
					continue
				var img := tex.get_image()
				if img == null:
					check(false, "tipo %d %s frame %d imagen nula" % [t, anim, i])
					continue
				hashes[hash(img.get_data())] = true
			check(hashes.size() >= mini(2, count), "tipo %d %s sin cambios visibles (%d únicos)" % [t, anim, hashes.size()])

		# hitbox y escala
		var body := e.get_node("Body") as CollisionShape2D
		check(body != null and body.shape != null, "tipo %d sin hitbox" % t)
		check(int(e.collision_layer) == 4, "tipo %d collision_layer=%d" % [t, int(e.collision_layer)])
		check(int(e.collision_mask) == 1, "tipo %d collision_mask=%d" % [t, int(e.collision_mask)])
		check(float(data.get("scale", 0.0)) > 0.0, "tipo %d escala inválida" % t)

		# estado -> animación
		e.set("state", "patrol")
		e.set("dead", false)
		e.set("hurt_timer", 0.0)
		e.set("velocity", Vector2.ZERO)
		e.call("_animate")
		check(asp.animation == "walk", "tipo %d patrol esperaba walk, obtuvo %s" % [t, asp.animation])
		e.set("state", "chase")
		e.call("_animate")
		check(asp.animation == "idle", "tipo %d persigue sin desplazarse" % t)
		e.velocity = Vector2(80, 0)
		e.call("_animate")
		check(asp.animation == "run", "tipo %d chase esperaba run, obtuvo %s" % [t, asp.animation])
		e.set("state", "patrol")
		e.set("velocity", Vector2(0, -200))
		e.call("_animate")
		check(asp.animation == "jump", "tipo %d aire esperaba jump, obtuvo %s" % [t, asp.animation])
		e.set("velocity", Vector2.ZERO)
		e.set("state", "guard")
		e.call("_animate")
		check(asp.animation == "defend", "tipo %d guard esperaba defend, obtuvo %s" % [t, asp.animation])
		e.set("state", "attack")
		e.call("_animate")
		check(asp.animation == "attack", "tipo %d attack esperaba attack, obtuvo %s" % [t, asp.animation])
		e.set("state", "patrol")
		e.set("hurt_timer", 0.2)
		e.call("_animate")
		check(asp.animation == "hurt", "tipo %d hurt esperaba hurt, obtuvo %s" % [t, asp.animation])
		e.set("hurt_timer", 0.0)
		e.set("dead", true)
		e.call("_animate")
		check(asp.animation == "death", "tipo %d muerto esperaba death, obtuvo %s" % [t, asp.animation])
		e.set("dead", false)

		# dirección derecha / izquierda
		e.set("state", "patrol")
		e.set("dir", 1)
		e.call("_animate")
		check(asp.flip_h == false, "tipo %d derecha debería flip_h=false" % t)
		e.set("dir", -1)
		e.call("_animate")
		check(asp.flip_h == true, "tipo %d izquierda debería flip_h=true" % t)

		print("  OK tipo %d [%s] anims=%d dir/escala/hitbox verificados" % [
			t, data.get("name", "?"), sf.get_animation_names().size()
		])
		e.queue_free()
		await get_tree().process_frame


func test_levels() -> void:
	print("\n[2] Distribución de los 5 tipos en los niveles")
	for path in LEVELS:
		var lvl: Node = (load(path) as PackedScene).instantiate()
		add_child(lvl)
		await get_tree().process_frame
		await get_tree().process_frame
		var entities: Node = lvl.get_node_or_null("Entities")
		check(entities != null, "%s sin Entities" % path)
		var counts := {}
		var total := 0
		for c in entities.get_children():
			if not c.is_in_group("enemies") or c.is_in_group("boss"):
				continue
			total += 1
			var t := int(c.get("enemy_type"))
			counts[t] = int(counts.get(t, 0)) + 1
			var asp := c.get_node_or_null("Sprite") as AnimatedSprite2D
			check(asp != null and asp.sprite_frames != null, "%s %s sin frames" % [path, c.name])
			if asp != null and asp.sprite_frames != null:
				for anim in REQUIRED:
					check(asp.sprite_frames.has_animation(anim), "%s %s falta %s" % [path, c.name, anim])
			var body := c.get_node_or_null("Body") as CollisionShape2D
			check(body != null and body.shape != null, "%s %s sin hitbox" % [path, c.name])
			check(int(c.collision_layer) == 4, "%s %s collision_layer=%d" % [path, c.name, int(c.collision_layer)])
		check(total >= 5, "%s solo %d enemigos" % [path, total])
		var expected: Array = ENCOUNTER_TYPES[int(lvl.get("level_index"))]
		for t in 5:
			check(counts.has(t) == (t in expected), "%s distribución inesperada para %s" % [path, TYPE_NAMES[t]])
		check(int(lvl.get("required_enemies")) >= 5, "%s required_enemies=%d" % [path, int(lvl.get("required_enemies"))])
		print("  %s: %d enemigos, tipos=%s" % [path.get_file(), total, str(counts)])

		# Los enemigos comunes se contabilizan independientemente del guardián.
		var player: Node = get_tree().get_first_node_in_group("player")
		if player != null:
			player.set("invuln", 999.0)
		var req := int(lvl.get("required_enemies"))
		for c in entities.get_children():
			if c.is_in_group("enemies") and not c.is_in_group("boss"):
				c.take_damage(9999.0, c.global_position + Vector2(40, 0))
		await get_tree().create_timer(1.4).timeout
		check(int(lvl.get("killed_enemies")) == req, "%s killed=%d esperado=%d" % [
			path.get_file(), int(lvl.get("killed_enemies")), req
		])
		check(not lvl.can_enter_section(2) and not lvl._arena_started,
			"%s no debe saltar de la primera fase al jefe" % path.get_file())
		print("    muerte/salida OK (killed=%d, locked=%s)" % [
			int(lvl.get("killed_enemies")), str(lvl.get("exit_locked"))
		])
		lvl.queue_free()
		await get_tree().process_frame


func test_specific_scenes() -> void:
	print("\n[3] Escenas específicas de los 3 enemigos nuevos")
	var scenes := [
		["res://Scenes/Enemies/Esqueleto.tscn", 0],
		["res://Scenes/Enemies/HombreLobo.tscn", 3],
		["res://Scenes/Enemies/ZombieSoldado.tscn", 4],
	]
	for entry in scenes:
		var path: String = entry[0]
		var expected: int = entry[1]
		var e: CharacterBody2D = (load(path) as PackedScene).instantiate()
		add_child(e)
		await get_tree().process_frame
		check(int(e.get("enemy_type")) == expected, "%s tipo=%d esperado=%d" % [path.get_file(), int(e.get("enemy_type")), expected])
		var asp := e.get_node_or_null("Sprite") as AnimatedSprite2D
		check(asp != null and asp.sprite_frames != null, "%s sin frames" % path.get_file())
		if asp != null and asp.sprite_frames != null:
			for anim in REQUIRED:
				check(asp.sprite_frames.has_animation(anim), "%s falta %s" % [path.get_file(), anim])
		print("  OK %s" % path.get_file())
		e.queue_free()
		await get_tree().process_frame


func test_boss() -> void:
	print("\n[4] Jefe (compatibilidad de recursos)")
	var boss: CharacterBody2D = BOSS_SCENE.instantiate()
	add_child(boss)
	await get_tree().process_frame
	var asp := boss.get_node_or_null("Sprite") as AnimatedSprite2D
	check(asp != null and asp.sprite_frames != null, "jefe sin SpriteFrames")
	if asp != null and asp.sprite_frames != null:
		for anim in ["idle", "walk", "run", "jump", "fall", "land", "attack_windup", "attack_slash", "attack_recover", "fireball_windup", "fireball_cast", "combo", "hurt", "death", "intro", "turn"]:
			check(asp.sprite_frames.has_animation(anim), "jefe falta %s" % anim)
		print("  OK jefe anims=%d" % asp.sprite_frames.get_animation_names().size())
	boss.queue_free()
	await get_tree().process_frame
