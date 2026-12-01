import pathlib

p = pathlib.Path("scripts/boss_caballero.gd")
s = p.read_text(encoding="utf-8")
s = s.replace("\tsword.z_index = -1", "\tsword.z_index = 1")
p.write_text(s, encoding="utf-8")

p = pathlib.Path("scripts/test_boss_system.gd")
s = p.read_text(encoding="utf-8")
marker = "\tawait _test_fireball()\n"
add = '''	await _test_fireball()
	await _test_chain()
	await _test_hurt_pose()
'''
if marker in s:
    s = s.replace(marker, add)
else:
    print("MISS test marker")

s = s.replace('''func _reset_player(inv: float) -> void:''', '''func _test_chain() -> void:
	_reset_player(999.0)
	player.global_position = boss.global_position + Vector2(-50.0, 0.0)
	boss.global_position = Vector2(boss.global_position.x, boss.spawn_position.y)
	boss.velocity = Vector2.ZERO
	boss.state = "chase"
	boss.attack_id = ""
	boss.attacks_left = 0
	boss.attack_cd = 0.0
	boss.combo_cd = 0.0
	boss.facing = -1
	var before: int = boss.attack_serial
	await get_tree().create_timer(2.4).timeout
	_check(boss.attack_serial - before >= 4, "encadena cuatro espadazos seguidos")


func _test_hurt_pose() -> void:
	boss.invuln = 0.0
	boss.hp = boss.max_hp
	boss.state = "chase"
	boss.take_damage(15.0, boss.global_position + Vector2(-20.0, 0.0), 0.0)
	await get_tree().create_timer(0.08).timeout
	_check(String(boss.sprite.animation) == "idle", "al recibir daño mantiene la postura normal")
	_check(boss.sprite.scale.is_equal_approx(Vector2(0.55, 0.55)), "el jefe no se encoge al recibir daño")


func _reset_player(inv: float) -> void:''')
p.write_text(s, encoding="utf-8")
print("patched")
