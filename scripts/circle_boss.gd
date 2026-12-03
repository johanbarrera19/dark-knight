extends CharacterBody2D

signal finished
signal phase_shifted(number: int)
signal reinforcements_called

const DATA := preload("res://scripts/circle_boss_data.gd")
const EFFECT := preload("res://scripts/boss_pattern_effect.gd")
const ATTACK_VISUAL := preload("res://scripts/boss_attack_visual.gd")
const SHADOW := preload("res://Assets/fx/shadow.png")
const SIGIL_ROWS := {"guardian":0,"countess":1,"cerberus":2,"king":3,"wrath":1,"heresy":3}
const COMBAT_ART := [
	preload("res://Assets/boses/acheron/combat.png"),
	preload("res://Assets/boses/minos/combat.png"),
	preload("res://Assets/boses/cerbero/combat.png"),
	preload("res://Assets/boses/pluton/combat.png")
]
const ULTIMATES := ["crossing", "sentence", "trinity", "bankrupt", "styx_flood", "dis_damnation", "bull_fury", "gerion_final", "last_blizzard"]
const ULTIMATE_COST := 43.0
const MOTION_CONTACTS := {
	"heavy": [2], "slash": [2], "riposte": [2], "slam": [2],
	"combo": [2, 7], "triple_bite": [2, 7, 11], "cast": [1], "blink": [1, 4], "invocation": [1],
}
const INVOCATIONS := preload("res://Assets/fx/infernal_invocations.png")
const CHAIN := preload("res://Assets/boses/minos/chains.png")
const LIGHT := preload("res://Assets/fx/light.png")
const RELEASE_ART := preload("res://Assets/boses/cast_releases.png")
const CAST_FOLDERS := ["acheron", "minos", "cerbero", "pluton"]

enum State { WAIT, INTRO, IDLE, SELECT, WINDUP, ACTIVE, RECOVER, MOVE, PHASE, HURT, DEAD }

var profile: Dictionary
var reward_key := ""
var arena := Vector2.ZERO
var is_miniboss := false
var active := false
var dead := false
var hp := 0.0
var max_hp := 0.0
var phase := 0
var state := State.WAIT
var sprite: AnimatedSprite2D
var player: CharacterBody2D
var facing := -1
var _turn_left := 0.0
var _landing_left := 0.0
var _clock := 0.0
var _duration := 0.0
var energy := 0.0
var elapsed := 0.0
var cooldowns := {}
var _pattern := 0
var _move_age := 0.0
var _attack: Array
var _attack_type := ""
var _phase_opening := false
var _move_dir := 1
var _retreat_cooldown := 0.0
var _summon_phase := 0
var _scheduled_hits: Array[float]
var _landed := false
var _last_hit := -100.0
var _body: CollisionShape2D
var _light: PointLight2D
var _flash := 0.0
var _stagger_until := 0.0
var _followup_side := 1
var _last_attack_key := ""
var _base_frames: SpriteFrames
var _cast_frames: SpriteFrames
var _phase_frames: SpriteFrames
var _motion_marks := PackedFloat32Array()
var _motion_trail: Sprite2D
var _motion_trail_left := 0.0
var _cast_key := ""
var _cast_contacts: PackedInt32Array
var _cast_times: Array[float]
var _cast_contact_index := 0
var _cast_started := false
var _last_release := 0.0
var _intro_voice_pending := false
var _next_dash_wake := 0.0


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	collision_layer = 0
	collision_mask = 1
	if profile.has("summon_title"):
		_summon_phase = -1
	hp = float(profile.health)
	max_hp = hp
	energy = profile.get("energy", 0.0)
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = profile.body
	_body.shape = shape
	_body.position.y = -shape.size.y * 0.5
	add_child(_body)
	var shadow := Sprite2D.new()
	shadow.texture = SHADOW
	shadow.modulate = Color(0, 0, 0, 0.52)
	shadow.scale = Vector2(maxf(0.7, shape.size.x / 45.0), 0.61)
	add_child(shadow)
	sprite = AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.scale = Vector2.ONE * float(profile.scale)
	sprite.offset.y = float(profile.offset)
	sprite.modulate = profile.tint
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if profile.has("motion"):
		_motion_trail = Sprite2D.new()
		_motion_trail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_motion_trail.hide()
		add_child(_motion_trail)
	add_child(sprite)
	_light = PointLight2D.new()
	_light.texture = LIGHT
	_light.color = profile.effect
	_light.energy = 0.35
	_light.texture_scale = 1.0 if is_miniboss else 1.6
	_light.position = Vector2(0, -shape.size.y * 0.53)
	add_child(_light)
	if visible or not GameState.handheld:
		_load_animation()
	if not visible:
		_light.enabled = false
		set_physics_process(false)


func _load_animation() -> void:
	if _base_frames != null:
		return
	_base_frames = load(profile.get("motion", profile.frames))
	sprite.sprite_frames = _base_frames
	if not is_miniboss and not profile.has("element"):
		var folder: String = CAST_FOLDERS[SIGIL_ROWS[profile.audio]]
		_cast_frames = load("res://Assets/boses/%s/casts.tres" % folder)
	_play("idle")


func activate() -> void:
	if active or dead:
		return
	player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if not is_instance_valid(player) or player.dead:
		return
	_load_animation()
	_light.enabled = true
	set_physics_process(true)
	active = true
	collision_layer = 4
	Sfx.boss_started(self)
	_face_player()
	GameState.show_boss(profile.name, max_hp, profile.get("portrait", ""), not is_miniboss)
	GameState.boss_energy_changed.emit(energy, energy)
	_announce("")
	_enter(State.INTRO, 0.98, "intro")
	FX.dust(get_parent(), global_position, 18)
	if get_tree().paused:
		_intro_voice_pending = true
	else:
		_voice("roar" if _is_cerberus() else "intro", "boss", 4)
	GameState.shake(3.0)


