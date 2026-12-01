extends Node
## Audio del juego. Las voces cortas se reutilizan y la música se mezcla en AudioScore.

const SCORE := preload("res://scripts/audio_score.gd")
const ROOT := "res://Assets/audio/"
const RATE := 22050
const BUSES := ["Master", "Music", "Ambience", "SFX", "UI"]
const FALLBACK := {
	"click": "ui/select",
	"pickup": "ui/souls",
	"relic_chest": "interactions/chest",
	"relic_chest_rare": "interactions/chest_rare",
	"relic_chest_legendary": "interactions/chest_legendary",
	"relic_iron": "interactions/lever",
	"relic_crack": "interactions/break",
	"relic_altar": "ui/altar_open",
	"limbo_whisper": "ambience/forest/whisper",
}
const DETAILS := {
	"forest": ["crow", "twig", "bell"],
	"village": ["wood", "chain", "murmer"],
	"catacombs": ["bubbles", "breath", "drip"],
	"cathedral": ["bell", "gears", "weight"],
}
const THREAT_STATES := ["attack", "lunge", "recover", "guard", "evade"]
const ENEMY_VOICES := ["skeleton", "vampire", "zombie", "werewolf", "healer"]
const SPATIAL_RANGE := 620.0

var score := SCORE.new()
var _streams: Dictionary = {}
var _assets: Dictionary = {}
var _spatial: Array[AudioStreamPlayer2D] = []
var _flat: Array[AudioStreamPlayer] = []
var _interface: Array[AudioStreamPlayer] = []
var _last_started: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _menu_music: AudioStreamWAV
var _listener: CharacterBody2D
var _bosses: Array[WeakRef] = []
var _danger: Dictionary = {}
var _altar: WeakRef
var _rest: WeakRef
var _heartbeat := 0.0
var _combat_hold := 0.0
var _tension_hold := 0.0
var _detail_timer := 0.0
var _previous_detail := ""
var _target_mix := PackedFloat32Array()
var _current_mix := PackedFloat32Array()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	add_child(score)
	for i in 12:
		var voice := AudioStreamPlayer2D.new()
		voice.bus = &"SFX"
		voice.max_distance = SPATIAL_RANGE
		voice.attenuation = 1.18
		voice.panning_strength = 0.82
		add_child(voice)
		_spatial.append(voice)
	for i in 4:
		_flat.append(_channel("SFX"))
	for i in 3:
		_interface.append(_channel("UI"))
	_register_legacy()
	_menu_music = _make_music()
	GameState.settings_changed.connect(_settings_changed)
	_settings_changed()
	_current_mix = _target_mix.duplicate()
	_mix_buses(0.0)
	play_music()


func _channel(bus: String) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.bus = bus
	add_child(voice)
	return voice


func _settings_changed() -> void:
	_target_mix = PackedFloat32Array([
		0.0 if GameState.audio_muted else GameState.master_volume,
		GameState.music_volume, GameState.ambience_volume, GameState.sfx_volume, GameState.ui_volume,
	])


func _mix_buses(factor: float) -> void:
	for i in BUSES.size():
		var previous := _current_mix[i]
		var gain := lerpf(previous, _target_mix[i], factor)
		if absf(gain - _target_mix[i]) < 0.0001:
			gain = _target_mix[i]
		if factor > 0.0 and gain == previous:
			continue
		_current_mix[i] = gain
		var index := AudioServer.get_bus_index(BUSES[i])
		if index >= 0:
			AudioServer.set_bus_volume_db(index, SCORE._db(_current_mix[i]))
			AudioServer.set_bus_mute(index, _target_mix[i] == 0.0 and _current_mix[i] < .001)


func _process(delta: float) -> void:
	var wall_delta := delta / maxf(0.05, Engine.time_scale)
	_mix_buses(1.0 - exp(-wall_delta * 18.0))
	_heartbeat -= wall_delta
	if _heartbeat <= 0.0 and not score.level_theme.is_empty() and is_instance_valid(_listener):
		_heartbeat = .20
		_decide_score()
	score.mix(wall_delta)
	if score.mode == "exploration" and not get_tree().paused and is_instance_valid(_listener):
		_detail_timer -= wall_delta
		if _detail_timer <= 0.0:
			_play_detail()


