extends Node2D
## Capturas del Caballero Carmesí para revisión visual.

const LEVEL_SCENE := preload("res://Scenes/Levels/Level4.tscn")
const FIREBALL := preload("res://Scenes/Boss/CaballeroFireball.tscn")
const IMPACT := preload("res://Scenes/Boss/CaballeroImpact.tscn")
const SLASH := preload("res://Scenes/Boss/CaballeroSlash.tscn")
const OUT := "res://tools/caballero_shots"

var level: Node
var boss: Node
var player: Node


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	level = LEVEL_SCENE.instantiate()
	add_child(level)
	await get_tree().process_frame
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("player")
	boss = get_tree().get_first_node_in_group("boss")
	if boss == null or player == null:
		return
	boss.activate()
	await get_tree().create_timer(0.9).timeout
	boss.set_physics_process(false)
	player.invuln = 999.0
	player.global_position = boss.global_position + Vector2(-175.0, 0.0)
	player.velocity = Vector2.ZERO
	boss.facing = -1
	boss.sprite.flip_h = true
	await get_tree().process_frame
	await _show("idle", "01_idle")
	await _show("walk", "02_walk")
	await _show("run", "03_run")
	await _show("jump", "04_jump")
	await _show("fall", "05_fall")
	await _show("land", "06_land")
	await _show("attack_windup", "07_attack_windup")
	await _show("attack_slash", "08_attack_slash")
	await _show("fireball_windup", "09_fireball_windup")
	await _show("fireball_cast", "10_fireball_cast")
	await _show("combo", "11_combo")
	await _show("hurt", "12_hurt")
	await _show("death", "13_death")
	await _slash_shot()
	await _fireball_shot()
	await _impact_shot()
	get_tree().quit()


func _show(anim: String, name: String) -> void:
	if not boss.sprite.sprite_frames.has_animation(anim):
		return
	if anim.begins_with("fireball"):
		boss.state = anim
	elif anim == "hurt":
		boss.state = "idle"
	boss.sprite.play(StringName(anim))
	boss.sprite.frame = 0
	boss._update_visuals(0.016)
	await get_tree().process_frame
	await get_tree().process_frame
	await _shot(name)
	print("CAPTURE ", name, " anim=", boss.sprite.animation)


func _slash_shot() -> void:
	var fx := SLASH.instantiate()
	add_child(fx)
	fx.global_position = boss.global_position + Vector2(-40.0, -45.0)
	fx.scale = Vector2(-1.0, 1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	await _shot("14_slash_effect")
	print("CAPTURE 14_slash_effect")
	fx.queue_free()


func _fireball_shot() -> void:
	var ball := FIREBALL.instantiate()
	ball.direction = Vector2(-1, 0)
	ball.speed = 0.0
	ball.damage = 0.0
	add_child(ball)
	ball.global_position = boss.global_position + Vector2(-90.0, -40.0)
	await get_tree().process_frame
	await get_tree().process_frame
	await _shot("15_fireball_projectile")
	print("CAPTURE 15_fireball_projectile")
	ball.queue_free()


func _impact_shot() -> void:
	var fx := IMPACT.instantiate()
	add_child(fx)
	fx.global_position = player.global_position + Vector2(20.0, -38.0)
	await get_tree().process_frame
	await get_tree().process_frame
	await _shot("16_fireball_impact")
	print("CAPTURE 16_fireball_impact")
	fx.queue_free()


func _shot(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OUT, name])
