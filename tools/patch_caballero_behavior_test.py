import pathlib

# Larger fireball and impact.
p = pathlib.Path("Scenes/Boss/CaballeroFireball.tscn")
s = p.read_text(encoding="utf-8")
s = s.replace("scale = Vector2(0.62, 0.62)", "scale = Vector2(0.95, 0.95)")
s = s.replace("radius = 14.0", "radius = 20.0")
p.write_text(s, encoding="utf-8")

p = pathlib.Path("Scenes/Boss/CaballeroImpact.tscn")
s = p.read_text(encoding="utf-8")
s = s.replace("scale = Vector2(0.55, 0.55)", "scale = Vector2(0.8, 0.8)")
p.write_text(s, encoding="utf-8")

# Test: far fireball, visible sword during cast, constant size.
p = pathlib.Path("scripts/test_boss_system.gd")
s = p.read_text(encoding="utf-8")
s = s.replace("player.global_position = boss.global_position + Vector2(160.0, 0.0)",
              "player.global_position = boss.global_position + Vector2(420.0, 0.0)")
s = s.replace('''	boss._start_fireball()
	await get_tree().create_timer(0.7).timeout
	var balls := get_tree().get_nodes_in_group("caballero_fireballs")
	_check(balls.size() >= 1, "se lanza una bola de fuego")
	await get_tree().create_timer(0.9).timeout''', '''	boss._start_fireball()
	await get_tree().create_timer(0.2).timeout
	_check(boss.sword.visible, "la espada sigue visible durante la bola de fuego")
	await get_tree().create_timer(0.4).timeout
	var balls := get_tree().get_nodes_in_group("caballero_fireballs")
	_check(balls.size() >= 1, "se lanza una bola de fuego")
	await get_tree().create_timer(2.0).timeout''')
s = s.replace('''	_check(before - GameState.health >= expected - 6.0, "%s aplica daño" % id)''',
              '''	_check(before - GameState.health >= expected - 6.0, "%s aplica daño" % id)
	_check(boss.sprite.scale.is_equal_approx(Vector2(0.55, 0.55)), "el tamaño del jefe se mantiene constante")''')
p.write_text(s, encoding="utf-8")
print("patched")
