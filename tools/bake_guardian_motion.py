"""Bake directional in-betweens from the original painted key poses, offline."""
import json
import re
from pathlib import Path
import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
W, H = 320, 182
Y, X = np.mgrid[:H, :W].astype(np.float32)
for boss in ("acheron", "minos", "cerbero", "pluton"):
    folder = ROOT / "Assets/boses" / boss
    resource = folder / "frames.tres"
    original = resource.read_text(encoding="utf-8")
    sheet = np.array(Image.open(folder / "inked.png").convert("RGBA"))
    poses = [sheet[y:y+H, x:x+W].copy() for y in range(0, sheet.shape[0], H) for x in range(0, sheet.shape[1], W)]
    guides = [np.maximum(cv2.cvtColor(p, cv2.COLOR_RGBA2GRAY), p[:,:,3]//3) for p in poses]
    flows, cells, indices = {}, [], {}
    def flow(a,b):
        if (a,b) not in flows:
            flows[a,b] = cv2.calcOpticalFlowFarneback(guides[a], guides[b], None, .5, 4, 23, 5, 7, 1.5, 0)
        return flows[a,b]
    def frame(a,b,k):
        key = (a,b,k)
        if key not in indices:
            d = flow(a,b) * (k/4)
            pixels = cv2.remap(poses[a], X-d[:,:,0], Y-d[:,:,1], cv2.INTER_NEAREST)
            indices[key] = len(cells)
            cells.append(Image.fromarray(pixels))
        return indices[key]
    prefix, body = original.split("animations = ", 1)
    prefix = re.sub(r'^\[ext_resource[^\n]+id="baked"\]\s*', '', prefix, flags=re.M)
    prefix = prefix.split('[sub_resource type="AtlasTexture" id="between_')[0].split('[resource]')[0]
    clips = json.loads(re.sub(r'SubResource\("([^"]+)"\)',r'"\1"',body).replace('&"', '"'))
    for clip in clips:
        keys = []
        for item in clip["frames"]:
            if item["texture"].startswith("pose_"):
                keys.append(item.copy())
            else:
                keys[-1]["duration"] += item["duration"]
        clip["frames"] = keys
    keyed = {clip["name"]: clip for clip in clips}
    phase_poses = {
        "acheron": [0, 2, 6, 9, 1],
        "minos": [1, 8, 6, 9, 2],
        "cerbero": [2, 5, 7, 9, 0],
        "pluton": [0, 8, 6, 7, 2],
    }
    keyed["phase"]["frames"] = [dict(texture=f"pose_{p}", duration=d)
        for p, d in zip(phase_poses[boss], [1, 1, 2, 2, 1])]
    keyed["jump"]["frames"] = [dict(texture=f"pose_{p}", duration=d)
        for p, d in zip([2, 5, 3, 4], [1, 1, 2, 2])]
    for name, parent, speed in [("fall","jump",10), ("turn","brace",16)]:
        if name not in keyed:
            frames = list(reversed(keyed[parent]["frames"]))
            clips.append(dict(name=name,frames=frames,loop=False,speed=speed))
    for clip in clips:
        keys = clip["frames"]
        sequence = []
        for i,f in enumerate(keys):
            nxt = keys[(i+1)%len(keys)] if i+1 < len(keys) or clip["loop"] else f
            a,b = [int(v["texture"].split("_")[1]) for v in (f,nxt)]
            if a == b:
                sequence.append(f)
                continue
            for label in [f["texture"], "between_%d"%frame(a,b,1), "between_%d"%frame(a,b,2), "between_%d"%frame(b,a,1)]:
                sequence.append(dict(texture=label,duration=f["duration"]/4))
        clip["frames"] = sequence
    if not cells:
        continue
    cols = 12
    atlas = Image.new("RGBA",(cols*W, ((len(cells)+cols-1)//cols)*H))
    blocks = []
    for i,cell in enumerate(cells):
        x,y = i%cols*W, i//cols*H
        atlas.paste(cell,(x,y))
        blocks.append(f'[sub_resource type="AtlasTexture" id="between_{i}"]\natlas = ExtResource("baked")\nregion = Rect2({x}, {y}, {W}, {H})\nfilter_clip = true\n')
    atlas.save(folder/"motion_baked.png")
    prefix = prefix.replace("[sub_resource", f'[ext_resource type="Texture2D" path="res://Assets/boses/{boss}/motion_baked.png" id="baked"]\n\n[sub_resource',1)
    body = json.dumps(clips)
    body = re.sub(r'"texture": "([^"]+)"', r'"texture": SubResource("\1")', body)
    resource.write_text(prefix+"\n".join(blocks)+"\n[resource]\nanimations = "+body+"\n",encoding="utf-8")
    print(boss,len(cells))
