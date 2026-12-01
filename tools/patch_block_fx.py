import pathlib

p = pathlib.Path("scripts/boss.gd")
s = p.read_text(encoding="utf-8")
old = '''\tif player.get("state") == "block":
\t\tvar dir := signf(player.global_position.x - from_pos.x)
\t\tprint("DBG blockcheck dir=%d facing=%s -> %s" % [
\t\t\tint(dir), str(player.get("facing")), str(dir == -int(player.get("facing")))])
\t\tif dir == -int(player.get("facing")):
\t\t\tplayer.take_damage(0.0, from_pos, 0.0)
\t\t\tFX.guard(get_parent(), player.global_position + Vector2(0.0, -44.0), -dir)
\t\t\tFX.hit_spark(get_parent(), player.global_position + Vector2(-dir * 16.0, -46.0), Color(0.75, 0.85, 1.0))
\t\t\tSfx.play("block")
\t\t\tGameState.shake(2.5)
\t\t\treturn'''
new = '''\tif player.get("state") == "block":
\t\tvar dir := signf(player.global_position.x - from_pos.x)
\t\tif dir == -int(player.get("facing")):
\t\t\t# El propio protagonista reproduce bloqueo, sonido y arco de guardia.
\t\t\tplayer.take_damage(0.0, from_pos, 0.0)
\t\t\tGameState.shake(2.5)
\t\t\treturn'''
if old not in s:
    print("MISS block helper")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("patched")
