extends SceneTree
## Recupera las texturas del boss desde la caché de importación de Godot.

const ITEMS := [
	["res://.godot/imported/JEFE.png-15b6f067bfd65f083bf98fc2d15ac63b.ctex", "res://Assets/BOSS/JEFE.png"],
	["res://.godot/imported/EFECTOS.png-caedf2e0025b300efa621fffc20ef138.ctex", "res://Assets/BOSS/EFECTOS.png"],
	["res://.godot/imported/boss_frames.png-b75a7047cb3b681ca7874cdfce89ea98.ctex", "res://Assets/BOSS/boss_frames.png"],
	["res://.godot/imported/fx_orbe.png-39aa84916edad3e77c2c1619372a02a7.ctex", "res://Assets/BOSS/fx_orbe.png"],
	["res://.godot/imported/fx_filo_suelo.png-e3764272655aad9044479398d096c636.ctex", "res://Assets/BOSS/fx_filo_suelo.png"],
	["res://.godot/imported/fx_filo_aire.png-11a17d168a82f00458b783d565c61fdf.ctex", "res://Assets/BOSS/fx_filo_aire.png"],
	["res://.godot/imported/fx_flecha.png-d0223f064fd3551c22bdf375465af036.ctex", "res://Assets/BOSS/fx_flecha.png"],
	["res://.godot/imported/fx_impacto.png-64ea5759c2e170f629e4c44827e41c1d.ctex", "res://Assets/BOSS/fx_impacto.png"],
]


func _init() -> void:
	for item in ITEMS:
		var src: String = item[0]
		var dst: String = item[1]
		var res = ResourceLoader.load(src)
		print("LOAD ", src, " -> ", res)
		if res is Texture2D:
			var img: Image = (res as Texture2D).get_image()
			print("  size ", img.get_size(), " -> ", dst)
			var err := img.save_png(dst)
			print("  save err ", err)
	quit()
