import pathlib

# 1) More frames for the strong/upward slash.
p = pathlib.Path("tools/build_boss_final.py")
s = p.read_text(encoding="utf-8")
s = s.replace('("attack_up", 9.0, False, [("attack_strong", 2)]),',
              '("attack_up", 8.0, False, [("attack_strong", 1), ("attack_strong", 2)]),')
p.write_text(s, encoding="utf-8")

# 2) The baked sword arc is already part of the attack frames; don't overlay
#    a second huge slash.  Spawn an impact burst only on contact.
p = pathlib.Path("scripts/boss.gd")
s = p.read_text(encoding="utf-8")
old = '''\t_spawn_sword_fx(center, rot, kind)
\tSfx.play("slash")
\tif hit_player:
\t\tGameState.shake(7.0)
\t\tGameState.hitstop(0.03)
\telse:
\t\tGameState.shake(3.0)'''
new = '''\tSfx.play("slash")
\tif hit_player:
\t\t# Impacto real: el arco ya viene dibujado en la animación; aquí se
\t\t# añade el estallido de EFECTOS.png en el punto de contacto.
\t\tvar burst := BURST_SCENE.instantiate()
\t\tburst.scale_mult = 0.3
\t\tget_parent().add_child(burst)
\t\tburst.global_position = center
\t\tFX.spark(get_parent(), center, Color(1.0, 0.4, 0.28), 12)
\t\tGameState.shake(7.0)
\t\tGameState.hitstop(0.03)
\telse:
\t\tGameState.shake(3.0)'''
if old not in s:
    print("MISS sword fx")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("patched")