func _physics_process(delta: float) -> void:
	if dead:
		return
	if _intro_voice_pending:
		_intro_voice_pending = false
		_voice("roar" if _is_cerberus() else "intro", "boss", 4)
	if not is_on_floor():
		velocity.y = minf(750.0, velocity.y + delta * 1530.0)
	_clock += delta
	if _casting():
		_update_cast_pose()
	elif profile.has("motion"):
		_update_motion_pose(delta)
	_flash = move_toward(_flash, 0.0, delta * 6.0)
	var base: Color = profile.tint
	if profile.has("phase_names"):
		base = base.lerp(Color("#a8ccff") if phase == 1 else Color("#d2a5e5"), 0.23 * phase)
	sprite.modulate = base.lerp(Color(1.3, 0.74, 0.56), _flash)
	if is_miniboss:
		_light.energy = 0.35 + phase * 0.13 + (0.40 if state in [State.WINDUP, State.PHASE] else 0.0)
	else:
		var phase_shimmer := 0.11 * sin(PI * clampf(_clock / _duration, 0.0, 1.0)) if state == State.PHASE else 0.0
		_light.energy = 0.36 + phase * 0.045 + phase_shimmer + (0.40 if state == State.WINDUP else 0.0)
	if not active or not is_instance_valid(player) or player.dead:
		velocity.x = 0.0
	else:
		elapsed += delta
		var maximum: float = profile.get("energy", 0.0)
		if energy < maximum:
			var previous := floori(energy)
			energy = minf(maximum, energy + delta * (float(profile.get("charge_rate", 9.0)) + phase))
			if floori(energy) != previous:
				GameState.boss_energy_changed.emit(energy, maximum)
		_advance_state(delta)
	var airborne := not is_on_floor()
	move_and_slide()
	if state == State.MOVE and is_on_floor() and absf(velocity.x) > 65.0:
		if _clock <= delta or fmod(_clock, .31) < delta:
			_voice("step", "quake", 1, -6.0)
	if not is_miniboss and state == State.MOVE:
		_turn_left = maxf(0, _turn_left - delta)
		_landing_left = maxf(0, _landing_left - delta)
		if airborne and is_on_floor():
			_landing_left = 0.14
		var gait := "pursuit" if absf(player.position.x - position.x) > 180 else "walk"
		if not is_on_floor():
			gait = "jump" if velocity.y < 0 else "fall"
		elif _landing_left > 0:
			gait = "land"
		elif _turn_left > 0:
			gait = "turn"
		elif facing != _move_dir:
			gait = "dash"
		if sprite.animation != StringName(gait):
			_play(gait)
	# Match locomotion frames to actual ground speed so heavy bosses do not slide
	# in place when stopped by the player or the edge of the arena.
	if state == State.MOVE and sprite.sprite_frames.has_animation(sprite.animation):
		var stride := 187.0 * float(profile.pace)
		sprite.speed_scale = clampf(absf(velocity.x) / maxf(stride, 1.0), 0.30, 1.5)
	# Secondary motion is applied to the original, unscaled sprite sheet.
	# Tie each step to real displacement and return to the original anchor
	# at the end of every action, including interruption by a hit.
	var motion := clampf(absf(velocity.x) / 150.0, 0.0, 1.0) if state == State.MOVE and is_on_floor() else 0.0
	var beat := sin(_clock * (13.0 if _is_cerberus() else 10.0))
	var swing := sin(PI * clampf(_clock / maxf(_duration, 0.01), 0.0, 1.0)) if state == State.ACTIVE else 0.0
	var settle := sin(PI * clampf(_clock / maxf(_duration, 0.01), 0.0, 1.0)) if state == State.RECOVER else 0.0
	sprite.position.y = 0.0 if _casting() else -absf(beat) * motion * (2.0 if _is_cerberus() else 1.3) + settle * 0.8
	sprite.rotation = 0.0 if _casting() else deg_to_rad(facing * (beat * motion * 0.7 + swing * (1.5 if _is_cerberus() else 2.1)))
	if airborne and is_on_floor() and active and not is_miniboss and state == State.ACTIVE and _attack_type == "leap" and not _landed:
		_landed = true
		_scheduled_hits.clear()
		_impact()
		_enter(State.RECOVER, float(_attack[7]), "land")
		_announce("")
	if active:
		var clearance := float(profile.body.x) * 0.5 + 7.0
		global_position.x = clampf(global_position.x, arena.x + clearance, arena.y - clearance)
	queue_redraw()


func _advance_state(delta: float) -> void:
	match state:
		State.INTRO, State.PHASE, State.HURT, State.IDLE, State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, delta * 2200.0)
			if _clock >= _duration:
				if state == State.IDLE:
					_enter(State.SELECT, 0.0, "idle")
				else:
					_enter(State.IDLE, 0.12, "idle")
		State.SELECT:
			if phase < _phase_from_health():
				_next_phase()
			else:
				_choose_attack()
		State.MOVE:
			_face_player()
			velocity.x = _move_dir * (187.0 + phase * 28.0) * float(profile.pace)
			if _move_dir != facing and (_retreat_cooldown <= elapsed or absf(player.position.x-position.x)>195):
				_move_dir = facing
			if _clock >= _duration:
				_enter(State.SELECT, 0.0, "idle")
		State.WINDUP:
			if _clock >= _duration:
				_start_attack()
		State.ACTIVE:
			_update_attack(delta)


func _phase_from_health() -> int:
	var result := 0
	for threshold: float in profile.thresholds:
		if hp <= max_hp * threshold:
			result += 1
	return result


func _next_phase() -> void:
	phase += 1
	phase_shifted.emit(phase)
	_pattern = 0
	_phase_opening = true
	if not is_miniboss and profile.phases[phase][0] in ULTIMATES:
		energy = maxf(energy, ULTIMATE_COST)
		GameState.boss_energy_changed.emit(energy, profile.energy)
	velocity.x = 0.0
	_enter(State.PHASE, 1.08, "intro" if is_miniboss else "phase")
	_announce("" if profile.has("phase_names") else ("Furia" if phase == 2 else "Cambio de fase"))
	if profile.has("phase_frames"):
		ATTACK_VISUAL.emit(get_parent(), global_position, "crystal", "ice", 102 + phase * 31, facing, .76)
		FX.spark(get_parent(), global_position + _light.position, Color("#c1dcfd"), 24)
	FX.spark(get_parent(), global_position + _light.position, profile.effect, 31 if is_miniboss else 6)
	if is_miniboss:
		FX.dust(get_parent(), global_position, 24)
	_voice("howl" if _is_cerberus() else "phase", "quake", 4)
	GameState.shake(5.0 if is_miniboss else 1.1)


