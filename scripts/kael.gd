extends "res://scripts/player.gd"

const FRAMES := preload("res://Assets/kael/frames.tres")
const COMBAT_FRAMES := preload("res://Assets/kael/combat/combat_frames.tres")
const DEFENSE_SPARKS := preload("res://Assets/kael/combat/guard_sparks.png")
const ART_SCALE := 0.55
const ORIGINAL_GROUND_Y := 70.0
const COMBAT_GROUND_Y := 72.0
# Uniform corrections measured against the upright idle drawing, by source atlas.
const COMBAT_ART_SCALE := {
	"guard_enter": 0.92,
	"guard_hold": 0.92,
	"guard_impact": 0.92,
	"guard_exit": 0.92,
	"air_attack": 0.94,
	"charged_attack": 0.94,
	"shadow_cut": 0.88,
	"steel_dance": 0.89,
	"blood_moon": 0.95,
}
const WALK_THRESHOLD := 12.0
const GUARD_EXIT_VISUAL_TIME := 0.27

var _getting_up := false
var _land_animation := false


func _ready() -> void:
	super._ready()
	sprite.sprite_frames = FRAMES
	_install_recharge_clips()
	_install_combat_clips()
	sprite.animation_finished.connect(_on_pose_finished)
	sprite.animation_changed.connect(_align_sprite_to_ground)
	sprite.play("idle")
	_align_sprite_to_ground()


func _align_sprite_to_ground() -> void:
	var scale_factor := ART_SCALE
	var ground_y := ORIGINAL_GROUND_Y
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, 0) as AtlasTexture
	if texture != null and texture.atlas != null:
		var atlas_name := texture.atlas.resource_path.get_file().get_basename()
		if COMBAT_ART_SCALE.has(atlas_name):
			scale_factor *= float(COMBAT_ART_SCALE[atlas_name])
			ground_y = COMBAT_GROUND_Y
	# Scale around the ground anchor. Atlas margins still place each pose inside its canvas.
	sprite.scale = Vector2.ONE * scale_factor
	sprite.position = Vector2(0, -ground_y * scale_factor)


func _play_hurt() -> void:
	_getting_up = true
	_land_animation = false
	sprite.stop()
	_play("hurt", true)


func fall_respawn(pos: Vector2) -> void:
	super.fall_respawn(pos)
	if not dead:
		_getting_up = true
		_land_animation = false


func _update_visuals(delta: float) -> void:
	sprite.flip_h = facing < 0
	if charge_light and state != "recharge":
		charge_light.energy = move_toward(charge_light.energy,0.0,delta*3.0) if state in ["normal","hurt"] else charge_light.energy
	if state == "normal" and not (sprite.animation == &"recharge_release" and sprite.is_playing() and absf(velocity.x) < 12.0 and is_on_floor()):
		if is_on_floor() and absf(velocity.x) > WALK_THRESHOLD:
			sprite.flip_h = velocity.x < 0.0
		_update_normal_animation()
	elif state != "hurt":
		_getting_up = false
		_land_animation = false
	_update_damage_and_camera_visuals(delta)


func _install_combat_clips() -> void:
	var frames := sprite.sprite_frames
	for clip in COMBAT_FRAMES.get_animation_names():
		if frames.has_animation(clip):
			frames.remove_animation(clip)
		frames.add_animation(clip)
		frames.set_animation_loop(clip, COMBAT_FRAMES.get_animation_loop(clip))
		frames.set_animation_speed(clip, COMBAT_FRAMES.get_animation_speed(clip))
		for index in COMBAT_FRAMES.get_frame_count(clip):
			frames.add_frame(clip, COMBAT_FRAMES.get_frame_texture(clip, index),
				COMBAT_FRAMES.get_frame_duration(clip, index))


func _on_pose_finished() -> void:
	if state == "block" and sprite.animation in [&"weapon_guard", &"guard_impact"]:
		_play("guard_hold")


func _handle_move(delta: float) -> void:
	var prior := sprite.animation
	var count := sprite.sprite_frames.get_frame_count(prior)
	var progress := (sprite.frame + sprite.frame_progress) / maxf(count, 1.0)
	super._handle_move(delta)
	# When guard is tapped again during a transition, resume near the current stance.
	if prior == &"weapon_guard" and sprite.animation == &"guard_recovery":
		_seek_guard_transition(1.0 - progress)
	elif prior == &"guard_recovery" and sprite.animation == &"weapon_guard":
		_seek_guard_transition(1.0 - progress)


