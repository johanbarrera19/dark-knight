import pathlib

p = pathlib.Path("scripts/test_boss_system.gd")
s = p.read_text(encoding="utf-8")
old = '''	await get_tree().physics_frame
	boss.set_physics_process(false)
	var boss_hp: float = boss.hp
	player._begin_attack(false)'''
new = '''	await get_tree().physics_frame
	boss.set_physics_process(false)
	print("DBG melee p=%s state=%s facing=%d area_pos=%s area_mon=%s boss=%s layer=%d shape_off=%s hp=%.0f" % [
		str(player.global_position), str(player.state), int(player.facing),
		str(player.attack_area.position), str(player.attack_area.monitoring),
		str(boss.global_position), int(boss.collision_layer), str(boss.body_shape.disabled), boss.hp])
	var boss_hp: float = boss.hp
	player._begin_attack(false)
	print("DBG begin state=%s area_pos=%s area_mon=%s phase=%s" % [
		str(player.state), str(player.attack_area.position), str(player.attack_area.monitoring), str(player.attack_phase)])'''
if old not in s:
    print("MISS")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("ok")
