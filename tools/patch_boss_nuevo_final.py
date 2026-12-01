import pathlib

p = pathlib.Path("scripts/boss.gd")
s = p.read_text(encoding="utf-8")
repl = {
    "const SPRITE_SCALE := 0.80": "const SPRITE_SCALE := 0.75",
    "const SPRITE_OFFSET_Y := -75.0": "const SPRITE_OFFSET_Y := -70.0",
    "const BODY_SIZE := Vector2(40.0, 84.0)": "const BODY_SIZE := Vector2(38.0, 80.0)",
    "const CONTACT_RANGE := 52.0": "const CONTACT_RANGE := 48.0",
    "return global_position + Vector2(facing * 24.0, -58.0)": "return global_position + Vector2(facing * 22.0, -54.0)",
    "center = global_position + Vector2(facing * 26.0, -74.0)\n\t\t\tsize = Vector2(50.0, 60.0)": "center = global_position + Vector2(facing * 24.0, -69.0)\n\t\t\tsize = Vector2(50.0, 58.0)",
    "center = Vector2(global_position.x + facing * 30.0, ground_y - 30.0)\n\t\t\tsize = Vector2(70.0, 64.0)": "center = Vector2(global_position.x + facing * 28.0, ground_y - 30.0)\n\t\t\tsize = Vector2(58.0, 44.0)",
    "center = global_position + Vector2(facing * 40.0, -44.0)\n\t\t\tsize = Vector2(64.0, 42.0)": "center = global_position + Vector2(facing * 38.0, -42.0)\n\t\t\tsize = Vector2(68.0, 44.0)",
    "shadow.scale = Vector2(1.2, 0.8)": "shadow.scale = Vector2(1.1, 0.7)",
    "light.position = Vector2(0.0, -58.0)": "light.position = Vector2(0.0, -55.0)",
    "hand_light.position = Vector2(0.0, -58.0)": "hand_light.position = Vector2(0.0, -55.0)",
    "shadow.scale = Vector2(1.2 * (1.0 - shrink * 0.4), 0.8 * (1.0 - shrink * 0.5))": "shadow.scale = Vector2(1.1 * (1.0 - shrink * 0.4), 0.7 * (1.0 - shrink * 0.5))",
    "light.position = Vector2(facing * 6.0, -58.0 + bob * 0.3)": "light.position = Vector2(facing * 6.0, -55.0 + bob * 0.3)",
    "hand_light.position = Vector2(facing * 24.0, -58.0 + bob * 0.5)": "hand_light.position = Vector2(facing * 22.0, -55.0 + bob * 0.5)",
    '\t\t"energy", "ground", "air":\n\t\t\treturn "special_windup"': '\t\t"ground":\n\t\t\treturn "ground_windup"\n\t\t"energy", "air":\n\t\t\treturn "special_windup"',
    '\t\t"energy", "ground", "air":\n\t\t\treturn "special_cast"': '\t\t"ground":\n\t\t\treturn "ground_cast"\n\t\t"energy", "air":\n\t\t\treturn "special_cast"',
}
for a, b in repl.items():
    if a not in s:
        print("MISS:", a[:60])
    s = s.replace(a, b)
p.write_text(s, encoding="utf-8")
print("boss.gd patched")

p = pathlib.Path("Scenes/Boss/Boss.tscn")
s = p.read_text(encoding="utf-8")
s = s.replace("size = Vector2(40, 84)", "size = Vector2(38, 80)")
s = s.replace("scale = Vector2(1.2, 0.8)", "scale = Vector2(1.1, 0.7)")
s = s.replace("scale = Vector2(0.8, 0.8)", "scale = Vector2(0.75, 0.75)")
s = s.replace("offset = Vector2(0, -75)", "offset = Vector2(0, -70)")
s = s.replace("position = Vector2(0, -42)", "position = Vector2(0, -40)")
s = s.replace("position = Vector2(0, -58)", "position = Vector2(0, -55)")
s = s.replace("texture_scale = 1.0", "texture_scale = 0.9")
p.write_text(s, encoding="utf-8")

p = pathlib.Path("Scenes/Levels/Level3.tscn")
s = p.read_text(encoding="utf-8")
s = s.replace("size = Vector2(40, 84)", "size = Vector2(38, 80)")
s = s.replace("scale = Vector2(0.8, 0.8)", "scale = Vector2(0.75, 0.75)")
s = s.replace("offset = Vector2(0, -75)", "offset = Vector2(0, -70)")
s = s.replace("position = Vector2(0, -42)", "position = Vector2(0, -40)")
p.write_text(s, encoding="utf-8")
print("scenes patched")
