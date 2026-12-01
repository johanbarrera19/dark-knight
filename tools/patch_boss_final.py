"""Final scale/tuning patch for the compact boss sheet."""
import pathlib

p = pathlib.Path("scripts/boss.gd")
s = p.read_text(encoding="utf-8")
repl = {
    "const CONTACT_DAMAGE := 12.0": "const CONTACT_DAMAGE := 10.0",
    "const CONTACT_RANGE := 62.0": "const CONTACT_RANGE := 52.0",
    "const SPRITE_SCALE := 0.60": "const SPRITE_SCALE := 0.80",
    "const SPRITE_OFFSET_Y := -95.0": "const SPRITE_OFFSET_Y := -75.0",
    "const BODY_SIZE := Vector2(48.0, 96.0)": "const BODY_SIZE := Vector2(40.0, 84.0)",
    "@export var slash_damage := 20.0": "@export var slash_damage := 18.0",
    "return global_position + Vector2(facing * 30.0, -72.0)": "return global_position + Vector2(facing * 24.0, -58.0)",
    "center = global_position + Vector2(facing * 32.0, -92.0)\n\t\t\tsize = Vector2(62.0, 74.0)": "center = global_position + Vector2(facing * 26.0, -74.0)\n\t\t\tsize = Vector2(50.0, 60.0)",
    "center = global_position + Vector2(facing * 38.0, -48.0)\n\t\t\tsize = Vector2(78.0, 58.0)": "center = global_position + Vector2(facing * 30.0, -40.0)\n\t\t\tsize = Vector2(62.0, 46.0)",
    "center = global_position + Vector2(facing * 50.0, -54.0)\n\t\t\tsize = Vector2(80.0, 52.0)": "center = global_position + Vector2(facing * 40.0, -44.0)\n\t\t\tsize = Vector2(64.0, 42.0)",
    "slash.scale = Vector2(0.45 * flip, 0.45)": "slash.scale = Vector2(0.32 * flip, 0.32)",
    "velocity = Vector2(leap_speed, -620.0)": "velocity = Vector2(leap_speed, -590.0)",
    "var spawn_x := global_position.x + facing * 30.0": "var spawn_x := global_position.x + facing * 24.0",
    "floor_y - 240.0": "floor_y - 210.0",
    "shadow.scale = Vector2(1.5, 1.0)": "shadow.scale = Vector2(1.2, 0.8)",
    "light.position = Vector2(0.0, -72.0)": "light.position = Vector2(0.0, -58.0)",
    "light.texture_scale = 1.3": "light.texture_scale = 1.0",
    "hand_light.position = Vector2(0.0, -72.0)": "hand_light.position = Vector2(0.0, -58.0)",
    "hand_light.texture_scale = 0.55": "hand_light.texture_scale = 0.45",
    "shadow.scale = Vector2(1.5 * (1.0 - shrink * 0.4), 1.0 * (1.0 - shrink * 0.5))": "shadow.scale = Vector2(1.2 * (1.0 - shrink * 0.4), 0.8 * (1.0 - shrink * 0.5))",
    "light.position = Vector2(facing * 8.0, -72.0 + bob * 0.3)": "light.position = Vector2(facing * 6.0, -58.0 + bob * 0.3)",
    "hand_light.position = Vector2(facing * 30.0, -72.0 + bob * 0.5)": "hand_light.position = Vector2(facing * 24.0, -58.0 + bob * 0.5)",
}
for a, b in repl.items():
    if a not in s:
        print("MISS:", a[:70])
    s = s.replace(a, b)
p.write_text(s, encoding="utf-8")
print("boss.gd patched")

# Projectile sizes for the ~80 px boss.
scene_patch = {
    "Scenes/Boss/BossEnergyBall.tscn": [
        ("radius = 13.0", "radius = 12.0"),
        ("scale = Vector2(0.24, 0.24)", "scale = Vector2(0.22, 0.22)"),
    ],
    "Scenes/Boss/BossGroundBlade.tscn": [
        ("size = Vector2(40, 46)", "size = Vector2(38, 40)"),
        ("scale = Vector2(0.3, 0.3)", "scale = Vector2(0.26, 0.26)"),
        ("position = Vector2(0, -23)", "position = Vector2(0, -20)"),
    ],
    "Scenes/Boss/BossAirBlade.tscn": [
        ("radius = 20.0", "radius = 18.0"),
        ("scale = Vector2(0.34, 0.34)", "scale = Vector2(0.3, 0.3)"),
    ],
    "Scenes/Boss/BossArrow.tscn": [
        ("size = Vector2(50, 10)", "size = Vector2(46, 9)"),
        ("scale = Vector2(0.22, 0.22)", "scale = Vector2(0.18, 0.18)"),
    ],
    "Scenes/Boss/BossBurst.tscn": [
        ("scale = Vector2(0.45, 0.45)", "scale = Vector2(0.32, 0.32)"),
    ],
}
for path, pairs in scene_patch.items():
    pp = pathlib.Path(path)
    text = pp.read_text(encoding="utf-8")
    for a, b in pairs:
        text = text.replace(a, b)
    pp.write_text(text, encoding="utf-8")
print("scenes patched")
