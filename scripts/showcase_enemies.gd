extends Node2D
## Showcase de verificación visual: los 5 enemigos, ambos sentidos y sus acciones.
## Ejecutar con: godot --path . res://Scenes/EnemyShowcase.tscn

const ENEMY_SCENE := preload("res://Scenes/Enemies/Enemy.tscn")
const OUT_DIR := "res://tools/showcase"

var enemies: Array[CharacterBody2D] = []
var names := ["Esqueleto", "Vampiro", "Zombi", "Hombre Lobo", "Zombi Soldado"]


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	RenderingServer.set_default_clear_color(Color(0.055, 0.045, 0.075))
	var cam := Camera2D.new()
	cam.enabled = true
	cam.position = Vector2.ZERO
	add_child(cam)

	var bg := ColorRect.new()
	bg.position = Vector2(-320, -180)
	bg.size = Vector2(640, 360)
	bg.color = Color(0.075, 0.06, 0.10)
	bg.z_index = -10
	add_child(bg)

	var floor_rect := ColorRect.new()
	floor_rect.position = Vector2(-320, 82)
	floor_rect.size = Vector2(640, 3)
	floor_rect.color = Color(0.28, 0.25, 0.32)
	floor_rect.z_index = -5
	add_child(floor_rect)

	var xs := [-256.0, -128.0, 0.0, 128.0, 256.0]
	for i in 5:
		var e: CharacterBody2D = ENEMY_SCENE.instantiate()
		e.set("enemy_type", i)
		e.position = Vector2(xs[i], 80)
		add_child(e)
		enemies.append(e)
		var label := Label.new()
		label.text = names[i]
		label.position = Vector2(xs[i] - 42, 88)
		label.size = Vector2(84, 16)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 7)
		label.add_theme_color_override("font_color", Color(0.85, 0.82, 0.9))
		add_child(label)

	await get_tree().process_frame
	for e in enemies:
		e.set_physics_process(false)
		e.set("dead", false)
		e.set("hurt_timer", 0.0)
		e.set("state", "idle")
		e.set("velocity", Vector2.ZERO)
		e.set("dir", 1)
		e.call("_animate")
	await get_tree().process_frame
	for i in 5:
		var e := enemies[i]
		var asp := e.get_node("Sprite") as AnimatedSprite2D
		var tex := asp.sprite_frames.get_frame_texture(asp.animation, asp.frame)
		print("DEBUG %s anim=%s scale=%s data_scale=%s frame_size=%s" % [
			names[i], asp.animation, str(asp.scale), str(e.get("data").get("scale")),
			str(tex.get_size()) if tex != null else "null"
		])
	await capture("lineup_right_idle")

	for e in enemies:
		e.set("dir", -1)
		e.call("_animate")
	await capture("lineup_left_idle")

	# Una acción por tipo, con el resto oculto para ver el detalle.
	for i in 5:
		for j in 5:
			enemies[j].visible = (i == j)
			enemies[j].set("dir", 1)
			enemies[j].call("_animate")
		var e := enemies[i]
		e.position = Vector2(0, 80)
		e.visible = true
		e.set("dead", false)
		e.set("hurt_timer", 0.0)
		e.set("state", "idle")
		e.set("velocity", Vector2.ZERO)
		e.call("_animate")
		await capture("type%d_idle_right" % i)

		e.set("dir", -1)
		e.call("_animate")
		await capture("type%d_idle_left" % i)

		e.set("dir", 1)
		e.set("state", "chase")
		e.set("velocity", Vector2.ZERO)
		e.call("_animate")
		await get_tree().create_timer(0.12).timeout
		await capture("type%d_run_right" % i)

		e.set("state", "attack")
		e.set("velocity", Vector2.ZERO)
		e.call("_animate")
		await get_tree().create_timer(0.16).timeout
		await capture("type%d_attack_right" % i)

		e.set("state", "guard")
		e.set("velocity", Vector2.ZERO)
		e.call("_animate")
		await get_tree().create_timer(0.10).timeout
		await capture("type%d_defend_right" % i)

		e.set("state", "patrol")
		e.set("velocity", Vector2(0, -200))
		e.call("_animate")
		await get_tree().create_timer(0.06).timeout
		await capture("type%d_jump_right" % i)

		e.set("velocity", Vector2.ZERO)
		e.set("state", "patrol")
		e.set("hurt_timer", 0.25)
		e.call("_animate")
		await get_tree().create_timer(0.06).timeout
		await capture("type%d_hurt_right" % i)

		e.set("hurt_timer", 0.0)
		e.set("dir", -1)
		e.set("state", "attack")
		e.call("_animate")
		await get_tree().create_timer(0.16).timeout
		await capture("type%d_attack_left" % i)

		e.set("dead", true)
		e.call("_animate")
		await get_tree().create_timer(0.35).timeout
		await capture("type%d_death" % i)

		e.set("dead", false)
		e.position = Vector2(xs[i], 80)
		e.visible = true
		e.set("dir", 1)
		e.set("state", "idle")
		e.call("_animate")

	await get_tree().process_frame
	get_tree().quit(0)


func capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		print("capture failed: ", file_name)
		return
	img.save_png("%s/%s.png" % [OUT_DIR, file_name])
	print("capturado ", file_name)
