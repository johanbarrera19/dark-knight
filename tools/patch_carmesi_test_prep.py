import pathlib

p = pathlib.Path("scripts/carmesi_wave.gd")
s = p.read_text(encoding="utf-8")
s = s.replace("func _ready() -> void:\n\tz_index = 5", "func _ready() -> void:\n\tadd_to_group(\"carmesi_waves\")\n\tz_index = 5")
p.write_text(s, encoding="utf-8")

p = pathlib.Path("scripts/test_boss_system.gd")
s = p.read_text(encoding="utf-8")
s = s.replace("\tplayer.global_position = boss.global_position + Vector2(300.0, 0.0)\n\tawait get_tree().physics_frame",
              "\tboss.state = \"chase\"\n\tboss.attack_cd = 99.0\n\tboss.dash_cd = 99.0\n\tboss.wave_cd = 99.0\n\tplayer.global_position = boss.global_position + Vector2(300.0, 0.0)\n\tawait get_tree().physics_frame")
p.write_text(s, encoding="utf-8")
print("patched")
