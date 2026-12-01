import pathlib

p = pathlib.Path("scripts/level.gd")
s = p.read_text(encoding="utf-8")
s = s.replace("\tif boss_tile.x < 0 or boss == null:\n\t\treturn\n\tvar area := Area2D.new()",
              "\tif boss == null:\n\t\treturn\n\tvar area := Area2D.new()")
s = s.replace("\tarea.position = Vector2((boss_tile.x - 4) * LevelData.TILE, height * LevelData.TILE * 0.5)",
              "\tarea.position = Vector2(boss.global_position.x - 4.0 * LevelData.TILE, height * LevelData.TILE * 0.5)")
p.write_text(s, encoding="utf-8")
print("patched")