func _seek_guard_transition(progress: float) -> void:
	var last_frame := sprite.sprite_frames.get_frame_count(sprite.animation) - 1
	var position_in_clip := clampf(progress, 0.0, 1.0) * last_frame
	sprite.set_frame_and_progress(floori(position_in_clip), fposmod(position_in_clip, 1.0))


func _fit_clip(animation: String, duration: float) -> void:
	if animation == "guard_recovery":
		super._fit_clip(animation, GUARD_EXIT_VISUAL_TIME)
		return
	if state == "special":
		var pose := attack_phase
		if attack_phase == "active":
			pose = "strike_%d" % _special_hit
		var skill_clip := "%s_%s" % [_special_sound, pose]
		if sprite.sprite_frames.has_animation(skill_clip):
			animation = skill_clip
	super._fit_clip(animation, duration)


func _guard_contact_fx() -> void:
	var sparks := Sprite2D.new()
	sparks.texture = DEFENSE_SPARKS
	sparks.hframes = 12
	sparks.scale = Vector2.ONE * 0.72
	sparks.flip_h = facing < 0
	sparks.z_index = 7
	get_parent().add_child(sparks)
	sparks.global_position = global_position + Vector2(facing * 26, -53)
	var animation := sparks.create_tween()
	animation.tween_property(sparks, "frame", 11, 0.19)
	animation.parallel().tween_property(sparks, "modulate:a", 0.0, 0.21).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	animation.tween_callback(sparks.queue_free)


func _update_normal_animation() -> void:
	if not is_on_floor():
		_land_animation = false
		_play("jump" if velocity.y < 0.0 else "fall")
		return
	if sprite.animation == &"guard_recovery" and sprite.is_playing() and not crouching and absf(velocity.x) <= WALK_THRESHOLD:
		return
	if _getting_up:
		if sprite.animation != &"get_up":
			_play("get_up")
		if sprite.is_playing() and absf(velocity.x) < 42.0:
			return
		_getting_up = false
	if land_squash == 1.0 and sprite.animation in [&"jump", &"fall"]:
		_land_animation = true
		_play("land")
	if _land_animation:
		if sprite.is_playing():
			return
		_land_animation = false
	if crouching:
		_play("crouch")
	else:
		_update_travel_animation(absf(velocity.x))


func _update_travel_animation(speed: float) -> void:
	if speed <= WALK_THRESHOLD:
		_play("idle")
		return

	var running := speed > SPEED + 15.0
	var animation := &"run" if running else &"walk"
	var previous := sprite.animation
	var previous_frame := sprite.frame
	var previous_progress := sprite.frame_progress
	_play(animation)
	if previous != animation and previous in [&"walk", &"run"]:
		# Both eight-frame strips start at the same phase of the step.
		sprite.set_frame_and_progress(previous_frame, previous_progress)
	var reference_speed := RUN_SPEED if running else SPEED
	sprite.speed_scale = clampf(speed / reference_speed, 0.4, 1.15)

func _perform_strike() -> void:
	super._perform_strike()
	if _show_melee_slash():
		_katana_trail(-33.0 if _aerial else -47.0)


func _show_melee_slash() -> bool:
	# The original grounded swings draw their blade arcs in the sprites.
	return attack_kind != "normal" or _aerial

func _special_impact() -> void:
	super._special_impact()
	if not _special.get("floor", false) or is_on_floor():
		_katana_trail(float(_special.get("y", -36.0)))

func _katana_trail(height: float) -> void:
	var trail := Sprite2D.new()
	trail.texture = preload("res://Assets/kael/katana_trail.png")
	trail.hframes = 12
	trail.flip_h = facing < 0
	trail.scale = Vector2.ONE * 0.77
	trail.z_index = 4
	get_parent().add_child(trail)
	trail.global_position = global_position + Vector2(facing * 34, height)
	var motion := trail.create_tween()
	motion.tween_property(trail, "frame", 11, 0.22)
	motion.tween_callback(trail.queue_free)

func _phase_anim(phase: String) -> String:
	if _aerial and attack_kind == "normal":
		return "air_" + phase
	if attack_kind == "charged":
		return "katana_charge_" + ("strike" if phase == "active" else phase)
	if attack_variant == 3:
		# Keep the fourth hit's gameplay and reuse the original finisher art.
		return "combo3_" + ("strike" if phase == "active" else phase)
	return super._phase_anim(phase)
