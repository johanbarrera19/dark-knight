extends Node
## Audio del juego. Las voces cortas se reutilizan y la música se mezcla en AudioScore.

const SCORE := preload("res://scripts/audio_score.gd")
const ROOT := "res://Assets/audio/"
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
	"block": "combat/clash",
	"cast": "bosses/guardian/cast",
	"death": "bosses/guardian/death",
	"boss": "bosses/guardian/intro",
	"quake": "bosses/king/slam",
	"slash": "bosses/guardian/sweep",
	"hit": "combat/stone",
}
const DETAILS := {
	"forest": ["forest/crow", "forest/whisper", "forest/bell"],
	"village": ["village/wood", "village/murmer", "village/thunder"],
	"catacombs": ["catacombs/bubbles", "catacombs/breath", "catacombs/drip"],
	"cathedral": ["cathedral/bell", "cathedral/gears", "cathedral/weight"],
	"wrath": ["village/thunder", "local/scream", "local/chain"],
	"heresy": ["cathedral/bell", "local/lava", "forest/whisper"],
}
const THREAT_STATES := ["attack", "lunge", "recover", "guard", "evade"]
const ENEMY_VOICES := ["skeleton", "vampire", "zombie", "werewolf", "healer"]
const SPATIAL_RANGE := 620.0

var score := SCORE.new()
var _assets: Dictionary = {}
var _spatial: Array[AudioStreamPlayer2D] = []
var _flat: Array[AudioStreamPlayer] = []
var _interface: Array[AudioStreamPlayer] = []
var _last_started: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _listener: CharacterBody2D
var _bosses: Array[WeakRef] = []
var _danger: Dictionary = {}
var _altar: WeakRef
var _rest: WeakRef
var _heartbeat := 0.0
var _combat_hold := 0.0
var _tension_hold := 0.0
var _detail_timer := 0.0
var _emitter_timer := 0.0
var _world_paused := false
var _previous_detail := ""
var _target_mix := PackedFloat32Array()
var _current_mix := PackedFloat32Array()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	add_child(score)
	for i in (12 if GameState.handheld else 18):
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
	score.paused = get_tree().paused and is_instance_valid(_listener)
	if score.paused != _world_paused:
		_world_paused = score.paused
		for voice in _spatial:
			voice.stream_paused = _world_paused
	_heartbeat -= wall_delta
	if _heartbeat <= 0.0 and not score.level_theme.is_empty() and is_instance_valid(_listener):
		_heartbeat = .20
		_decide_score()
	score.mix(wall_delta)
	if not get_tree().paused and is_instance_valid(_listener) and not _listener.dead:
		_detail_timer -= wall_delta
		if _detail_timer <= 0.0 and score.mode in ["exploration", "tension", "rest"]:
			_play_detail()
		_emitter_timer -= wall_delta
		if _emitter_timer <= 0.0:
			_play_emitter()


func play(sound: String) -> void:
	var cue: String = FALLBACK.get(sound, sound)
	if cue.begins_with("ui/"):
		var priority := 1 if cue == "ui/select" else 3
		_play(cue, _interface, Vector2.ZERO, priority, -4.0, "UI")
	else:
		_play(cue, _flat, Vector2.ZERO, 2, -5.0, "Ambience" if sound == "thunder" or cue.begins_with("ambience/") else "SFX")


func play_at(cue: String, position: Vector2, priority := 2, gain := 0.0) -> void:
	if not is_instance_valid(_listener) or get_tree().paused:
		return
	if _listener.global_position.distance_squared_to(position) > SPATIAL_RANGE * SPATIAL_RANGE:
		return
	var asset: String = FALLBACK.get(cue, cue)
	var bus := "Ambience" if asset.begins_with("ambience/") else "SFX"
	_play(asset, _spatial, position, priority, gain - 3.0, bus)


func hero(cue: String, position: Vector2, priority := 2, gain := 0.0) -> void:
	var name := "kael" if GameState.selected_character == GameState.KAEL else "azrael"
	play_at("characters/%s/%s" % [name, cue], position, priority, gain)


func recharge(parent: Node2D) -> void:
	var hero_id := "kael" if GameState.selected_character == GameState.KAEL else "azrael"
	var voice := AudioStreamPlayer2D.new()
	voice.name = "RechargeSound"
	voice.bus = "SFX"
	voice.volume_db = -3.0
	voice.stream = _sample("characters/%s/recharge" % hero_id)
	parent.add_child(voice)
	if voice.stream:
		voice.play()


