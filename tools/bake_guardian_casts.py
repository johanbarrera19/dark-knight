"""Bake the guardians' spell choreography from their original painted poses."""

from functools import lru_cache
from pathlib import Path
import math

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1] / "Assets/boses"
WIDTH, HEIGHT = 320, 182
X, Y = np.meshgrid(np.arange(WIDTH, dtype=np.float32), np.arange(HEIGHT, dtype=np.float32))

# Lead-in poses, contact poses, follow-through, recovery poses, forward drive,
# weight drop, and secondary motion. Each contact is timed by the game's attack.
CASTS = {
    "acheron": {
        "souls": ((0, 8, 9), (9,), 8, (9, 8, 0), 4, 1, 3),
        "veil": ((0, 2, 8), (8,), 5, (8, 2, 0), -3, 4, 2),
        "crossing": ((0, 5, 6, 9), (9,), 9, (9, 6, 0), 1, 2, 5),
        "requiem": ((0, 8, 6), (7,), 5, (5, 2, 0), 7, 5, 3),
        "harrow": ((0, 2, 5), (7, 9), 3, (7, 1, 0), 8, 3, 4),
        "shade": ((0, 2, 6), (7, 7), 2, (7, 8, 0), 7, 2, 4),
        "earth": ((0, 5, 6), (5,), 5, (5, 1, 0), 4, 6, 2),
        "pair": ((0, 1, 6), (7, 7), 6, (7, 2, 0), 6, 2, 3),
        "summon": ((0, 1, 8), (9,), 9, (9, 1, 0), -2, 2, 4),
    },
    "minos": {
        "chains": ((0, 8, 6), (7,), 8, (7, 8, 0), 7, 4, 4),
        "blood": ((0, 1, 9), (9,), 9, (9, 2, 0), 6, 2, 3),
        "bloodmark": ((0, 2, 8), (9,), 5, (5, 8, 0), 0, 5, 2),
        "sentence": ((0, 5, 8, 6), (9,), 9, (9, 8, 0), -1, 1, 5),
        "bloody_rain": ((0, 5, 6), (9,), 6, (6, 2, 0), 2, 3, 4),
        "fetters": ((0, 2, 8), (7, 9), 6, (8, 1, 0), 9, 3, 5),
        "verdict": ((0, 2, 5), (7, 7), 8, (7, 1, 0), 6, 3, 6),
        "rake": ((0, 8, 6), (7, 7), 6, (7, 8, 0), 5, 4, 6),
        "summon": ((0, 5, 8), (9,), 9, (9, 1, 0), -3, 3, 3),
    },
    "cerbero": {
        "embers": ((0, 8, 5), (9,), 8, (9, 8, 0), 4, 2, 3),
        "venom": ((0, 2, 8), (5,), 8, (5, 1, 0), 3, 3, 3),
        "night": ((0, 5, 8), (9,), 8, (9, 2, 0), 2, 4, 4),
        "trinity": ((0, 8, 5, 6), (6,), 9, (9, 5, 0), 1, 1, 5),
        "hellfire": ((0, 1, 5), (6,), 8, (6, 8, 0), 2, 4, 4),
        "pyre": ((0, 5, 8), (6,), 5, (5, 8, 0), 1, 5, 2),
        "wildfire": ((0, 8, 5), (7, 9), 3, (7, 2, 0), 7, 2, 4),
        "pack": ((0, 2, 5), (5,), 7, (5, 8, 0), 9, 2, 2),
        "quake": ((0, 8, 6), (5,), 5, (5, 2, 0), 3, 5, 2),
        "howl": ((0, 5, 8), (9,), 8, (9, 8, 0), 0, 2, 5),
        "fangs": ((0, 2, 5), (7, 9), 8, (9, 2, 0), 8, 3, 2),
        "three": ((0, 8, 5), (7, 9, 7), 8, (7, 8, 0), 6, 2, 3),
        "summon": ((0, 1, 5), (9,), 9, (9, 1, 0), -2, 1, 4),
    },
    "pluton": {
        "coins": ((0, 1, 8), (9,), 9, (9, 2, 0), 3, 1, 2),
        "champion": ((0, 2, 8), (8,), 8, (8, 1, 0), -3, 4, 2),
        "chains": ((0, 5, 8), (9,), 8, (9, 8, 0), 5, 3, 3),
        "gold": ((0, 8, 9), (9,), 8, (8, 5, 0), 0, 4, 3),
        "rumble": ((0, 2, 6), (7, 7), 6, (7, 5, 0), 6, 4, 3),
        "throne": ((0, 5, 6), (7,), 5, (5, 8, 0), 4, 6, 4),
        "bankrupt": ((0, 5, 8, 6), (7,), 7, (7, 5, 0), 7, 6, 5),
        "tribute": ((0, 5, 8, 9), (9,), 9, (9, 8, 0), 0, 1, 4),
        "seat": ((0, 8, 6), (7,), 5, (5, 1, 0), 3, 5, 3),
        "goldrush": ((0, 8, 5), (8, 7), 2, (7, 1, 0), 7, 4, 5),
        "judgement": ((0, 1, 6), (7, 7), 6, (7, 8, 0), 7, 4, 3),
        "avarice": ((0, 2, 6), (7, 7), 6, (7, 2, 0), 6, 4, 2),
        "summon": ((0, 2, 8), (9,), 9, (9, 1, 0), -2, 2, 4),
    },
}