func _choose_attack() -> void:
	_face_player()
	var gap := player.global_position - global_position
	var pool: Array = profile.phases[phase]
	if not is_miniboss and phase > 0 and not _phase_opening and pool.size() > 2 and randf() < 0.32:
		_pattern = (_pattern + randi_range(1, pool.size()-2)) % pool.size()
	var distance := absf(gap.x)
	_move_dir = facing
	if not is_miniboss and (phase > _summon_phase or (profile.has("summon_title") and _summon_phase < 0 and elapsed > 11)) and not _phase_opening and distance < 420:
		var labels := ["Procesión de los difuntos","Convocatoria del juez","Jauría del osario","Vigías de la bóveda"]
		var title: String = String(profile.summon_title) if profile.has("summon_title") else (["Almas de la Estigia", "Custodios de los sepulcros", "Hueste del laberinto"][int(profile.cue_row)] if profile.has("cue_row") else labels[SIGIL_ROWS[profile.audio]])
		_attack = [title,"invocation","summon",0,420,0.92,0.52,0.88,0,0]
		_attack_type = "summon"
		_cast_key = "summon"
		_summon_phase = phase
		velocity.x = 0
		_enter(State.WINDUP,0.92,"charge")
		_announce(_attack[0])
		return
	if not is_miniboss and phase > 0 and not _phase_opening and distance < 77 and elapsed > _retreat_cooldown:
		var free_space := position.x-arena.x if facing > 0 else arena.y-position.x
		if free_space > 220:
			_retreat_cooldown = elapsed + 7.0
			_move_dir = -facing
			_enter(State.MOVE,0.52,"dash")
			return
	for offset in pool.size():
		var index := (_pattern + offset) % pool.size()
		var candidate: Array = DATA.ATTACKS[pool[index]]
		if distance < float(candidate[3]) or distance > float(candidate[4]):
			continue
		if absf(gap.y) > 65.0 and String(candidate[2]) in ["melee", "combo", "slam", "triple", "guard"]:
			continue
		var key: String = pool[index]
		if key == _last_attack_key and elapsed < float(cooldowns.get(key, 0.0)) + 1.25 and pool.size() > 1:
			continue
		var ultimate := key in ULTIMATES
		var spell := String(candidate[2]) in ["guard", "wave", "bolt", "marks", "chains", "spirits", "venom", "night", "skirmish", "rain", "spires", "fire", "rocks", "geyser", "blink", "illusion", "ice", "blizzard"]
		var cost := ULTIMATE_COST if ultimate else (16.0 if spell else 0.0)
		if not is_miniboss:
			if _attack_type == "guard" and String(candidate[2]) == "guard":
				continue
			if energy < cost or elapsed < float(cooldowns.get(key, 0.0)):
				continue
			energy -= cost
			cooldowns[key] = elapsed + (13.0 if ultimate else (float(profile.get("spell_interval", 5.0)) if spell else 2.2))
			GameState.boss_energy_changed.emit(energy, profile.energy)
		_last_attack_key = key
		_cast_key = key
		_attack = candidate
		_phase_opening = false
		_attack_type = String(candidate[2])
		_pattern = (index + 1) % pool.size()
		velocity.x = 0.0
		var warning := maxf(0.42, float(candidate[5]) / (1.0 + phase * 0.14))
		var pose := "windup"
		if not is_miniboss:
			if _attack_type == "guard":
				pose = "defend"
			elif _attack_type in ["dash", "leap", "skirmish"]:
				pose = "brace"
			elif String(candidate[1]) == "heavy":
				pose = "overhead"
			elif spell or ultimate:
				pose = "charge"
		_enter(State.WINDUP, warning, pose)
		_announce(candidate[0])
		if _is_cerberus():
			_voice("chains", "relic_iron", 2, -5.0)
		else:
			Sfx.play_at("interactions/clasp", global_position, 2, -4.0)
		return
	_move_age += 0.38
	if gap.y < -44.0 and _move_age >= 1.0 and is_on_floor():
		velocity.y = -445.0
		_move_age = 0.0
	var motion := "jump" if velocity.y < 0 else ("run" if is_miniboss else "pursuit") if distance > 180.0 else "walk"
	_enter(State.MOVE, 0.58 if distance > 210 else 0.34, motion)


func _start_attack() -> void:
	var clip: String = _attack[1]
	if not is_miniboss:
		if _attack_type in ["combo", "sweep_back"]:
			clip = "combo"
		elif _attack_type == "triple":
			clip = "triple_bite"
		elif _attack_type in ["blink", "illusion"] and profile.has("motion") and not is_miniboss:
			clip = "blink"
	_followup_side = facing
	_enter(State.ACTIVE, _attack[6], clip)
	_scheduled_hits.clear()
	match _attack_type:
		"skirmish", "sweep_back":
			_scheduled_hits.assign([_duration * 0.23, _duration * 0.72])
		"spires", "rain", "geyser", "rocks", "fire", "ice", "blizzard":
			_scheduled_hits.assign([_duration * 0.36])
		"blink", "illusion":
			_scheduled_hits.assign([_duration * 0.22, _duration * 0.80])
		"chains":
			_scheduled_hits.assign([_duration * 0.50])
		"dash":
			_last_hit = -100.0
			_next_dash_wake = 0.0
		"leap":
			velocity.y = -487.0
			var dx := player.global_position.x - global_position.x
			velocity.x = clampf(dx / 0.65, -305.0, 305.0)
			_landed = false
			if is_miniboss:
				_scheduled_hits.assign([0.66])
		"combo":
			_scheduled_hits.assign([_duration * 0.16, _duration * 0.70])
		"triple":
			_scheduled_hits.assign([_duration * 0.12, _duration * 0.46, _duration * 0.81])
		"wave":
			_scheduled_hits.assign([0.12, 0.53] if _duration > 0.4 and phase > 0 else [0.12])
		_:
			_scheduled_hits.assign([0.13])
	if _casting():
		_cast_times.assign(_scheduled_hits)
	elif profile.has("motion"):
		_motion_marks = PackedFloat32Array(_scheduled_hits)
		if not _motion_marks.is_empty() and MOTION_CONTACTS.has(String(sprite.animation)):
			sprite.pause()
	if _is_cerberus():
		if _attack[1] == "howl":
			_voice("howl", "boss", 4, -2.0)
		elif _attack_type == "dash":
			_voice("charge", "slash", 4)
		elif _attack_type == "bolt":
			_voice("energy", "cast", 4)
	elif _attack_type == "dash":
		_voice("sweep", "slash", 3)


