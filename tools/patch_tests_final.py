import pathlib

p = pathlib.Path("scripts/test_boss_system.gd")
s = p.read_text(encoding="utf-8")

old_up = "\tplayer.facing = 1\n\tboss.facing = -1\n\thp_before = GameState.health\n\tboss._do_sword_hit(\"slash_up\")"
new_up = "\tplayer.facing = 1\n\tboss.facing = -1\n\tawait get_tree().physics_frame\n\thp_before = GameState.health\n\tboss._do_sword_hit(\"slash_up\")"
if old_up not in s:
    print("MISS up")
s = s.replace(old_up, new_up)

old_dodge = '''\tplayer.facing = 1
\tboss.facing = -1
\thp_before = GameState.health
\tprint("DODGE before hp=%.0f player=%s boss=%s hazards=%d" % [
\t\thp_before, str(player.global_position), str(boss.global_position),
\t\tget_tree().get_nodes_in_group("boss_hazards").size()])
\tboss._do_sword_hit("slash_h")
\tawait get_tree().create_timer(0.2).timeout
\tprint("DODGE after hp=%.0f player=%s hazards=%d" % [
\t\tGameState.health, str(player.global_position),
\t\tget_tree().get_nodes_in_group("boss_hazards").size()])'''
new_dodge = '''\tplayer.facing = 1
\tboss.facing = -1
\tawait get_tree().physics_frame
\thp_before = GameState.health
\tboss._do_sword_hit("slash_h")
\tawait get_tree().create_timer(0.2).timeout'''
if old_dodge not in s:
    print("MISS dodge")
s = s.replace(old_dodge, new_dodge)
p.write_text(s, encoding="utf-8")

p = pathlib.Path("scripts/boss.gd")
s = p.read_text(encoding="utf-8")
old = '''\tvar hits := get_world_2d().direct_space_state.intersect_shape(params, 4)
\tprint("SWORD kind=%s center=%s facing=%d player=%s hits=%d" % [
\t\tkind, str(center), facing, str(player.global_position) if player != null else "null", hits.size()])
\tvar hit_player := false'''
new = '''\tvar hits := get_world_2d().direct_space_state.intersect_shape(params, 4)
\tvar hit_player := false'''
if old not in s:
    print("MISS sword print")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("patched")
