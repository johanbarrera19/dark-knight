import re

path = "scripts/game_state.gd"
src = open(path, encoding="utf-8").read()
start = src.find("const WEAPONS := [")
if start < 0:
    raise SystemExit("WEAPONS block not found")
end = src.find("\n]\n", start)
if end < 0:
    raise SystemExit("WEAPONS end not found")
end += 3
replacement = (
    'const WEAPON_DATA := preload("res://scripts/weapon_data.gd")\n'
    "const WEAPONS := WEAPON_DATA.WEAPONS\n"
)
src = src[:start] + replacement + src[end:]
open(path, "w", encoding="utf-8").write(src)
print("replaced WEAPONS block")
