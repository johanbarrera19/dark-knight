"""Rewrite the baked enemy nodes in the three level scenes.

Only enemy-related resources, enemy type ids and stale tongue/frame references
are touched. Geometry, positions, hitboxes and boss nodes stay untouched.
"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LEVELS = {
    "Level1.tscn": [0, 2, 1, 3, 4, 0, 2],
    "Level2.tscn": [2, 1, 4, 0, 3, 1, 2],
    "Level3.tscn": [3, 1, 0, 4, 2, 3, 0],
}


def split_blocks(lines):
    blocks = []
    cur = []
    for line in lines:
        if line.startswith("[node "):
            if cur:
                blocks.append(cur)
            cur = [line]
        else:
            cur.append(line)
    if cur:
        blocks.append(cur)
    return blocks


for fname, types in LEVELS.items():
    path = os.path.join(ROOT, "Scenes", "Levels", fname)
    text = open(path, encoding="utf-8").read()
    lines = text.splitlines(keepends=True)

    # remove old enemy frame/tongue ext_resources, keep the boss resource
    lines = [
        ln for ln in lines
        if not (
            ln.startswith("[ext_resource")
            and 'path="res://Assets/enemies/' in ln
            and "boss_abomination" not in ln
        )
    ]

    blocks = split_blocks(lines)
    out = []
    enemy_i = 0
    changed = 0
    for block in blocks:
        header = block[0]
        if header.startswith("[node ") and 'parent="Entities"' in header and 'name="Enemy' in header:
            assigned = types[enemy_i] if enemy_i < len(types) else 0
            enemy_i += 1
            props = block[1:]
            # replace or add enemy_type just after the script line
            new_props = []
            inserted = False
            for ln in props:
                if ln.startswith("enemy_type = "):
                    new_props.append(f"enemy_type = {assigned}\n")
                    inserted = True
                    changed += 1
                else:
                    new_props.append(ln)
                    if ln.startswith("script = ExtResource(") and not inserted:
                        new_props.append(f"enemy_type = {assigned}\n")
                        inserted = True
                        changed += 1
            block = [header] + new_props
        elif header.startswith("[node ") and 'parent="Entities/Enemy' in header:
            if 'name="Tongue"' in header:
                changed += 1
                continue  # drop the stale tongue sprite entirely
            if 'name="Sprite"' in header:
                block = [header] + [
                    ln for ln in block[1:] if not ln.startswith("sprite_frames = ")
                ]
                changed += 1
        out.append(block)

    lines = [ln for block in out for ln in block]
    # recalculate load_steps
    res_count = sum(1 for ln in lines if ln.startswith("[ext_resource") or ln.startswith("[sub_resource"))
    for i, ln in enumerate(lines):
        if ln.startswith("[gd_scene"):
            lines[i] = re.sub(r"load_steps=\d+", f"load_steps={res_count + 1}", ln)
            break
    open(path, "w", encoding="utf-8").write("".join(lines))
    print(f"{fname}: {enemy_i} enemies, {changed} edits, load_steps={res_count + 1}")