func play(sound: String) -> void:
	var cue: String = FALLBACK.get(sound, sound)
	if cue.begins_with("ui/"):
		var priority := 1 if cue == "ui/select" else 3
		_play(cue, _interface, Vector2.ZERO, priority, -4.0, "UI")
	else:
		_play(cue, _flat, Vector2.ZERO, 2, -5.0, "Ambience" if sound == "thunder" or cue.begins_with("ambience/") else "SFX")


func play_at(cue: String, position: Vector2, priority := 2, gain := 0.0) -> void:
	if not is_instance_valid(_listener):
		return
	if _listener.global_position.distance_squared_to(position) > SPATIAL_RANGE * SPATIAL_RANGE:
		return
	var bus := "Ambience" if cue.begins_with("ambience/") else "SFX"
	_play(cue, _spatial, position, priority, gain - 3.0, bus)


func hero(cue: String, position: Vector2, priority := 2) -> void:
	var name := "kael" if GameState.selected_character == GameState.KAEL else "azrael"
	play_at("characters/%s/%s" % [name, cue], position, priority)


func enemy(cue: String, kind: int, position: Vector2, priority := 1) -> void:
	play_at("enemies/%s/%s" % [ENEMY_VOICES[kind], cue], position, priority, -4.0)


func _play(cue: String, bank: Array, position: Vector2, priority: int, gain: float, bus: String) -> void:
	var now := Time.get_ticks_msec()
	var interval := 135 if cue.ends_with("/step") else (240 if cue.ends_with("/alert") else 75)
	if now < int(_last_started.get(cue, 0)):
		return
	var candidate: Node
	var quietest := INF
	for voice in bank:
		if not voice.playing:
			candidate = voice
			break
		var current_priority := int(voice.get_meta("priority", 0))
		if current_priority > priority or (current_priority == priority and bus != "UI"):
			continue
		var weight := float(voice.volume_db)
		if voice is AudioStreamPlayer2D:
			weight -= voice.global_position.distance_to(_listener.global_position) * .024
		elif bus == "UI":
			weight -= float(now - int(voice.get_meta("started", now))) * .018
		if weight < quietest:
			quietest = weight
			candidate = voice
	if candidate == null:
		return
	var stream := _sample(cue)
	if stream == null:
		return
	candidate.stop()
	candidate.bus = bus
	candidate.stream = stream
	candidate.pitch_scale = 1.0 if bus == "UI" else _rng.randf_range(.94, 1.055)
	candidate.volume_db = gain - _rng.randf_range(0.0, 1.2)
	candidate.set_meta("priority", priority)
	candidate.set_meta("started", now)
	if candidate is AudioStreamPlayer2D:
		candidate.global_position = position
	candidate.play()
	_last_started[cue] = now + interval


func _sample(cue: String) -> AudioStream:
	if not cue.contains("/"):
		return _streams.get(cue)
	if not _assets.has(cue):
		var path := ROOT + cue + ".wav"
		_assets[cue] = load(path) if ResourceLoader.exists(path, "AudioStreamWAV") else null
		if _assets[cue] == null:
			push_warning("No se encontró el recurso de audio " + cue)
	return _assets[cue]


func play_music(pitch: float = 1.0) -> void:
	_clear_world()
	score.story("menu", _menu_music, pitch)


func play_prologue() -> void:
	_clear_world()
	score.story("prologue", _menu_music, 0.69)


func play_level(theme: String, actor: CharacterBody2D) -> void:
	_clear_world()
	_listener = actor
	_detail_timer = _rng.randf_range(8.0, 14.0)
	score.enter_level(theme)


func stop_music() -> void:
	_clear_world()
	score.stop()


func _clear_world() -> void:
	_listener = null
	_bosses.clear()
	_danger.clear()
	_rest = null
	_altar = null
	_combat_hold = 0.0
	_tension_hold = 0.0
	_previous_detail = ""
	for voice in _spatial:
		voice.stop()
		voice.stream = null
	for voice in _flat:
		voice.stop()
		voice.stream = null
	if GameState.handheld:
		for cue in _assets.keys():
			if not String(cue).begins_with("ui/") and not String(cue).begins_with("characters/"):
				_assets.erase(cue)


func boss_started(boss: Node2D) -> void:
	_bosses.append(weakref(boss))
	_heartbeat = 0.0


func boss_ended(boss: Node2D) -> void:
	for i in range(_bosses.size() - 1, -1, -1):
		if _bosses[i].get_ref() == boss:
			_bosses.remove_at(i)
	_combat_hold = 0.0
	_heartbeat = 0.0


