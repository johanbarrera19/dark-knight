import pathlib

# 1) Use only boss-only frames: no energy ball / portal frames in the boss
#    animation.  The projectile is spawned by code.
p = pathlib.Path("tools/build_boss_nuevo.py")
s = p.read_text(encoding="utf-8")
old = '''    ("fall", 10.0, False, [(2, i) for i in range(0, 4)]),
    ("land", 9.0, False, [(2, 4), (2, 5)]),'''
new = '''    ("fall", 10.0, False, [(2, i) for i in range(0, 3)]),
    ("land", 9.0, False, [(2, 3), (2, 4), (2, 5)]),'''
if old not in s:
    print("MISS fall/land")
s = s.replace(old, new)
old = '''    ("special_windup", 6.0, False, [(3, i) for i in range(0, 4)]),
    ("special_cast", 8.0, False, [(3, i) for i in range(4, 8)]),
    ("arrow_windup", 6.0, False, [(3, i) for i in range(0, 4)]),
    ("arrow_shoot", 11.0, False, [(3, i) for i in range(4, 8)]),'''
new = '''    ("special_windup", 6.0, False, [(3, 4), (3, 5)]),
    ("special_cast", 8.0, False, [(3, 5), (3, 6), (3, 7)]),
    ("arrow_windup", 6.0, False, [(3, 4), (3, 5)]),
    ("arrow_shoot", 11.0, False, [(3, 5), (3, 6), (3, 7)]),'''
if old not in s:
    print("MISS special")
s = s.replace(old, new)

# 2) Soften the alpha edge left by the black-background key.
old = '''    out = a.copy()
    out[reach, 3] = 0
    out[~reach, 3] = 255
    return out'''
new = '''    out = a.copy()
    out[reach, 3] = 0
    out[~reach, 3] = 255
    alpha = Image.fromarray(out[:, :, 3]).filter(ImageFilter.GaussianBlur(0.6))
    out[:, :, 3] = np.array(alpha)
    out[out[:, :, 3] < 8, 3] = 0
    return out'''
if old not in s:
    print("MISS alpha")
s = s.replace(old, new)
s = s.replace("from PIL import Image, ImageDraw", "from PIL import Image, ImageDraw, ImageFilter")
p.write_text(s, encoding="utf-8")
print("builder patched")

# 3) Brightness / lighting / mipmap filtering in the boss controller.
p = pathlib.Path("scripts/boss.gd")
s = p.read_text(encoding="utf-8")
s = s.replace("sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR",
              "sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS")
s = s.replace("var target_energy := 1.0 + sin(anim_time * 5.0) * 0.1",
              "var target_energy := 1.15 + sin(anim_time * 5.0) * 0.1")
old = '''	var tint := Color(
		1.0 + flash * 2.0,
		1.0 + flash * 0.45,
		1.0 + flash * 0.45,
		1.0
	)'''
new = '''	# Slight exposure lift: the new sheet is very dark (black armour) and the
	# game background is dark, so this keeps the silhouette and red cape
	# readable without washing out the design.
	var base := 1.12
	var tint := Color(
		base + flash * 2.0,
		base * 0.95 + flash * 0.45,
		base * 0.95 + flash * 0.45,
		1.0
	)'''
if old not in s:
    print("MISS tint")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("boss patched")

# 4) Scenes: mipmap filter + stronger light.
for path in ["Scenes/Boss/Boss.tscn", "Scenes/Levels/Level3.tscn"]:
    p = pathlib.Path(path)
    s = p.read_text(encoding="utf-8")
    s = s.replace("texture_filter = 2", "texture_filter = 4")
    p.write_text(s, encoding="utf-8")
p = pathlib.Path("Scenes/Boss/Boss.tscn")
s = p.read_text(encoding="utf-8")
s = s.replace("energy = 0.9", "energy = 1.1")
s = s.replace("texture_scale = 0.9", "texture_scale = 1.1")
p.write_text(s, encoding="utf-8")

# 5) Enable mipmaps in the import settings.
p = pathlib.Path("Assets/BOSS/boss_frames.png.import")
s = p.read_text(encoding="utf-8")
s = s.replace("mipmaps/generate=false", "mipmaps/generate=true")
p.write_text(s, encoding="utf-8")
print("import patched")