func _update_attack(delta: float) -> void:
	if _attack_type == "leap" and profile.has("motion") and _clock > 0.18:
		var pose := &"jump" if velocity.y < 0 else &"fall"
		if sprite.animation != pose:
			_play(pose)
	if _attack_type == "skirmish":
		var stride := float([260.0,225.0,350.0,190.0][SIGIL_ROWS[profile.audio]])
		velocity.x = facing*stride*sin(PI*clampf(_clock/_duration,0,1))
	elif _attack_type == "dash":
		velocity.x = facing * (315.0 + phase * 23.0) * float(profile.pace)
		if _clock >= _next_dash_wake:
			_next_dash_wake = _clock + (0.12 if GameState.handheld else 0.08)
			ATTACK_VISUAL.emit(get_parent(), global_position + Vector2(-facing * 16, -profile.body.y * 0.32),
				"wake", _visual_element(), clampf(profile.body.x * 1.4, 55, 117), facing, 0.23)
		if _last_hit < 0.0 and absf(player.global_position.x - global_position.x) < float(_attack[9]) and _melee(float(_attack[9]), 57.0, true):
			_last_hit = _clock
	elif _attack_type in ["melee","combo","triple"] and not is_miniboss:
		var stride: float = {"guardian":72.0,"countess":44.0,"cerberus":143.0,"king":28.0}.get(profile.audio,0.0)
		var gap := (player.global_position.x-global_position.x)*facing
		velocity.x = facing*stride*sin(PI*clampf(_clock/_duration,0,1)) if gap > profile.body.x*0.45 else 0.0
	elif _attack_type != "leap" or is_on_floor() and _clock > 0.25:
		velocity.x = move_toward(velocity.x, 0.0, delta * 1800.0)
	if not _scheduled_hits.is_empty() and _clock >= _scheduled_hits[0]:
		_scheduled_hits.pop_front()
		if _attack_type == "sweep_back" and _clock > _duration * 0.5:
			facing = -_followup_side
			sprite.flip_h = facing < 0
		_impact()
	if _clock >= _duration and (_attack_type != "leap" or is_miniboss or is_on_floor()):
		velocity.x = 0.0
		if _attack_type == "guard" and not is_miniboss and phase > 0 and absf(player.position.x-position.x) < 134:
			_attack = ["Contraataque","riposte","melee",0,134,0.46,0.25,0.85,18,116]
			_attack_type = "melee"
			_cast_key = ""
			_face_player()
			_enter(State.WINDUP,0.46,"windup")
			_announce("Contraataque")
			return
		var recovery := "recover"
		if not is_miniboss:
			if _attack_type in ["rain", "spires", "vault", "trinity", "portals", "storm"]:
				recovery = "ritual_recover"
			elif _attack_type in ["slam", "sweep_back", "dash", "skirmish"] or String(_attack[1]) == "heavy":
				recovery = "heavy_recover"
		_enter(State.RECOVER, float(_attack[7]) / (1.0 + float(profile.get("recover_step", 0.08)) * phase), recovery)
		_announce("")