func set_danger(event: Node2D, enabled: bool) -> void:
	if enabled:
		_danger[event.get_instance_id()] = weakref(event)
	else:
		_danger.erase(event.get_instance_id())
	_heartbeat = 0.0


func set_area_mood(mood: String) -> void:
	score.area_tension = 0.18 if mood in ["haunted", "marsh", "mine", "cavern"] else (0.09 if mood in ["hall", "crypt"] else 0.0)


func set_resting(panel: CanvasLayer, enabled: bool) -> void:
	if enabled:
		_rest = weakref(panel)
	elif is_instance_valid(_rest) and _rest.get_ref() == panel:
		_rest = null
	_heartbeat = 0.0


func altar_near(marker: Node2D) -> void:
	var previous: Object = _altar.get_ref() if _altar != null else null
	if marker == previous:
		return
	_altar = weakref(marker) if marker != null else null
	if marker != null:
		play_at("ambience/sanctuary", marker.global_position, 1, -6.0)
	_heartbeat = 0.0


func _decide_score() -> void:
	var miniboss := false
	for i in range(_bosses.size() - 1, -1, -1):
		var foe: Node2D = _bosses[i].get_ref() as Node2D
		if not is_instance_valid(foe) or not foe.active or foe.dead:
			_bosses.remove_at(i)
			continue
		if not foe.is_miniboss:
			score.request("boss", foe.phase)
			return
		miniboss = true
	if _rest != null and is_instance_valid(_rest.get_ref()):
		score.request("rest", 0)
		return
	if get_tree().paused:
		# Preserve the current musical energy while a non-altar menu is open.
		return
	for id in _danger.keys():
		if not is_instance_valid(_danger[id].get_ref()):
			_danger.erase(id)
	if not _danger.is_empty():
		score.request("danger", 0)
		return
	var nearby := false
	var engaged := miniboss
	var origin := _listener.global_position
	for foe in get_tree().get_nodes_in_group("enemies"):
		if foe.is_in_group("boss") or foe.dead:
			continue
		var offset: Vector2 = foe.global_position - origin
		if absf(offset.y) > 132.0 or absf(offset.x) > 385.0:
			continue
		nearby = nearby or absf(offset.x) < 218.0 or foe.state == "chase"
		engaged = engaged or (absf(offset.x) < 248.0 and foe.state in THREAT_STATES)
		engaged = engaged or (absf(offset.x) < 147.0 and foe.state == "chase")
	_combat_hold = 3.4 if engaged else maxf(0.0, _combat_hold - .20)
	_tension_hold = 1.8 if nearby else maxf(0.0, _tension_hold - .20)
	if _combat_hold > 0.0:
		score.request("combat", 0)
	elif _altar != null and is_instance_valid(_altar.get_ref()):
		score.request("rest", 0)
	else:
		score.request("tension" if _tension_hold > 0.0 else "exploration", 0)


func _play_detail() -> void:
	var theme := score.level_theme
	_detail_timer = _rng.randf_range(11.0, 22.0)
	if not DETAILS.has(theme):
		return
	var choices: Array = DETAILS[theme].duplicate()
	choices.erase(_previous_detail)
	_previous_detail = choices[_rng.randi_range(0, choices.size() - 1)]
	var offset := Vector2(_rng.randf_range(165.0, 305.0) * (-1 if _rng.randf() < .5 else 1), -45.0)
	play_at("ambience/%s/%s" % [theme, _previous_detail], _listener.global_position + offset, 0, -8.0)


