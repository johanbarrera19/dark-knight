extends Node2D
## Capturas de verificación de Rael con espada.

const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const ENEMY_SCENE := preload("res://Scenes/Enemies/Enemy.tscn")
const OUT_DIR := "res://tools/showcase_player"

var player: Node2D
var dummy: Node2D


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	RenderingServer.set_default_clear_color(Color(0.055, 0.045, 0.075))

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

	GameState.selected_character = GameState.KNIGHT
	player = PLAYER_SCENE.instantiate()
	player.global_position = Vector2(0, 80)
	add_child(player)
	await get_tree().process_frame
	player.set_physics_process(false)
	player.camera.position_smoothing_enabled = false
	player.camera.make_current()
	player.camera.global_position = Vector2(0, 20)

	dummy = ENEMY_SCENE.instantiate()
	dummy.set("enemy_type", 2)
	dummy.global_position = Vector2(250, 80)
	add_child(dummy)
	await get_tree().process_frame
	dummy.set_physics_process(false)

	for direction in [1, -1]:
		player.sprite.flip_h = direction < 0
		var side := "derecha" if direction > 0 else "izquierda"
		for clip in ["idle", "run", "attack_strike", "combo2_strike", "combo3_strike",
				"guard_hold", "spectral_strike", "abyss_strike", "storm_finisher"]:
			await show_frame("rael_%s_%s" % [clip, side], clip, 0)
	get_tree().quit(0)


func show_frame(tag: String, anim: String, frame: int) -> void:
	player.sprite.play(anim)
	player.sprite.frame = mini(frame, player.sprite.sprite_frames.get_frame_count(anim) - 1)
	player.sprite.pause()
	player.sprite.position = Vector2(0, -48)
	player.sprite.scale = Vector2(0.40, 0.40)
	await capture(tag)


func capture(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("%s/%s.png" % [OUT_DIR, tag])
