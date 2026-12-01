import pathlib

p = pathlib.Path("scripts/test_boss_system.gd")
s = p.read_text(encoding="utf-8")
s = s.replace("\tboss.facing = 1\n\tboss.invuln = 0.0\n\tawait get_tree().physics_frame\n\tvar before: float = GameState.health\n\tboss._start_attack(id)",
              "\tboss.facing = -1\n\tboss.invuln = 0.0\n\tawait get_tree().physics_frame\n\tvar before: float = GameState.health\n\tboss._start_attack(id)")
s = s.replace("\tboss.global_position = Vector2(boss.global_position.x, boss.spawn_position.y)\n\tboss.facing = 1\n\tawait get_tree().physics_frame\n\tvar before: float = GameState.health\n\tboss._start_attack(\"combo\")",
              "\tboss.global_position = Vector2(boss.global_position.x, boss.spawn_position.y)\n\tboss.facing = -1\n\tawait get_tree().physics_frame\n\tvar before: float = GameState.health\n\tboss._start_attack(\"combo\")")
s = s.replace("\tplayer.global_position = boss.global_position + Vector2(-300.0, 0.0)\n\tawait get_tree().physics_frame\n\tawait get_tree().physics_frame\n\t_check(boss.facing == -1",
              "\tboss.state = \"chase\"\n\tboss.attack_cd = 99.0\n\tboss.dash_cd = 99.0\n\tboss.wave_cd = 99.0\n\tplayer.global_position = boss.global_position + Vector2(-300.0, 0.0)\n\tawait get_tree().physics_frame\n\tawait get_tree().physics_frame\n\t_check(boss.facing == -1")
p.write_text(s, encoding="utf-8")
print("patched")