func _register_legacy() -> void:
	_streams["jump"] = _sweep(0.16, 240.0, 520.0, 0.30, 0.02)
	_streams["slash"] = _sweep(0.13, 900.0, 220.0, 0.35, 0.55)
	_streams["scythe_swing"] = _sweep(0.18, 490.0, 95.0, 0.32, 0.68)
	_streams["katana_swing"] = _sweep(0.095, 1430.0, 310.0, 0.26, 0.41)
	_streams["skill_ready"] = _sweep(0.23, 170.0, 460.0, 0.14, 0.22)
	_streams["skill_impact"] = _sweep(0.24, 250.0, 53.0, 0.32, 0.48)
	_streams["hit"] = _sweep(0.16, 140.0, 60.0, 0.55, 0.45)
	_streams["hurt"] = _sweep(0.30, 260.0, 70.0, 0.45, 0.15)
	_streams["death"] = _sweep(0.85, 180.0, 35.0, 0.50, 0.25)
	_streams["pickup"] = _chime(0.28, [660.0, 990.0], 0.30)
	_streams["block"] = _sweep(0.10, 1400.0, 900.0, 0.25, 0.65)
	_streams["boss"] = _sweep(0.80, 70.0, 38.0, 0.55, 0.35)
	_streams["click"] = _sweep(0.06, 720.0, 620.0, 0.18, 0.05)
	_streams["fire"] = _sweep(0.25, 420.0, 160.0, 0.30, 0.50)
	_streams["arrow"] = _sweep(0.16, 1500.0, 260.0, 0.26, 0.55)
	_streams["quake"] = _sweep(0.42, 95.0, 32.0, 0.50, 0.28)
	_streams["cast"] = _sweep(0.34, 180.0, 620.0, 0.28, 0.18)
	_streams["victory"] = _chime(1.10, [440.0, 554.0, 660.0, 880.0], 0.32)
	_streams["defeat"] = _sweep(1.20, 150.0, 30.0, 0.45, 0.20)
	_streams["thunder"] = _sweep(1.5, 63.0, 27.0, 0.20, 0.28)
	_streams["limbo_whisper"] = _whisper()
	_streams["relic_chest"] = _chime(0.68, [209.0, 314.0, 418.0, 627.0], 0.32)
	_streams["relic_chest_rare"] = _chime(0.85, [196.0, 293.7, 392.0, 523.3], 0.31)
	_streams["relic_chest_legendary"] = _chime(1.20, [130.8, 196.0, 261.6, 392.0, 622.3], 0.37)
	_streams["relic_crack"] = _sweep(0.23, 330.0, 63.0, 0.38, 0.80)
	_streams["relic_iron"] = _sweep(0.49, 125.0, 60.0, 0.30, 0.53)
	_streams["relic_altar"] = _chime(0.79, [126.0, 189.0, 252.0], 0.30)
	_streams["wolf_howl"] = _sweep(0.96, 324.0, 176.0, 0.37, 0.12)
	_streams["phase_limbo"] = _chime(1.0, [131.0, 156.0, 233.0], 0.4)
	_streams["phase_condesa"] = _sweep(0.76, 580.0, 122.0, 0.30, 0.22)
	_streams["phase_rey"] = _chime(1.1, [93.0, 148.0, 221.0], 0.44)

func _whisper() -> AudioStreamWAV:
	var duration := 2.15
	var n := int(duration * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var breath := 0.0
	for i in n:
		var t := float(i) / RATE
		breath = lerpf(breath, randf_range(-1.0, 1.0), 0.22)
		var envelope := sin(PI * t / duration) * (0.45 + 0.55 * pow(absf(sin(t * 7.8)), 3))
		var air := breath * (0.5 + 0.3 * sin(TAU * (480 - t * 48) * t) + 0.2 * sin(TAU * 1030 * t))
		data.encode_s16(i * 2, int(air * envelope * 4600))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


func _sweep(duration: float, f0: float, f1: float, volume: float, noise_amt: float) -> AudioStreamWAV:
	var n := int(duration * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / duration
		var freq: float = lerpf(f0, f1, k)
		phase += TAU * freq / RATE
		var env: float = minf(t * 60.0, 1.0) * pow(maxf(1.0 - k, 0.0), 1.7)
		var noise: float = randf_range(-1.0, 1.0)
		var s: float = (sin(phase) * (1.0 - noise_amt) + noise * noise_amt) * env * volume
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav


func _chime(duration: float, notes: Array, volume: float) -> AudioStreamWAV:
	var n := int(duration * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var step := duration / float(notes.size())
	for i in n:
		var t := float(i) / RATE
		var idx := mini(int(t / step), notes.size() - 1)
		var local := t - idx * step
		var env: float = minf(local * 90.0, 1.0) * pow(maxf(1.0 - local / step, 0.0), 2.0)
		var freq: float = notes[idx]
		var s: float = sin(TAU * freq * t) * env * volume
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav


func _make_music() -> AudioStreamWAV:
	var duration := 8.0
	var n := int(duration * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var swell: float = 0.55 + 0.45 * sin(TAU * 0.07 * t)
		var s := 0.16 * sin(TAU * 55.0 * t)
		s += 0.10 * sin(TAU * 82.5 * t + 0.5 * sin(TAU * 0.05 * t))
		s += 0.06 * sin(TAU * 110.0 * t)
		s += 0.035 * sin(TAU * 164.8 * t + 1.3 * sin(TAU * 0.09 * t))
		s *= swell
		s += randf_range(-1.0, 1.0) * 0.008
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav
