from PIL import Image
import numpy as np
import os
import re
import hashlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = os.path.join(ROOT, "Assets", "enemies")

for folder in ["esqueletos new", "hombres lobo new", "zombies soldados new", "zombies new", "vampiro new", "boss_abomination"]:
    d = os.path.join(BASE, folder)
    tres = os.path.join(d, "frames.tres")
    if not os.path.exists(tres):
        continue
    txt = open(tres, encoding="utf-8").read()
    id_to_path = dict(re.findall(r'path="([^"]+)" id="([^"]+)"', txt))
    id_to_path = {v: k for k, v in id_to_path.items()}
    print("==", folder)
    for m in re.finditer(r'\{\n"frames": \[(.*?)\],\n"loop":.*?\n"name": &"(\w+)",', txt, re.S):
        frames_block, anim = m.group(1), m.group(2)
        ids = re.findall(r'ExtResource\("([^"]+)"\)', frames_block)
        hashes = []
        missing = 0
        for tid in ids:
            path = id_to_path.get(tid)
            if not path:
                missing += 1
                continue
            p = path.replace("res://", "").replace("/", os.sep)
            arr = np.array(Image.open(os.path.join(ROOT, p)).convert("RGBA"))
            hashes.append(hashlib.md5(arr.tobytes()).hexdigest())
        uniq = len(set(hashes))
        flag = "  <-- repetidos" if uniq < len(hashes) else ""
        print(f"  {anim:7s} frames={len(ids):2d} unicos={uniq:2d} missing={missing}{flag}")