# Pixel locations on the untrimmed original paintings. Cerbero's coordinates
# follow the red, green and violet jaw hinges separately.
ORIGINS = {
    "acheron": [(193, 50), (195, 57), (198, 57), (200, 67), (205, 65),
                (208, 74), (97, 43), (215, 125), (181, 56), (213, 73)],
    "minos": [(190, 93), (202, 91), (193, 91), (211, 100), (202, 100),
              (200, 117), (141, 54), (213, 105), (206, 95), (217, 68)],
    "cerbero": [((208, 79), (212, 100), (210, 122)), ((208, 80), (211, 102), (210, 123)),
                ((206, 81), (208, 102), (207, 123)), ((216, 78), (218, 98), (213, 119)),
                ((208, 76), (211, 97), (207, 118)), ((207, 95), (208, 116), (204, 135)),
                ((189, 38), (203, 59), (207, 80)), ((208, 66), (210, 87), (207, 107)),
                ((207, 80), (210, 101), (207, 122)), ((198, 74), (199, 91), (199, 112))],
    "pluton": [(167, 135), (158, 133), (168, 126), (168, 118), (177, 118),
               (152, 144), (112, 29), (210, 129), (214, 90), (229, 60)],
}


def ease(t):
    return t * t * (3 - 2 * t)


def atlas_regions(frames):
    # Pack trimmed sprites with a transparent border to prevent sampler bleed.
    atlas_width = 2048
    x = y = 2
    row_height = 0
    cells = []
    for image, origins in frames:
        left, top, right, bottom = image.getchannel("A").getbbox()
        sprite = image.crop((left, top, right, bottom))
        if x + sprite.width + 2 > atlas_width:
            x, y, row_height = 2, y + row_height + 4, 0
        cells.append((x, y, left, top, sprite, origins))
        x += sprite.width + 4
        row_height = max(row_height, sprite.height)
    height = y + row_height + 2
    assert height <= 4096
    atlas = Image.new("RGBA", (atlas_width, height))
    for x, y, _, _, sprite, _ in cells:
        atlas.paste(sprite, (x, y))
    return atlas, cells