func _impact() -> void:
	if profile.has("motion") and MOTION_CONTACTS.has(String(sprite.animation)) and not _motion_marks.is_empty():
		var contact: Array = MOTION_CONTACTS[String(sprite.animation)]
		var impact_index := _motion_marks.size() - _scheduled_hits.size() - 1
		if impact_index >= 0 and impact_index < contact.size():
			sprite.set_frame_and_progress(int(contact[impact_index]), 0.0)
	if _casting():
		_release_cast()
	var reach := float(_attack[9])
	_contact_visual(reach)
	if _is_cerberus():
		if _attack[1] in ["bite", "double", "triple"]:
			_voice("bite", "hit", 3)
		elif _attack[1] == "claw":
			_voice("claw", "slash", 3)
		elif _attack_type not in ["slam", "leap", "guard"]:
			_voice("cast", "cast", 3)
	elif _attack_type in ["melee", "combo", "triple", "skirmish", "sweep_back"]:
		_voice("sweep", "slash", 3)
	elif _attack_type not in ["slam", "leap", "guard"]:
		_voice("cast", "cast", 3)
	match _attack_type:
		"illusion":
			if _clock < _duration * 0.55:
				_mirages(int(reach))
			else:
				_melee(142.0, 67.0)
				if phase > 0:
					_wave(facing)
		"blizzard":
			for lane in int(reach):
				var x := clampf(player.position.x + (lane - 2) * 133.0, arena.x + 58, arena.y - 58)
				var feet := _floor_point(Vector2(x, player.position.y))
				if feet.is_finite():
					_effect("storm", feet, Vector2.ZERO, 42.0, .70 + lane * .16)
			_wave(-facing)
			_wave(facing)
		"blink":
			if _clock < _duration * 0.55:
				ATTACK_VISUAL.emit(get_parent(), global_position, "ring", _visual_element(), 49, facing)
				var distance := 109.0 * facing
				var x := clampf(player.position.x + distance, arena.x + 72, arena.y - 72)
				if absf(x - player.position.x) < 65.0:
					x = player.position.x - distance
				position.x = x
				_face_player()
				ATTACK_VISUAL.emit(get_parent(), global_position, "ring", _visual_element(), 49, facing)
			else:
				_melee(reach, 70.0)
		"geyser":
			var spread := 108.0
			var half := (reach - 1.0) * spread * 0.5
			var center := clampf(player.position.x, arena.x + 55 + half, arena.y - 55 - half)
			for i in int(reach):
				var feet := _floor_point(Vector2(center - half + spread * i, global_position.y))
				if feet.is_finite():
					_effect("geyser", feet, Vector2.ZERO, 35.0, 0.66 + i * 0.17)
			if _visual_element() == "minotaur":
				_wave(facing)
				_wave(-facing)
		"fire", "rocks", "ice":
			var launch := global_position + Vector2(facing * 34, -83)
			var aim := launch.direction_to(player.global_position - Vector2(0, 39))
			for i in int(reach):
				var lane := (i - (reach - 1.0) * 0.5) * 0.20
				var momentum := aim.rotated(lane) * (265.0 + phase * 34.0)
				_effect("rock" if _attack_type == "rocks" else ("ice_shard" if _attack_type == "ice" else "fire"), launch, momentum, 12.0, 0.0)
		"rain", "spires":
			var target := player.global_position
			var spikes := _attack_type == "spires"
			var spacing := 92.0 if spikes else 105.0
			var half_span := (reach - 1.0) * spacing * 0.5
			var origin := global_position.x + facing * (86.0 + half_span) if spikes else target.x
			var center := clampf(origin, arena.x + 32.0 + half_span, arena.y - 32.0 - half_span)
			for i in int(reach):
				var x := center + (i * spacing - half_span) * facing
				var feet := _floor_point(Vector2(x, target.y))
				if feet.is_finite():
					_effect("goldfall" if _attack_type == "rain" else "spires", feet, Vector2.ZERO, 29, 0.62 + i*0.19)
		"sweep_back":
			_melee(reach, 62.0)
			if phase > 0 and _clock > _duration * 0.5:
				_wave(facing)
		"skirmish":
			_melee(reach,58)
			var row: int = SIGIL_ROWS[profile.audio]
			var kind: String = ["spirits","bolt","fire" if _clock<0.35 else "venom","wave"][row]
			if kind == "wave":
				_wave(facing)
			else:
				var launch := global_position + Vector2(facing*34,-49)
				var head := 1 if kind == "venom" else 0
				_effect(kind,launch,Vector2(facing*(235+phase*22),-14 if _clock < 0.35 else 21),12,0,_emitter_world(head))
			FX.invocation(get_parent(),global_position+Vector2(facing*43,-44),[0,5,4,3][row],85,0.32)
		"summon":
			reinforcements_called.emit()
			FX.invocation(get_parent(),global_position-Vector2(0,60),[0,5,4,3][SIGIL_ROWS[profile.audio]],104,0.48)
		"wave":
			_wave(facing)
			if phase > 0:
				_wave(-facing)
		"storm", "portals", "vault":
			var count := int(reach)
			for i in count:
				var x := clampf(player.global_position.x + (i - 1) * 82 * facing, arena.x + 24, arena.y - 24)
				var feet := _floor_point(Vector2(x, player.global_position.y))
				if feet != Vector2.INF:
					var delay := 0.72 + i * 0.19
					_effect(_attack_type, feet, Vector2.ZERO, 22.0, delay)
			if _attack_type == "vault":
				_wave(facing)
				for i in [-1, 1]:
					var x := clampf(player.position.x+i*142,arena.x+60,arena.y-60)
					var ground := _floor_point(Vector2(x,player.position.y))
					if ground.is_finite():
						_effect("goldfall",ground,Vector2.ZERO,24,1.02+float(i+1)*0.12)
		"spirits", "venom", "night", "trinity":
			var elements := ["fire", "venom", "night"] if _attack_type == "trinity" else [_attack_type]
			if _attack_type == "spirits":
				elements = ["spirits", "spirits"]
			elif _attack_type == "venom" and _visual_element() == "fraud":
				elements = ["venom", "venom", "venom"]
			for i in elements.size():
				var head := int({"fire": 0, "venom": 1, "night": 2}.get(elements[i], i))
				var origin := global_position + Vector2(facing * (23 + head * 9), -65 + head * 14)
				var aim := origin.direction_to(player.global_position - Vector2(0, 31))
				_effect(elements[i], origin, aim.rotated((i - (elements.size()-1)*0.5)*0.24) * (185 + i * 44), 10, 0, _emitter_world(head))
		"bolt":
			var launch := global_position + Vector2(facing * (45 if _is_cerberus() else 30), -62)
			var target := player.global_position - Vector2(0, 35)
			var aim := launch.direction_to(target)
			for i in int(reach):
				var direction := aim.rotated((i - (reach - 1.0) * 0.5) * 0.16)
				_effect("fire" if _is_cerberus() else "bolt", launch, direction * (285.0 + phase * 22.0), 10.0, 0.0, _emitter_world())
		"marks":
			var offset := player.global_position
			for i in int(reach):
				var position_x := clampf(offset.x + (i - 1) * 91 * facing, arena.x + 35.0, arena.y - 35.0)
				var feet := _floor_point(Vector2(position_x, offset.y))
				if feet != Vector2.INF:
					_effect("mark", feet, Vector2.ZERO, 32.0, 0.53 + absf(i - 1) * 0.20)
		"slam", "leap":
			_melee(reach, 51.0, true)
			FX.dust(get_parent(), global_position, 21)
			GameState.shake(5.1)
			if not _is_cerberus() or _attack[1] != "howl":
				_voice("slam", "quake", 3)
			if phase > 0 or _attack_type == "slam" and float(profile.pace) > 1.08:
				_wave(-1)
				_wave(1)
		"chains":
			if _visual_element() == "flegias":
				ATTACK_VISUAL.emit(get_parent(), global_position - Vector2(0, 43), "chain", "flegias", reach, facing, 0.42)
			Sfx.play_at("interactions/gate", global_position, 3)
			_melee(reach, 47.0)
			FX.spark(get_parent(), global_position + Vector2(facing * reach, -39), profile.effect, 14)
		_:
			_melee(reach, 66.0)


func _mirages(count: int) -> void:
	for side in [-1, 1]:
		var x := clampf(player.position.x + side * 180, arena.x + 85, arena.y - 85)
		var echo := Sprite2D.new()
		echo.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
		echo.offset = sprite.offset
		echo.scale = sprite.scale
		echo.flip_h = side > 0
		echo.self_modulate = Color(profile.effect, .42)
		echo.position = Vector2(x, position.y)
		get_parent().add_child(echo)
		var fade := echo.create_tween()
		fade.tween_property(echo, "self_modulate:a", 0.0, .63)
		fade.tween_callback(echo.queue_free)
	for lane in count:
		var x := clampf(player.position.x + (lane - count / 2.0) * 103, arena.x + 44, arena.y - 44)
		var feet := _floor_point(Vector2(x, player.position.y))
		if feet.is_finite():
			_effect("mark", feet, Vector2.ZERO, 34.0, .63 + lane * .15)


func _visual_element() -> String:
	return profile.get("element", profile.get("audio", profile.get("audio_voice", "guardian")))


func _contact_visual(reach: float) -> void:
	var element := _visual_element()
	match _attack_type:
		"slam", "leap":
			var shape: String = {
				"guardian": "soul", "countess": "crystal", "cerberus": "flame",
				"king": "stone", "ossuary": "bone", "alpha": "stone",
				"flegias": "soul", "inquisitor": "flame", "minotaur": "stone", "fraud": "crystal", "ice": "crystal"
			}[element]
			ATTACK_VISUAL.emit(get_parent(), global_position, shape, element, reach * 0.81, facing, 0.53)
		"melee", "combo", "triple", "sweep_back", "skirmish", "blink":
			if _attack_type == "blink" and _clock < _duration * 0.55:
				return
			var motion: String = _attack[1]
			var shape := "arc"
			if motion in ["bite", "double", "triple"]:
				shape = "bite"
			elif motion == "claw":
				shape = "claw"
			elif element == "countess":
				shape = "tail"
			elif motion == "heavy" or element == "king" and _attack_type == "combo":
				shape = "overhead"
			var at := global_position - Vector2(0, float(profile.body.y) * (0.56 if shape == "bite" else 0.47))
			var length := reach
			if shape == "bite" and _casting():
				var mouth := _emitter_world(_cast_heads()[0])
				var shift := clampf((mouth.x - global_position.x) * facing - reach * 0.28, 0, reach * 0.42)
				at = Vector2(global_position.x + facing * shift, mouth.y)
				length -= shift
			ATTACK_VISUAL.emit(get_parent(), at, shape, element, length, facing)
			if element == "king" and shape == "overhead":
				var feet := _floor_point(global_position + Vector2(facing * reach * 0.75, -6))
				if feet.is_finite():
					ATTACK_VISUAL.emit(get_parent(), feet, "stone", element, reach * 0.38, facing, 0.42)
		"guard":
			ATTACK_VISUAL.emit(get_parent(), global_position, "ring", element, reach * 0.52, facing, 0.40)


