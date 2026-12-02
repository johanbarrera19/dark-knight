extends Node
## The two music decks crossfade full scores. Within each score, the three
## stems start together and stay in sync as their gains change.

const MUSIC_ROOT := "res://Assets/audio/music/"
const LEVEL_MIX := {
	"exploration": Vector4(0.90, 0.0, 0.0, 0.82),
	"tension": Vector4(0.93, 0.47, 0.0, 0.72),
	"combat": Vector4(0.94, 0.82, 0.78, 0.58),
	"danger": Vector4(0.77, 1.0, 0.48, 0.90),
	"rest": Vector4(0.58, 0.0, 0.0, 0.52),
}
const BOSS_MIX := [
	Vector3(0.97, 0.12, 0.0),
	Vector3(0.95, 0.87, 0.34),
	Vector3(0.92, 1.0, 0.94),
]
const FADE_SECONDS := 1.55
const STEM_FADE_SECONDS := 1.85
const SILENT_DB := -72.0

var mode := "exploration"
var phase := 0
var requested := ""
var level_theme := ""
var active := ""
var area_tension := 0.0
var players: Array[AudioStreamPlayer] = []
var atmospheres: Array[AudioStreamPlayer] = []
var _music_keys: Array[String] = ["", ""]
var _ambi_keys: Array[String] = ["", ""]
var _music_share := Vector2.ZERO
var _ambi_share := Vector2.ZERO
var _weights: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _cursor := {}
var _music_target := -1
var _ambi_target := -1
var _story_stream: AudioStream
var _story_pitch := 1.0
var map_open := false
var paused := false
var stinger: AudioStreamPlayer
var _stinger_gain := 1.0


func _ready() -> void:
	for slot in 2:
		players.append(_channel("Music"))
		atmospheres.append(_channel("Ambience"))
	stinger = _channel("Music")
	stinger.volume_db = -2.0
	stinger.finished.connect(func(): stinger.stream = null)


func accent(cue: String) -> void:
	var track := ResourceLoader.load(MUSIC_ROOT + "stingers/" + cue + ".wav") as AudioStream
	if track == null:
		return
	stinger.stream = track
	stinger.play()


