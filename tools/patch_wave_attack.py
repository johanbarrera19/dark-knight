import pathlib

p = pathlib.Path("scripts/boss.gd")
s = p.read_text(encoding="utf-8")

# Preload and attack data.
s = s.replace('const ARROW_SCENE := preload("res://Scenes/Boss/BossArrow.tscn")',
              'const ARROW_SCENE := preload("res://Scenes/Boss/BossArrow.tscn")\nconst WAVE_SCENE := preload("res://Scenes/Boss/BossSwordWave.tscn")')
s = s.replace('\t"arrow": {"windup": 0.45, "active": 0.9, "recover": 0.52, "cooldown": 2.2},',
              '\t"wave": {"windup": 0.45, "active": 0.6, "recover": 0.42, "cooldown": 2.0},\n\t"arrow": {"windup": 0.45, "active": 0.9, "recover": 0.52, "cooldown": 2.2},')

# Cooldown/count dictionaries.
s = s.replace('"energy": 0.0, "ground": 0.0, "air": 0.0, "arrow": 0.0,',
              '"energy": 0.0, "ground": 0.0, "air": 0.0, "wave": 0.0, "arrow": 0.0,')
s = s.replace('"energy": 0, "ground": 0, "air": 0, "arrow": 0,',
              '"energy": 0, "ground": 0, "air": 0, "wave": 0, "arrow": 0,')

# Weights and distance tuning.
s = s.replace('\t\t"air": 1.5,\n\t\t"arrow": 1.6,', '\t\t"air": 1.5,\n\t\t"wave": 2.0,\n\t\t"arrow": 1.6,')
s = s.replace('\t\tweights["air"] += 0.5\n\t\tweights["slash_h"] -= 1.3',
              '\t\tweights["air"] += 0.5\n\t\tweights["wave"] += 0.8\n\t\tweights["slash_h"] -= 1.3')
s = s.replace('\t\tweights["air"] += 0.8\n\t\tweights["energy"] += 0.5',
              '\t\tweights["air"] += 0.8\n\t\tweights["wave"] += 0.4\n\t\tweights["energy"] += 0.5')
s = s.replace('\t\tweights["arrow"] -= 0.5', '\t\tweights["arrow"] -= 0.5\n\t\tweights["wave"] -= 0.4')

# Event list and dispatch.
s = s.replace('\t\t"air":\n\t\t\treturn [0.05, 0.3, 0.55, 0.8, 1.05, 1.3] if enraged else [0.06, 0.4, 0.74, 1.08]',
              '\t\t"air":\n\t\t\treturn [0.05, 0.3, 0.55, 0.8, 1.05, 1.3] if enraged else [0.06, 0.4, 0.74, 1.08]\n\t\t"wave":\n\t\t\treturn [0.06, 0.3] if enraged else [0.08, 0.32]')
s = s.replace('\t\t"air":\n\t\t\t_fire_air(index)\n\t\t"arrow":',
              '\t\t"air":\n\t\t\t_fire_air(index)\n\t\t"wave":\n\t\t\t_fire_wave(index)\n\t\t"arrow":')

# Spawn function before _fire_arrow.
marker = 'func _fire_arrow(index: int) -> void:'
wave_fn = '''func _fire_wave(_index: int) -> void:
\tvar spawn_x := global_position.x + facing * 26.0
\tvar floor_y := _floor_y_at(spawn_x)
\tvar wave := WAVE_SCENE.instantiate()
\twave.damage = 14.0 * projectile_damage_mult
\twave.ground_y = floor_y
\twave.speed = 330.0 + (25.0 if hp < max_hp * 0.55 else 0.0)
\twave.velocity = Vector2(facing * float(wave.speed), 0.0)
\twave.life = 1.8
\tget_parent().add_child(wave)
\twave.global_position = Vector2(spawn_x, floor_y - 24.0)
\tFX.spark(get_parent(), Vector2(spawn_x, floor_y - 24.0), Color(1.0, 0.3, 0.22), 8)
\tSfx.play("slash")
\tGameState.shake(3.0)


'''
if marker not in s:
    print("MISS arrow marker")
s = s.replace(marker, wave_fn + marker)

# Animation mapping.
s = s.replace('\t\t"energy", "ground", "air":\n\t\t\treturn "special_windup"',
              '\t\t"wave":\n\t\t\treturn "attack_normal_windup"\n\t\t"energy", "ground", "air":\n\t\t\treturn "special_windup"')
s = s.replace('\t\t"energy", "ground", "air":\n\t\t\treturn "special_cast"',
              '\t\t"wave":\n\t\t\treturn "attack_normal"\n\t\t"energy", "ground", "air":\n\t\t\treturn "special_cast"')

p.write_text(s, encoding="utf-8")
print("boss wave attack patched")

# Remove the unused timer member in the wave script.
p = pathlib.Path("scripts/boss_sword_wave.gd")
s = p.read_text(encoding="utf-8")
s = s.replace('\ttrail_timer -= delta\n\n\nvar trail_timer := 0.0\n', '')
p.write_text(s, encoding="utf-8")
print("wave script cleaned")
