import pathlib

p = pathlib.Path("scripts/boss_carmesi.gd")
s = p.read_text(encoding="utf-8")
start = s.find("\tglow = AnimatedSprite2D.new()")
end = s.find("\tbody = get_node_or_null(\"Body\")", start)
if start != -1 and end != -1:
    s = s[:start] + s[end:]
    print("glow removed")
else:
    print("MISS glow")
s = s.replace("light.energy = 1.0", "light.energy = 0.9")
s = s.replace("var base := 1.15", "var base := 1.2")
p.write_text(s, encoding="utf-8")
print("patched")
