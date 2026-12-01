"""One-off safe UTF-8 patch for boss.gd (scale, exports, tunables)."""
import pathlib

p = pathlib.Path("scripts/boss.gd")
s = p.read_text(encoding="utf-8")

repl = {
    "GameState.show_boss(BOSS_NAME, MAX_HP)": "GameState.show_boss(BOSS_NAME, max_hp)",
    "GameState.update_boss(hp, MAX_HP)": "GameState.update_boss(hp, max_hp)",
    "MAX_HP * 0.55": "max_hp * 0.55",
    "ground_y = global_position.y\n\tplayer = get_tree()": "ground_y = global_position.y\n\thp = max_hp\n\tplayer = get_tree()",
    # Smaller, player-scale hitboxes and hand positions.
    "return global_position + Vector2(facing * 50.0, -126.0)": "return global_position + Vector2(facing * 30.0, -72.0)",
    "center = global_position + Vector2(facing * 52.0, -158.0)\n\t\t\tsize = Vector2(100.0, 118.0)": "center = global_position + Vector2(facing * 32.0, -92.0)\n\t\t\tsize = Vector2(62.0, 74.0)",
    "center = global_position + Vector2(facing * 62.0, -82.0)\n\t\t\tsize = Vector2(128.0, 96.0)": "center = global_position + Vector2(facing * 38.0, -48.0)\n\t\t\tsize = Vector2(78.0, 58.0)",
    "center = global_position + Vector2(facing * 82.0, -92.0)\n\t\t\tsize = Vector2(128.0, 84.0)": "center = global_position + Vector2(facing * 50.0, -54.0)\n\t\t\tsize = Vector2(80.0, 52.0)",
    "_damage_player(24.0, center, 340.0)": "_damage_player(slash_damage, center, 300.0)",
    "slash.scale = Vector2(0.72 * flip, 0.72)": "slash.scale = Vector2(0.45 * flip, 0.45)",
    "velocity = Vector2(leap_speed, -760.0)": "velocity = Vector2(leap_speed, -620.0)",
    "var spawn_x := global_position.x + facing * 50.0": "var spawn_x := global_position.x + facing * 30.0",
    "floor_y - 340.0": "floor_y - 240.0",
    "_damage_player(CONTACT_DAMAGE, global_position, facing * 240.0)": "_damage_player(contact_damage, global_position, facing * 220.0)",
    "ball.damage = 24.0 if big else 14.0": "ball.damage = (24.0 if big else 14.0) * projectile_damage_mult",
    "blade.damage = 16.0": "blade.damage = 16.0 * projectile_damage_mult",
    "blade.damage = 18.0": "blade.damage = 18.0 * projectile_damage_mult",
    "arrow.damage = 18.0": "arrow.damage = 18.0 * projectile_damage_mult",
    # Visual helpers scaled to the protagonist.
    "shadow.scale = Vector2(2.6, 1.6)": "shadow.scale = Vector2(1.5, 1.0)",
    "light.position = Vector2(0.0, -130.0)": "light.position = Vector2(0.0, -72.0)",
    "light.texture_scale = 2.0": "light.texture_scale = 1.3",
    "hand_light.position = Vector2(0.0, -125.0)": "hand_light.position = Vector2(0.0, -72.0)",
    "hand_light.texture_scale = 0.9": "hand_light.texture_scale = 0.55",
    "shadow.scale = Vector2(2.6 * (1.0 - shrink * 0.4), 1.6 * (1.0 - shrink * 0.5))": "shadow.scale = Vector2(1.5 * (1.0 - shrink * 0.4), 1.0 * (1.0 - shrink * 0.5))",
    "light.position = Vector2(facing * 10.0, -130.0 + bob * 0.3)": "light.position = Vector2(facing * 8.0, -72.0 + bob * 0.3)",
    "hand_light.position = Vector2(facing * 50.0, -126.0 + bob * 0.5)": "hand_light.position = Vector2(facing * 30.0, -72.0 + bob * 0.5)",
}

for a, b in repl.items():
    if a not in s:
        print("MISS:", a[:70])
    s = s.replace(a, b)

p.write_text(s, encoding="utf-8")
print("patched")
