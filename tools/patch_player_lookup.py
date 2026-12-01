import pathlib

p = pathlib.Path("scripts/boss_carmesi.gd")
s = p.read_text(encoding="utf-8")
old = "func _physics_process(delta: float) -> void:\n\tanim_time += delta"
new = ("func _physics_process(delta: float) -> void:\n"
       "\tif player == null or not is_instance_valid(player):\n"
       "\t\tplayer = get_tree().get_first_node_in_group(\"player\")\n"
       "\tanim_time += delta")
if old not in s:
    print("MISS")
s = s.replace(old, new)
p.write_text(s, encoding="utf-8")
print("patched")