func power(id: String, stage: String, position: Vector2, priority := 2, gain := 0.0) -> void:
	play_at("powers/%s/%s" % [id, stage], position, priority, gain)


func surface(body: Object) -> String:
	return String(body.get_meta("audio_surface", "stone")) if is_instance_valid(body) else "stone"


func enemy(cue: String, kind: int, position: Vector2, priority := 1) -> void:
	play_at("enemies/%s/%s" % [ENEMY_VOICES[kind], cue], position, priority, -4.0)


func _play(cue: String, bank: Array, position: Vector2, priority: int, gain: float, bus: String) -> void:
	var now := Time.get_ticks_msec()
	var interval := 135 if cue.ends_with("/step") else (240 if cue.ends_with("/alert") else (110 if cue == "ui/setting" else 65))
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
	if not _assets.has(cue):
		var path := ROOT + cue + ".wav"
		_assets[cue] = load(path) if ResourceLoader.exists(path, "AudioStreamWAV") else null
		if _assets[cue] == null:
			push_warning("No se encontró el recurso de audio " + cue)
	return _assets[cue]


func play_music(pitch: float = 1.0) -> void:
	_clear_world()
	score.stinger.stop()
	score.stinger.stream = null
	_story("menu", pitch)


func play_selection() -> void:
	_story("selection")


func play_prologue() -> void:
	_clear_world()
	_story("prologue")


func _story(key: String, pitch := 1.0) -> void:
	score.story(key, SCORE.loop(ROOT + "music/menus/" + key + ".wav"), pitch)


func play_level(theme: String, actor: CharacterBody2D) -> void:
	if _listener == actor and score.level_theme == theme:
		return
	_clear_world()
	_listener = actor
	var ears := actor.get_node_or_null("GameAudioListener") as AudioListener2D
	if ears == null:
		ears = AudioListener2D.new()
		ears.name = "GameAudioListener"
		actor.add_child(ears)
		actor.tree_exiting.connect(_world_exited.bind(actor), CONNECT_ONE_SHOT)
	ears.make_current()
	_detail_timer = _rng.randf_range(8.0, 14.0)
	_emitter_timer = 1.0
	score.enter_level(theme)


func stop_music() -> void:
	_clear_world()
	score.stop()


func _clear_world() -> void:
	score.map_open = false
	_listener = null
	_bosses.clear()
	_danger.clear()
	_rest = null
	_altar = null
	_combat_hold = 0.0
	_tension_hold = 0.0
	_previous_detail = ""
	_last_started.clear()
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


func _world_exited(actor: CharacterBody2D) -> void:
	if _listener == actor:
		stop_music()


func boss_started(boss: Node2D) -> void:
	_bosses.append(weakref(boss))
	if not boss.is_miniboss and not score.level_theme.is_empty():
		score.request("boss", boss.phase)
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
	score.area_tension = 0.18 if mood in ["haunted", "marsh", "mine", "cavern", "styx_marsh", "styx_ruins", "violence_forest", "violence_river", "violence_desert"] else (0.09 if mood in ["hall", "crypt", "styx_gate", "dis_graves", "dis_cathedral", "dis_sanctuary"] else 0.0)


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
	if _listener.dead:
		return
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
		if foe.is_in_group("boss") or foe.dead or not foe.is_physics_processing():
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
	play_at("ambience/" + _previous_detail, _listener.global_position + offset, 0, -8.0)


func _play_emitter() -> void:
	_emitter_timer = _rng.randf_range(1.35, 2.60)
	var closest: Node2D
	var distance := 355.0 ** 2
	for node in get_tree().get_nodes_in_group("audio_emitter"):
		var emitter := node as Node2D
		if not emitter.is_visible_in_tree():
			continue
		var range_squared := _listener.global_position.distance_squared_to(emitter.global_position)
		if range_squared < distance:
			distance = range_squared
			closest = emitter
	if closest:
		play_at("ambience/local/" + String(closest.get_meta("audio_cue")), closest.global_position, 0, -11.0)


func tag_emitter(node: Node2D, cue: String) -> void:
	node.set_meta("audio_cue", cue)
	node.add_to_group("audio_emitter")
