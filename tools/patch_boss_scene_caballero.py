import pathlib

p = pathlib.Path("Scenes/Boss/Boss.tscn")
s = p.read_text(encoding="utf-8")
s = s.replace('path="res://scripts/boss_carmesi.gd"', 'path="res://scripts/boss_caballero.gd"')
s = s.replace('path="res://Assets/BOSS/carmesi_frames.tres"', 'path="res://Assets/BOSS/caballero_frames.tres"')
p.write_text(s, encoding="utf-8")
old = pathlib.Path("Assets/BOSS/carmesi_frames.tres")
if old.exists():
    old.unlink()
print("patched")
