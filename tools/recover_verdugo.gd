extends SceneTree

func _init() -> void:
	var pairs := {
		"res://.godot/imported/boss_frames.png-6c33531db1a508cf231e5b2ba40ff224.ctex": "res://tools/sheet_analysis/verdugo_frames_recovered.png",
		"res://.godot/imported/JEFE.png-a0f6f0d329a57b572e14bbb0b306219f.ctex": "res://tools/sheet_analysis/verdugo_jefe_recovered.png",
		"res://.godot/imported/boss_frames.png-b75a7047cb3b681ca7874cdfce89ea98.ctex": "res://tools/sheet_analysis/compact_recovered.png",
	}
	for src in pairs:
		var tex = ResourceLoader.load(src)
		if tex == null:
			print("MISS ", src)
			continue
		var img: Image = tex.get_image()
		if img == null:
			print("NOIMG ", src)
			continue
		img.save_png(pairs[src])
		print("SAVED ", pairs[src], " ", img.get_width(), "x", img.get_height())
	quit()
