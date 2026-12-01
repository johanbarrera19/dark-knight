extends SceneTree
## Headless sanity check for the boss sprite resources.

func _init() -> void:
	for path in [
		"res://Assets/BOSS/frames.tres",
		"res://Assets/BOSS/fx_orbe.tres",
		"res://Assets/BOSS/fx_filo_suelo.tres",
		"res://Assets/BOSS/fx_filo_aire.tres",
		"res://Assets/BOSS/fx_flecha.tres",
		"res://Assets/BOSS/fx_impacto.tres",
	]:
		var sf := load(path) as SpriteFrames
		if sf == null:
			print("FAIL ", path)
			continue
		print("OK ", path)
		for anim in sf.get_animation_names():
			var n: int = sf.get_frame_count(anim)
			var tex: Texture2D = sf.get_frame_texture(anim, 0)
			var size := Vector2.ZERO
			if tex != null:
				size = tex.get_size()
			print("   ", anim, " frames=", n, " size=", size, " fps=", sf.get_animation_speed(anim), " loop=", sf.get_animation_loop(anim))
	quit()