def bake(boss, choreography):
    folder = ROOT / boss
    with Image.open(folder / "inked.png") as source:
        poses = [np.array(source.crop((i%4*WIDTH, i//4*HEIGHT,
                                       (i%4+1)*WIDTH, (i//4+1)*HEIGHT)).convert("RGBA")) for i in range(10)]
    alpha = [p[:, :, 3] for p in poses]
    guides = [np.maximum(cv2.cvtColor(p, cv2.COLOR_RGBA2GRAY), a // 2) for p, a in zip(poses, alpha)]
    optical_flow = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)
    origins = ORIGINS[boss] if boss == "cerbero" else [[p] for p in ORIGINS[boss]]

    @lru_cache(None)
    def flow(a, b):
        if a == b:
            return np.zeros((HEIGHT, WIDTH, 2), np.float32)
        field = optical_flow.calc(guides[a], guides[b], None)
        # Large pose changes are cuts between drawings. Limit the in-between
        # deformation around thin limbs, scythe edges and overlapping heads.
        return np.clip(cv2.GaussianBlur(field, (9, 9), 0), -11, 11)

    def render(keys, time, drive, dip, secondary, phase, mouth):
        left, right = keys[0], keys[-1]
        for a, b in zip(keys, keys[1:]):
            if time <= b[0]:
                left, right = a, b
                break
        t = ease(float(np.clip((time-left[0]) / max(.001, right[0]-left[0]), 0, 1)))
        pose, following, step = (left[1], right[1], t) if t < .5 else (right[1], left[1], 1-t)
        flow_x, flow_y = (flow(pose, following) * step).transpose(2, 0, 1)
        height = np.clip((151-Y)/105, 0, 1)
        breath = math.sin(math.pi*time)
        # Knees and planted feet move least. The upper body drives the attack
        # while the trailing cloth or tail settles a beat behind it.
        lean = drive * breath * (-.40 if phase == "windup" else 1.0 if phase == "active" else .28)
        weight = dip * breath * (1.0 if phase == "windup" else .55)
        lag = secondary * math.sin(2*math.pi*time - .45) * breath
        cloth = np.exp(-((X-119)/29)**2 - ((Y-114)/27)**2) * np.clip((151-Y)/23, 0, 1)
        dx = flow_x + lean * height + cloth * lag
        dy = flow_y + weight * height - cloth * lag * .48
        if boss == "cerbero":
            for head, (mx, my) in enumerate(origins[pose]):
                # The lower snout pulls down while the brow and neighboring
                # jaws stay in place. Offset the three beats in a shared roar.
                effort = (1.0 if head in mouth else .32) * max(0, math.sin(math.pi*time + head*.3))
                snout = np.exp(-((X-mx+4)/13)**2 - ((Y-my-3)/5)**2)
                dx += snout * (2.5 * effort if phase == "active" else .7 * effort)
                dy += snout * (3.4 * effort if phase == "active" else -1.5 * effort)
        src_x, src_y = X-dx, Y-dy
        pixels = cv2.remap(poses[pose], src_x, src_y, cv2.INTER_NEAREST)
        emitters = []
        for ax, ay in origins[pose]:
            # Invert the sampling warp at the emitter, using the same texture
            # coordinates as the sprite rather than a fixed world offset.
            x, y = ax, ay
            for _ in range(3):
                i, j = round(x), round(y)
                x, y = ax + float(dx[j, i]), ay + float(dy[j, i])
            emitters.append((x - WIDTH/2, y - HEIGHT/2))
        return Image.fromarray(pixels), emitters

    baked = []
    animations = []
    contact_table = []

    for key, (lead, contacts, follow, settle, drive, dip, secondary) in choreography.items():
        elaborate = key in ("crossing", "sentence", "trinity", "bankrupt", "tribute", "three")
        wind_count, active_count, recover_count = (10, 12, 8) if elaborate else (8, 10, 6)
        indices = {1: (2,), 2: (2, 7), 3: (1, 5, 9)}[len(contacts)]
        contact_table.append(f'"{key}": PackedInt32Array({", ".join(map(str, indices))})')
        charge = [(i/(len(lead)-1), pose) for i, pose in enumerate(lead)]
        active = [(0, lead[-1])]
        for i, (point, pose) in enumerate(zip(indices, contacts)):
            if i:
                between = (indices[i-1] + point) // 2
                active.append((between/(active_count-1), follow))
            active.append((point/(active_count-1), pose))
        if key == "pack":
            active.append((.55, follow))
        active.append((1, settle[0]))
        recovery = [(i/(len(settle)-1), pose) for i, pose in enumerate(settle)]
        mouth = {"venom": (1,), "night": (2,), "trinity": (0, 1, 2),
                 "wildfire": (0, 1), "three": (0, 1, 2)}.get(key, (0,))
        for phase, keys, count in (("windup", charge, wind_count), ("active", active, active_count),
                                   ("recover", recovery, recover_count)):
            first = len(baked)
            baked.extend(render(keys, i/(count-1), drive, dip, secondary, phase, mouth) for i in range(count))
            frames = ', '.join(f'{{"duration": 1.0, "texture": SubResource("cast_{i}")}}'
                               for i in range(first, len(baked)))
            animations.append(f'{{"frames": [{frames}], "loop": false, "name": &"{key}_{phase}", "speed": 24.0}}')

    atlas, cells = atlas_regions(baked)
    atlas.save(folder / "casts.png", optimize=True)
    blocks = []
    for i, (x, y, left, top, sprite, emitters) in enumerate(cells):
        points = ", ".join(f"{ax:.2f}, {ay:.2f}" for ax, ay in emitters)
        blocks.append(f'[sub_resource type="AtlasTexture" id="cast_{i}"]\n'
                      f'atlas = ExtResource("casts")\nregion = Rect2({x}, {y}, {sprite.width}, {sprite.height})\n'
                      f'margin = Rect2({left}, {top}, {WIDTH-sprite.width}, {HEIGHT-sprite.height})\n'
                      f'filter_clip = true\nmetadata/emission = PackedVector2Array({points})\n')
    (folder / "casts.tres").write_text(
        '[gd_resource type="SpriteFrames" format=3]\n\n'
        f'[ext_resource type="Texture2D" path="res://Assets/boses/{boss}/casts.png" id="casts"]\n\n'
        + "\n".join(blocks) + "\n[resource]\nanimations = [\n"
        + ",\n".join(animations) + "\n]\nmetadata/contact = {" + ", ".join(contact_table) + "}\n",
        encoding="utf-8",
    )
    print(boss, len(choreography), len(cells), atlas.size)


def bake_releases():
    # One 16-frame burst per element. The emission point is fixed at (64, 48)
    # and the filaments, smoke and embers travel forward from that point.
    x, y = np.meshgrid(np.linspace(-1, 1, 128), np.linspace(-.75, .75, 96))
    palette = ((128, 85, 210), (206, 38, 73), (244, 84, 24),
               (127, 176, 41), (121, 60, 209), (239, 166, 47))
    atlas = Image.new("RGBA", (16*128, len(palette)*96))
    for row, color in enumerate(palette):
        rng = np.random.default_rng(81 + row)
        directions = rng.uniform(-1.8, 1.8, 34)
        speeds = rng.uniform(.24, .94, len(directions))
        for i in range(16):
            t = i / 15
            distance = np.hypot(x, y)
            angle = np.arctan2(y, x)
            strength = (1-t)**1.5
            width = .045 + t*.10
            flicker = .025 * np.sin(x*23 + y*20 - t*15)
            if row == 0:  # Twin spectral wisps
                filament = abs(abs(y) - (.09 + .12*np.sin(4*x-11*t)**2) + flicker)
            elif row == 1:  # Crimson-linked energy
                filament = abs(np.hypot(np.sin(18*x-9*t)*.83, y*7)-.85)*.19
            elif row == 2:  # Flames
                filament = abs(y - .11*np.sin(13*x-13*t) + flicker)
            elif row == 3:  # Venom bubbles
                filament = abs(np.hypot(np.sin(16*x-8*t), y*4)-.68)*.19
            elif row == 4:  # Dark lightning
                filament = abs(y + .14*np.arcsin(np.sin(12*x-t*7)) + flicker)
            else:  # Hammer-shaped concentric shock rings
                filament = abs(distance-(.10+.72*t)+.032*np.cos(angle*8))
            movement = np.exp(-((x-(.18+t*.30))/(.31+t*.19))**2)
            strands = np.exp(-filament / width * 1.6) * movement * strength
            ring = np.exp(-abs(distance-(.07+t*.78))*59) * strength * (1+.35*np.cos(angle*9-t*13))
            hot = np.exp(-distance*15) * (1-t)**4
            smoke = np.exp(-abs(y-flicker)*5) * movement * (.60+.40*np.sin(19*x+25*y-t*9)**2)
            smoke *= .25 * math.sin(math.pi*t)
            particles = np.zeros_like(x)
            for direction, speed in zip(directions, speeds):
                px = (t+.025)*speed*math.cos(direction)
                py = (t+.025)*speed*math.sin(direction) - t*t*.12
                particles = np.maximum(particles, np.exp(-np.hypot(x-px, y-py)*122)*strength)
            fire = np.clip(strands + hot + .85*particles, 0, 1)
            intensity = np.clip(fire + .63*ring + smoke, 0, 1) * np.clip((.96-distance)*12, 0, 1)
            rgb = np.array(color) * (1.0-.55*smoke[..., None])
            rgb += (255-rgb) * np.clip(hot + fire*.66 + ring*.25, 0, 1)[..., None]
            frame = Image.fromarray(np.dstack((rgb, intensity*255)).astype(np.uint8))
            atlas.paste(frame, (i*128, row*96))
    atlas.save(ROOT / "cast_releases.png", optimize=True)


if __name__ == "__main__":
    cv2.setNumThreads(2)
    for guardian, moves in CASTS.items():
        bake(guardian, moves)
    bake_releases()