func _melee(reach: float, height: float, either_side := false) -> bool:
	var gap := player.global_position - global_position
	if absf(gap.y) > height or absf(gap.x) >= reach or (not either_side and gap.x * facing < -15):
		return false
	var ray := PhysicsRayQueryParameters2D.create(global_position - Vector2(0, 33), player.global_position - Vector2(0, 33), 1)
	if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		return false
	player.take_damage(_attack_damage(), global_position, facing * 140.0)
	return true


func _floor_point(near: Vector2) -> Vector2:
	var ray := PhysicsRayQueryParameters2D.create(near - Vector2(0, 14), near + Vector2(0, 147), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	return hit.get("position", Vector2.INF)


func _wave(direction: int) -> void:
	if _floor_point(global_position + Vector2(direction * 17, -6)) != Vector2.INF:
		_effect("wave", global_position + Vector2(direction * 17, -18), Vector2(direction * 248.0, 0), 12.0, 0.0, _emitter_world())


func _effect(mode: String, at: Vector2, speed: Vector2, radius: float, delay: float, emission := Vector2.INF) -> void:
	var effect := EFFECT.new()
	effect.mode = mode
	effect.sigil_row = SIGIL_ROWS.get(profile.get("audio",""),0)
	effect.element = mode if mode in ["venom", "night"] else _visual_element()
	effect.enemy = self
	effect.player = player
	effect.tint = {"fire":Color("#ff782c"), "venom":Color("#a3db54"), "night":Color("#975bfd")}.get(mode, profile.effect)
	effect.speed = speed
	effect.arena = arena
	effect.damage = _attack_damage()
	effect.radius = radius
	effect.warning = delay
	effect.lifetime = maxf(effect.lifetime, delay + 0.52)
	# Preserve the collision trajectory and let the artwork travel from the
	# painted contact point into that trajectory.
	if emission.is_finite():
		effect.art_offset = emission - at
	get_parent().add_child(effect)
	effect.global_position = at


func _enter(next: State, duration: float, animation: String) -> void:
	_motion_marks.clear()
	state = next
	_clock = 0.0
	_duration = duration
	var phase_name := ""
	match next:
		State.WINDUP:
			phase_name = "windup"
			_cast_contacts = PackedInt32Array()
			_cast_times.clear()
			_cast_contact_index = 0
			_cast_started = false
		State.ACTIVE:
			phase_name = "active"
		State.RECOVER:
			phase_name = "recover"
		_:
			_cast_key = ""
	var cast_clip := StringName("%s_%s" % [_cast_key, phase_name])
	if _cast_frames != null and not _cast_key.is_empty() and _cast_frames.has_animation(cast_clip):
		if sprite.sprite_frames != _cast_frames:
			sprite.sprite_frames = _cast_frames
		_cast_contacts = _cast_frames.get_meta("contact")[_cast_key]
		sprite.play(cast_clip)
		sprite.pause()
		sprite.set_frame_and_progress(0, 0.0)
		return
	if next in [State.INTRO, State.PHASE] and profile.has("phase_frames") and ResourceLoader.exists(profile.phase_frames):
		if _phase_frames == null:
			_phase_frames = load(profile.phase_frames)
		sprite.sprite_frames = _phase_frames
		sprite.flip_h = false
		var transformation := "intro" if next == State.INTRO else ("phase" if phase == 1 else "fury")
		_play(transformation, true)
		return
	if sprite.sprite_frames != _base_frames:
		sprite.sprite_frames = _base_frames
		sprite.flip_h = facing < 0
	_play(animation, next in [State.WINDUP, State.ACTIVE, State.PHASE, State.HURT, State.DEAD])


func _casting() -> bool:
	return _cast_frames != null and sprite.sprite_frames == _cast_frames


func _update_motion_pose(delta: float) -> void:
	_motion_trail_left = maxf(0.0, _motion_trail_left - delta)
	_motion_trail.visible = _motion_trail_left > 0.0
	_motion_trail.modulate = Color(profile.effect, 0.27 * _motion_trail_left / 0.09)
	if state != State.ACTIVE or _motion_marks.is_empty() or not MOTION_CONTACTS.has(String(sprite.animation)):
		return
	var contacts: Array = MOTION_CONTACTS[String(sprite.animation)]
	var previous_time := 0.0
	var previous_frame := 0.0
	var next_time := _duration
	var next_frame := float(_base_frames.get_frame_count(sprite.animation) - 1)
	for index in mini(_motion_marks.size(), contacts.size()):
		if _clock <= _motion_marks[index]:
			next_time = _motion_marks[index]
			next_frame = float(contacts[index])
			break
		previous_time = _motion_marks[index]
		previous_frame = float(contacts[index])
	var progress := clampf(inverse_lerp(previous_time, next_time, _clock), 0, 1)
	var position_in_clip := lerpf(previous_frame, next_frame, progress)
	var frame := floori(position_in_clip + 0.001)
	if frame != sprite.frame and _attack_type in ["melee","combo","triple","sweep_back","slam"]:
		_motion_trail.texture = _base_frames.get_frame_texture(sprite.animation, sprite.frame)
		_motion_trail.offset = sprite.offset
		_motion_trail.scale = sprite.scale
		_motion_trail.flip_h = sprite.flip_h
		_motion_trail.position = sprite.position - Vector2(facing * 7, 0)
		_motion_trail_left = 0.09
	sprite.set_frame_and_progress(frame, fposmod(position_in_clip, 1.0))


func _update_cast_pose() -> void:
	var last_frame := _cast_frames.get_frame_count(sprite.animation) - 1
	var frame_position := last_frame * clampf(_clock / _duration, 0.0, 1.0)
	if state == State.ACTIVE:
		var previous_time := 0.0
		var previous_frame := 0
		var next_time := _duration
		var next_frame := last_frame
		for index in mini(_cast_times.size(), _cast_contacts.size()):
			if _clock <= _cast_times[index]:
				next_time = _cast_times[index]
				next_frame = _cast_contacts[index]
				break
			previous_time = _cast_times[index]
			previous_frame = _cast_contacts[index]
		frame_position = lerpf(previous_frame, next_frame, clampf(inverse_lerp(previous_time, next_time, _clock), 0, 1))
	sprite.frame = clampi(floori(frame_position), 0, last_frame)


func _emitter_world(head := 0) -> Vector2:
	if not _casting():
		return Vector2.INF
	var texture := _cast_frames.get_frame_texture(sprite.animation, sprite.frame)
	var anchors: PackedVector2Array = texture.get_meta("emission")
	var point := anchors[mini(head, anchors.size() - 1)]
	point.x *= facing
	return sprite.to_global(point + sprite.offset)


func _cast_heads() -> Array[int]:
	if not _is_cerberus():
		return [0]
	match _attack_type:
		"trinity":
			return [0, 1, 2]
		"venom":
			return [1]
		"night":
			return [2]
		"skirmish":
			return [0 if _cast_contact_index <= 1 else 1]
		"triple":
			return [clampi(_cast_contact_index - 1, 0, 2)]
	return [0]


func _release_cast() -> void:
	if _cast_contact_index < _cast_contacts.size():
		sprite.frame = _cast_contacts[_cast_contact_index]
	_cast_contact_index += 1
	_cast_started = true
	_last_release = _clock
	var boss_row: int = SIGIL_ROWS[profile.audio]
	for head in _cast_heads():
		var row: int = [0, 1, 2 + head, 5][boss_row]
		var burst := Sprite2D.new()
		burst.texture = RELEASE_ART
		burst.hframes = 16
		burst.vframes = 6
		burst.frame = row * 16
		burst.z_index = 6
		burst.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		burst.flip_h = facing < 0
		var size := 0.72 if _attack_type not in ["portals", "storm", "trinity", "vault"] else 1.0
		burst.scale = Vector2.ONE * size
		get_parent().add_child(burst)
		burst.global_position = _emitter_world(head)
		var afterglow := burst.create_tween()
		afterglow.tween_property(burst, "frame", row * 16 + 15, 0.34)
		afterglow.tween_callback(burst.queue_free)


func _face_player() -> void:
	var direction := 1 if player.global_position.x >= global_position.x else -1
	if direction != facing and state == State.MOVE:
		_turn_left = 0.14
	facing = direction
	sprite.flip_h = facing < 0


func _play(clip: String, restart := false) -> void:
	var name_ := StringName(profile.map.get(clip, clip))
	if not sprite.sprite_frames.has_animation(name_):
		name_ = &"idle"
	if restart:
		sprite.stop()
	sprite.speed_scale = 1.0
	if state in [State.INTRO, State.WINDUP, State.ACTIVE, State.PHASE, State.RECOVER] and _duration > 0 and not is_miniboss:
		var frames := sprite.sprite_frames
		var duration_units := 0.0
		for frame in frames.get_frame_count(name_):
			duration_units += frames.get_frame_duration(name_, frame)
		sprite.speed_scale = duration_units / (frames.get_animation_speed(name_) * _duration)
	sprite.play(name_)


func _announce(message: String) -> void:
	var caption := message
	if caption.is_empty() and profile.has("phase_names"):
		caption = String(profile.phase_names[phase])
	GameState.boss_phase_changed.emit(phase + 1, caption, is_miniboss)


func take_damage(amount: float, _origin: Vector2, _force := 0.0) -> void:
	if not active or dead or state == State.INTRO:
		return
	if state != State.RECOVER:
		amount *= 1.0 - float(profile.get("armor", 0.0))
	if state in [State.WINDUP, State.ACTIVE] and _attack_type == "guard" and (_origin.x-global_position.x)*facing >= 0:
		amount *= 0.44
		_voice("guard", "block", 4)
		set_meta("audio_guard_contact", true)
	if hp <= amount:
		var saved := GameState.claim_discovery(reward_key, int(profile.reward)) if is_miniboss else GameState.defeat_guardian(reward_key, int(profile.reward))
		if not saved:
			return
	hp = maxf(0.0, hp - amount)
	_flash = 1.0
	GameState.update_boss(hp, max_hp)
	if hp <= 0.0:
		_die()
	else:
		_voice("hurt", "hit", 2, -4.0)
		if state in [State.IDLE, State.MOVE] and _phase_from_health() <= phase and elapsed >= _stagger_until:
			_stagger_until = elapsed + (0.85 if is_miniboss else 1.8 - phase * 0.23)
			_enter(State.HURT, 0.20, "hurt")


func _attack_damage() -> float:
	var circle := clampi(GameState.level_index, 0, 8)
	return float(_attack[8]) * [1.0, 1.12, 1.26, 1.42, 1.60, 1.78, 1.98, 2.04, 2.14][circle]


func _die() -> void:
	if is_instance_valid(_motion_trail):
		_motion_trail.hide()
	dead = true
	GameState.add_kill(false)
	active = false
	Sfx.boss_ended(self)
	velocity = Vector2.ZERO
	set_deferred("collision_layer", 0)
	_body.set_deferred("disabled", true)
	_enter(State.DEAD, 0.0, "death")
	if not is_miniboss:
		GameState.shake(4.0)
		for index in 3:
			var burst := create_tween()
			burst.tween_interval(0.14 + index * 0.15)
			burst.tween_callback(_death_burst.bind(index))

	queue_redraw()
	FX.spark(get_parent(), global_position + _light.position, profile.effect, 24)
	_voice("death", "death", 4)
	await sprite.animation_finished
	GameState.hide_boss()
	finished.emit()


func _death_burst(index: int) -> void:
	var origin := global_position + Vector2((index - 1) * profile.body.x * 0.28, -profile.body.y * (0.3 + index * 0.23))
	FX.spark(get_parent(), origin, profile.effect, 12 + index * 4)
	if index == 2:
		FX.dust(get_parent(), global_position, 22)


func reset_optional_encounter() -> void:
	if not is_miniboss or dead:
		return
	active = false
	Sfx.boss_ended(self)
	collision_layer = 0
	position = get_meta("spawn_point", position)
	velocity = Vector2.ZERO
	hp = max_hp
	phase = 0
	_pattern = 0
	_enter(State.WAIT, 0, "idle")
	GameState.hide_boss()


func _is_cerberus() -> bool:
	return profile.get("audio", "") == "cerberus" and not profile.has("element")


func _voice(cue: String, fallback: String, priority: int, gain := 0.0) -> void:
	voice_at(cue, global_position, fallback, priority, gain)


func voice_at(cue: String, at: Vector2, fallback: String, priority: int, gain := 0.0) -> void:
	var identity: String = profile.get("audio_voice", profile.get("audio", ""))
	var path := "bosses/%s/%s" % [identity, cue] if not identity.is_empty() and not cue.is_empty() else fallback
	Sfx.play_at(path, at, priority, gain)


func _draw() -> void:
	if state not in [State.WINDUP, State.ACTIVE, State.PHASE] or profile.is_empty():
		return
	var color: Color = profile.effect
	if not is_miniboss and state != State.PHASE:
		var row: int = SIGIL_ROWS[profile.audio]
		var magical := _attack_type in ["bolt","wave","storm","marks","vault","portals","spirits","night","venom","trinity","chains","summon","rain","spires","skirmish","guard","slam","fire","rocks","geyser","blink","illusion","ice","blizzard"]
		var progress := clampf(_clock/maxf(_duration,0.001),0,1)
		if magical and _casting() and (state == State.WINDUP or state == State.ACTIVE and not _cast_started):
			var buildup := progress if state == State.WINDUP else 1.0
			var strength := smoothstep(0.07, 0.80, buildup)
			var size := lerpf(12.0, 44.0, strength)
			for head in _cast_heads():
				var at := to_local(_emitter_world(head))
				var spin := _clock * 2.4 * facing + head
				var mote_color := color
				draw_set_transform(at, spin)
				if row == 2 and head > 0:
					mote_color = Color("#a3db54") if head == 1 else Color("#975bfd")
					var rect := Rect2(-size*0.45,-size*0.34,size*0.9,size*0.68)
					draw_texture_rect_region(RELEASE_ART, rect, Rect2(int(8-buildup*6)*128,(2+head)*96,128,96), Color(1,1,1,strength))
				else:
					draw_texture_rect_region(COMBAT_ART[row],Rect2(-Vector2.ONE*size/2,Vector2.ONE*size),
						Rect2(mini(11,int(buildup*12))*128,0,128,128),Color(1,1,1,strength*0.86))
				draw_set_transform(Vector2.ZERO)
				# Inward-moving motes are preparation only. The power is released
				# on the contact frame in _impact.
				for mote in 9:
					var angle := mote * TAU/9 + spin
					var orbit := lerpf(30, 5, fposmod(_clock*1.8 + mote/9.0, 1.0))
					var flare := at + Vector2.from_angle(angle)*orbit
					draw_circle(flare, 1.0 + strength*0.6, Color(mote_color.lightened(0.38), strength * (1-orbit/36)))
		elif state == State.WINDUP and magical:
			var size := lerpf(13.0,39.0,smoothstep(0,1,progress))
			var hand := Vector2(facing*profile.body.x*0.46,-profile.body.y*0.58)
			draw_texture_rect_region(COMBAT_ART[row],Rect2(hand-Vector2.ONE*size/2,Vector2.ONE*size),Rect2(mini(11,int(progress*12))*128,0,128,128),Color(1,1,1,0.45+0.55*progress))
	if _attack_type == "chains" and state == State.WINDUP and _visual_element() == "flegias":
		var reach := float(_attack[9])
		var signal_at := Vector2(facing * 24, -43)
		var glow := smoothstep(0.0, _duration, _clock)
		draw_dashed_line(signal_at, Vector2(facing * reach, -43), Color(color, glow * .62), 1.0, 8.0)
	if _attack_type == "guard" and state in [State.WINDUP, State.ACTIVE]:
		var progress := clampf(_clock / _duration, 0.0, 1.0)
		var strength := smoothstep(0.0, 0.55, progress) if state == State.WINDUP else 1.0 - smoothstep(0.67, 1.0, progress)
		ATTACK_VISUAL.shield(self, Vector2(0, -3), Vector2(profile.body.x * 0.91, profile.body.y * 1.02),
			_clock + (1.0 if state == State.ACTIVE else 0.0), strength, _visual_element())
	if state == State.PHASE:
		var progress := clampf(_clock/_duration,0,1)
		var extent := 42.0 + progress * 146.0 if is_miniboss else 23.0 + progress * 12.0
		var row: int = SIGIL_ROWS.get(profile.get("audio",""),0)
		var mark_position := Vector2(-extent * 0.5, -extent) if is_miniboss else _light.position - Vector2.ONE * extent * 0.5
		var opacity := (1.0 - progress) if is_miniboss else 0.32 * sin(progress * PI)
		draw_texture_rect_region(INVOCATIONS, Rect2(mark_position, Vector2.ONE * extent), Rect2(mini(3,int(progress*4))*128,row*128,128,128), Color(1,1,1,opacity))
	elif state == State.WINDUP:
		var mark := Color(color, 0.41 + 0.36 * sin(_clock * 20.0))
		if _attack_type in ["dash", "chains", "skirmish", "spires"]:
			var extent := 278.0 if _attack_type in ["dash", "skirmish", "spires"] else float(_attack[9])
			draw_line(Vector2(0, -5), Vector2(facing * extent, -5), mark, 2.0, true)
			for i in range(1, 6):
				var at := Vector2(facing * extent * i / 6.0, -5)
				draw_line(at - Vector2(8 * facing, 5), at, mark, 2.0, true)
				draw_line(at, at + Vector2(-8 * facing, 5), mark, 2.0, true)
		elif _attack_type != "guard":
			var extent := minf(133.0, maxf(35.0, float(_attack[9])))
			draw_line(Vector2(-extent, -4), Vector2(extent, -4), mark, 2.0)
	elif _attack_type == "chains" and (not _casting() or _cast_started):
		var anchor := to_local(_emitter_world()) if _casting() else Vector2(0, -39)
		var progress := clampf(_clock / _duration, 0.0, 1.0)
		var extension := sin(PI * progress)
		if _casting():
			progress = clampf((_clock - _last_release) / maxf(_duration - _last_release, 0.001), 0.0, 1.0)
			extension = 1.0 - smoothstep(0.35, 1.0, progress)
		var reach := (float(_attack[9]) - anchor.x * facing) * extension
		draw_set_transform(anchor,0,Vector2(facing,1))
		var link_frame := mini(11,int(progress * 12))
		var steel := Color("#ffd496") if profile.get("audio", "") == "king" else Color.WHITE
		draw_texture_rect_region(CHAIN,Rect2(0,-24,reach,48),Rect2(0,link_frame*48,256,48),steel)
		draw_set_transform(Vector2.ZERO)
