import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

for f in [
    "Scenes/Enemies/Enemy.tscn",
    "Scenes/Enemies/Esqueleto.tscn",
    "Scenes/Enemies/HombreLobo.tscn",
    "Scenes/Enemies/ZombieSoldado.tscn",
]:
    p = os.path.join(ROOT, f)
    t = open(p, encoding="utf-8").read()
    t = t.replace('animation = &"idle"\n', "")
    t = t.replace('autoplay = "idle"\n', "")
    open(p, "w", encoding="utf-8").write(t)
    print("cleaned", f)

for f in ["Level1.tscn", "Level2.tscn", "Level3.tscn"]:
    p = os.path.join(ROOT, "Scenes", "Levels", f)
    lines = open(p, encoding="utf-8").read().splitlines(keepends=True)
    out = []
    in_enemy_sprite = False
    for ln in lines:
        if ln.startswith("[node "):
            in_enemy_sprite = (
                'parent="Entities/Enemy' in ln
                and 'name="Sprite"' in ln
            )
        if in_enemy_sprite and (ln.startswith("animation = ") or ln.startswith("autoplay = ")):
            continue
        out.append(ln)
    open(p, "w", encoding="utf-8").write("".join(out))
    print("cleaned", f)