func _channel(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	player.volume_db = SILENT_DB
	add_child(player)
	return player


func enter_level(theme: String) -> void:
	if level_theme != theme:
		_cursor.clear()
	level_theme = theme
	_story_stream = null
	area_tension = 0.0
	mode = "exploration"
	phase = 0
	requested = "world/" + theme


func story(key: String, track: AudioStream, pitch: float) -> void:
	_story_stream = track
	_story_pitch = pitch
	level_theme = ""
	_cursor.clear()
	mode = "exploration"
	phase = 0
	requested = key
	area_tension = 0.0


func request(next: String, step: int) -> void:
	mode = next
	phase = step
	requested = ("boss/" if mode == "boss" else "world/") + level_theme


func stop() -> void:
	requested = ""
	_story_stream = null
	level_theme = ""
	_music_target = -1
	_ambi_target = -1
	_cursor.clear()
	map_open = false


func mix(delta: float) -> void:
	_update_music_target()
	var bed := level_theme if not level_theme.is_empty() else ("forest" if requested == "prologue" else "")
	_update_ambience_target(bed)
	var level_gains: Vector4 = LEVEL_MIX.get(mode, LEVEL_MIX.combat)
	_stinger_gain = move_toward(_stinger_gain, .32 if stinger.playing else 1.0, delta * (6.0 if stinger.playing else 1.1))
	var duck := _stinger_gain * (.38 if paused and mode != "rest" and not map_open else 1.0)
	var music_fade := .32 if not map_open and requested.begins_with("boss/") and active != requested else FADE_SECONDS
	if mode == "exploration" and not level_theme.is_empty():
		level_gains.y = area_tension
	for slot in 2:
		_music_share[slot] = move_toward(_music_share[slot], 1.0 if slot == _music_target else 0.0, delta / music_fade)
		_ambi_share[slot] = move_toward(_ambi_share[slot], 1.0 if slot == _ambi_target else 0.0, delta / FADE_SECONDS)
		var key := _music_keys[slot]
		if not key.is_empty():
			var player := players[slot]
			var musical_mix := Vector3(level_gains.x, level_gains.y, level_gains.z)
			if key.begins_with("boss/"):
				musical_mix = BOSS_MIX[clampi(phase, 0, 2)] if mode == "boss" else _weights[slot]
			elif not key.begins_with("world/"):
				musical_mix = Vector3(.79, 0.0, 0.0)
			if slot == _music_target:
				_weights[slot] = _weights[slot].move_toward(musical_mix, delta * 1.2 / STEM_FADE_SECONDS)
			var sync := player.stream as AudioStreamSynchronized
			if sync:
				for stem in sync.stream_count:
					var db := _db(_weights[slot][stem])
					if not is_equal_approx(db, sync.get_sync_stream_volume(stem)):
						sync.set_sync_stream_volume(stem, db)
			var volume := _db(_music_share[slot] * .91 * duck * (_weights[slot].x if sync == null else 1.0))
			player.volume_db = lerpf(player.volume_db, volume, 1.0 - exp(-delta * 18.0))
			if _music_share[slot] <= 0.0 and slot != _music_target:
				_release_music(slot)
		var air := atmospheres[slot]
		if not _ambi_keys[slot].is_empty():
			var gain: float = (0.42 if mode == "boss" else level_gains.w) * (.30 if paused or map_open else 1.0)
			air.volume_db = move_toward(air.volume_db, _db(_ambi_share[slot] * gain), delta * 39.0)
			if _ambi_share[slot] <= 0.0 and slot != _ambi_target:
				air.stop()
				air.stream = null
				_ambi_keys[slot] = ""


func _update_music_target() -> void:
	var next := "map" if map_open else ("rest" if mode == "rest" and not level_theme.is_empty() else requested)
	if next.is_empty():
		active = ""
		return
	var same := _music_keys.find(next)
	if same >= 0:
		_music_target = same
		active = next
		return
	var slot := _music_keys.find("")
	if slot < 0:
		# Finish the current crossfade before loading a third score.
		return
	var track: AudioStream
	var lengths := ["score", "rise", "fury"] if next.begins_with("boss/") else ["score", "tension", "combat"]
	if next.contains("/"):
		var folder := "bosses/" if next.begins_with("boss/") else "circles/"
		var theme := next.get_slice("/", 1)
		track = _load_score(MUSIC_ROOT + folder + theme + "/", lengths)
		if track == null:
			track = loop(MUSIC_ROOT + folder + theme + "/score.wav")
	else:
		track = loop(MUSIC_ROOT + "menus/" + next + ".wav") if next in ["rest", "map"] else _story_stream
	if track == null:
		return
	var player := players[slot]
	player.stream = track
	player.pitch_scale = _story_pitch if next == requested and not next.contains("/") else 1.0
	player.volume_db = SILENT_DB
	_music_keys[slot] = next
	_music_target = slot
	active = next
	_weights[slot] = Vector3(.90, 0.0, 0.0) if next.begins_with("world/") else Vector3(.97, 0.10, 0.0)
	player.play(float(_cursor.get(next, 0.0)))


func _release_music(slot: int) -> void:
	var player := players[slot]
	var key := _music_keys[slot]
	if key == "world/" + level_theme:
		var length := player.stream.get_length()
		_cursor[key] = fposmod(player.get_playback_position(), length) if length > 0.0 else 0.0
	player.stop()
	player.stream = null
	_music_keys[slot] = ""


func _update_ambience_target(theme: String) -> void:
	if theme.is_empty():
		_ambi_target = -1
		return
	var same := _ambi_keys.find(theme)
	if same >= 0:
		_ambi_target = same
		return
	var slot := _ambi_keys.find("")
	if slot < 0:
		return
	var track := loop("res://Assets/audio/ambience/%s/bed.wav" % theme)
	if track == null:
		return
	var player := atmospheres[slot]
	player.stream = track
	player.volume_db = SILENT_DB
	_ambi_keys[slot] = theme
	_ambi_target = slot
	player.play()


func _load_score(folder: String, stems: Array) -> AudioStream:
	var same_time := AudioStreamSynchronized.new()
	same_time.stream_count = stems.size()
	for i in stems.size():
		var track := loop(folder + stems[i] + ".wav")
		if track == null:
			return null
		same_time.set_sync_stream(i, track)
		same_time.set_sync_stream_volume(i, SILENT_DB if i > 0 else 0.0)
	return same_time


static func loop(path: String) -> AudioStreamWAV:
	if not ResourceLoader.exists(path, "AudioStreamWAV"):
		return null
	var source := ResourceLoader.load(path, "AudioStreamWAV", ResourceLoader.CACHE_MODE_IGNORE) as AudioStreamWAV
	if source:
		source.loop_mode = AudioStreamWAV.LOOP_FORWARD
		source.loop_begin = 0
		source.loop_end = roundi(source.get_length() * source.mix_rate)
	return source


static func _db(gain: float) -> float:
	return linear_to_db(maxf(gain, db_to_linear(SILENT_DB)))
