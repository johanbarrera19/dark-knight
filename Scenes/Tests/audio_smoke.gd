extends Node

const OPTIONS := preload("res://scripts/options_menu.gd")
const ROOT := "res://Assets/audio/"
const THEMES := ["forest", "village", "catacombs", "cathedral", "wrath", "heresy"]


class Listener extends CharacterBody2D:
	var dead := false


class Boss extends Node2D:
	var active := true
	var dead := false
	var is_miniboss := false
	var phase := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_verify.call_deferred()


func _verify() -> void:
	if not _verify_resources() or not await _verify_settings() or not await _verify_score():
		get_tree().quit(1)
		return
	var drain_until := Time.get_ticks_msec() + 1200
	while Time.get_ticks_msec() < drain_until:
		await get_tree().process_frame
	print("PASS audio smoke")
	get_tree().quit()


func _verify_resources() -> bool:
	for theme in THEMES:
		for group in ["world", "boss"]:
			var boss: bool = group == "boss"
			var names := ["score", "rise", "fury"] if boss else ["score", "tension", "combat"]
			var folder := "bosses" if boss else "circles"
			var stem_length := 0.0
			for name in names:
				var stream := Sfx.SCORE.loop(ROOT + "music/%s/%s/%s.wav" % [folder, theme, name])
				assert(stream and stream.stereo and stream.loop_mode == AudioStreamWAV.LOOP_FORWARD)
				assert(stream.loop_end > 0 and stream.get_length() > 0.0)
				if stem_length > 0:
					assert(is_equal_approx(stream.get_length(), stem_length))
				stem_length = stream.get_length()
		assert(Sfx.SCORE.loop(ROOT + "ambience/%s/bed.wav" % theme) != null)
	for hero in ["kael", "azrael"]:
		for surface in ["dirt", "stone", "metal", "wood", "water"]:
			for gait in ["walk", "run"]:
				assert(ResourceLoader.exists(ROOT + "characters/%s/steps/%s/%s.wav" % [hero, surface, gait]))
		for hit in range(1, 5 if hero == "kael" else 4):
			assert(ResourceLoader.exists(ROOT + "characters/%s/combo_%d.wav" % [hero, hit]))
	for skill in ["soul_cut", "reaper_storm", "judgement", "shadow_cut", "steel_dance", "blood_moon"]:
		for stage in ["gather", "travel", "contact", "fade"]:
			assert(ResourceLoader.exists(ROOT + "powers/%s/%s.wav" % [skill, stage]))
	print("PASS level and boss stems, loop metadata, skills, combo hits and surface assets")
	return true


func _verify_settings() -> bool:
	var options := OPTIONS.new()
	add_child(options)
	var keys := ["master_volume", "music_volume", "ambience_volume", "sfx_volume", "ui_volume"]
	var buses := ["Master", "Music", "Ambience", "SFX", "UI"]
	var values := [.85, .35, .45, .60, .75]
	for i in keys.size():
		var slider := options.find_child(keys[i], true, false) as HSlider
		assert(slider)
		slider.value = values[i]
	await get_tree().create_timer(.9).timeout
	for i in keys.size():
		var bus := AudioServer.get_bus_index(buses[i])
		assert(absf(AudioServer.get_bus_volume_db(bus) - linear_to_db(values[i])) < .02)
	var config := ConfigFile.new()
	assert(config.load(GameState.SAVE_PATH) == OK)
	for i in keys.size():
		var key: String = keys[i].trim_suffix("_volume")
		assert(is_equal_approx(float(config.get_value("settings", key)), values[i]))
	var master := AudioServer.get_bus_index("Master")
	var toggle := options.find_child("MuteAudio", true, false) as Button
	toggle.button_pressed = true
	await get_tree().create_timer(.8).timeout
	assert(AudioServer.is_bus_mute(master))
	toggle.button_pressed = false
	options.queue_free()
	print("PASS five volume controls, mute and persisted preferences")
	return true


func _verify_score() -> bool:
	await _settle()
	assert(Sfx.score.active == "menu")
	if "--measure-mix" in OS.get_cmdline_user_args():
		var bus := AudioServer.get_bus_index("Master")
		var peak := -80.0
		var deadline := Time.get_ticks_msec() + 750
		while Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
			peak = maxf(peak, AudioServer.get_bus_peak_volume_left_db(bus, 0))
		assert(peak > -50.0 and peak <= -1.0, "Master peak was %.1f dB" % peak)
		print("PASS decoded music at Master output (%.1f dB peak)" % peak)
	Sfx.play_selection()
	await _settle()
	assert(Sfx.score.active == "selection")
	Sfx.score.map_open = true
	await _settle()
	assert(Sfx.score.active == "map")
	Sfx.score.map_open = false
	await _settle()
	assert(Sfx.score.active == "selection")

	var actor := Listener.new()
	add_child(actor)
	Sfx.play_level("forest", actor)
	await _settle()
	assert(Sfx.score.active == "world/forest")
	assert(Sfx.score.players.filter(func(player): return player.playing).size() == 1)
	assert(actor.get_node("GameAudioListener").is_current())
	Sfx.play_at("ambience/local/fire", Vector2(100, 0))
	assert(Sfx._spatial.any(func(voice): return voice.playing and voice.bus == &"Ambience"))
	Sfx.play_at("combat/armor", Vector2(2000, 0), 4)
	assert(not Sfx._spatial.any(func(voice): return voice.playing and voice.bus == &"SFX"))

	var channel := Sfx.score.players[Sfx.score._music_target]
	var normal := channel.volume_db
	get_tree().paused = true
	await get_tree().create_timer(.5).timeout
	assert(channel.volume_db < normal - 7.0 and channel.playing)
	var rest := CanvasLayer.new()
	add_child(rest)
	Sfx.set_resting(rest, true)
	await _settle()
	assert(Sfx.score.active == "rest")
	Sfx.set_resting(rest, false)
	rest.queue_free()
	get_tree().paused = false

	var boss := Boss.new()
	add_child(boss)
	Sfx.boss_started(boss)
	await _settle()
	assert(Sfx.score.active == "boss/forest")
	var slot: int = Sfx.score._music_target
	var sync := Sfx.score.players[slot].stream as AudioStreamSynchronized
	var initial := sync.get_sync_stream_volume(2)
	boss.phase = 2
	await _settle()
	assert(Sfx.score._music_target == slot and Sfx.score.players[slot].stream == sync)
	assert(sync.get_sync_stream_volume(2) > initial + 20.0)
	boss.active = false
	Sfx.boss_ended(boss)
	await _settle()
	assert(Sfx.score.active == "world/forest")
	Sfx.score.accent("defeat")
	assert(Sfx.score.stinger.playing)
	actor.queue_free()
	await _settle()
	assert(Sfx.score.players.all(func(player): return not player.playing))
	assert(Sfx.score.atmospheres.all(func(player): return not player.playing))
	assert(Sfx._spatial.all(func(voice): return not voice.playing))
	Sfx.score.stinger.stop()
	Sfx.score.stinger.stream = null
	print("PASS menu contexts, distance, pause, rest, boss phase crossfade and world cleanup")
	return true


func _settle() -> void:
	await get_tree().create_timer(1.9).timeout
