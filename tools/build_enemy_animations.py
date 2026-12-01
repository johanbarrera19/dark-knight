"""Final animation builder for the three new enemies.

Reads the concept sheets, segments every pose, synthesizes the animations that
are missing from the sketches, writes transparent PNG frames + SpriteFrames
resources, and builds a compatibility SpriteFrames set for the legacy boss.
"""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
import os
import sys
import json

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_new_enemy_assets import (
    SPECS, CANVAS_W, CANVAS_H, FLOOR, CENTER,
    segment_row, make_frames, place, contact,
)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_ROOT = os.path.join(ROOT, "Assets", "enemies")
DEBUG = os.path.join(ROOT, "tools", "sheet_analysis")

ENEMIES = {
    "skeleton": {
        "folder": "esqueletos new",
        "sheet": "ESQUELETOS.png",
        "mode": "alpha",
        "rows": SPECS["skeleton"]["rows"],
        "fit_scale": None,
    },
    "werewolf": {
        "folder": "hombres lobo new",
        "sheet": "HOMBRES_LOBO.png",
        "mode": "key",
        "rows": SPECS["werewolf"]["rows"],
        "fit_scale": None,
    },
    "soldier": {
        "folder": "zombies soldados new",
        "sheet": "ZOMBIES_SOLDADOS.png",
        "mode": "key",
        "rows": SPECS["soldier"]["rows"],
        "fit_scale": None,
    },
}

FPS = {
    "idle": (6.0, True),
    "walk": (9.0, True),
    "run": (12.0, True),
    "jump": (9.0, False),
    "attack": (12.0, False),
    "hurt": (12.0, False),
    "death": (10.0, False),
    "defend": (7.0, True),
}

ANIM_ORDER = ["idle", "walk", "run", "jump", "attack", "hurt", "death", "defend"]


# ---------------------------------------------------------------- deformations
def warp(fr, dx=0.0, dy=0.0, angle=0.0, sx=1.0, sy=1.0, pivot=None):
    """Rotate/scale/shift a 320x256 RGBA frame around the foot pivot."""
    px, py = pivot if pivot is not None else (CENTER, FLOOR)
    rad = np.radians(angle)
    ca, sa = np.cos(rad), np.sin(rad)
    A = ca / sx
    B = sa / sx
    C = -A * (px + dx) - B * (py + dy) + px
    D = -sa / sy
    E = ca / sy
    F = sa / sy * (px + dx) - ca / sy * (py + dy) + py
    im = Image.fromarray(fr, "RGBA")
    out = im.transform(im.size, Image.AFFINE, (A, B, C, D, E, F), resample=Image.BICUBIC)
    a = np.array(out)
    a[a[:, :, 3] < 6] = 0
    return a


def flash(fr, amount=0.45, color=(255, 120, 120)):
    out = fr.astype(np.float32)
    m = out[:, :, 3] > 10
    for c in range(3):
        out[m, c] = np.clip(out[m, c] * (1.0 + amount * 0.7) + color[c] * amount * 0.55, 0, 255)
    return out.astype(np.uint8)


def darken(fr, amount=0.2):
    out = fr.astype(np.float32)
    m = out[:, :, 3] > 10
    out[m, :3] *= (1.0 - amount)
    return np.clip(out, 0, 255).astype(np.uint8)


def shift(fr, dx=0, dy=0):
    return warp(fr, dx=dx, dy=dy)


# ---------------------------------------------------------------- source frames
def load_source(spec):
    im = Image.open(os.path.join(ROOT, "Assets", "enemigos_nuevos", spec["sheet"])).convert("RGBA")
    raw = {}
    for row_name, (y0, y1) in spec["rows"].items():
        band = im.crop((0, y0, im.width, y1))
        a, bodies, meta = segment_row(band, spec["mode"], row_name)
        frames = make_frames(band, bodies, spec["mode"])
        raw[row_name] = frames

    # uniform fit scale based on the un-synthesized poses
    max_h = 1
    max_left = 1
    max_right = 1
    for frames in raw.values():
        for crop, info, bb, body_bb in frames:
            alpha = crop[:, :, 3]
            ys, xs = np.where(alpha > 8)
            low = ys.max() - max(1, int((ys.max() - ys.min() + 1) * 0.22))
            foot_xs = xs[ys >= low]
            cx = float(foot_xs.mean()) if len(foot_xs) else (xs.min() + xs.max()) / 2.0
            max_left = max(max_left, cx)
            max_right = max(max_right, crop.shape[1] - cx)
            max_h = max(max_h, crop.shape[0])
    fit = min(1.0, 150.0 / max_left, 150.0 / max_right, 214.0 / max_h) * 0.96

    placed = {}
    for row_name, frames in raw.items():
        floor_abs = max(body_bb[1] + body_bb[3] for _, _, _, body_bb in frames)
        placed[row_name] = [
            place(crop, info, floor_abs, fit)[0] for crop, info, _, _ in frames
        ]
    meta = {
        "fit": round(fit, 4), "max_h": max_h,
        "max_left": round(max_left, 2), "max_right": round(max_right, 2),
    }
    return placed, meta


# ---------------------------------------------------------------- animations
def skeleton_animations(src):
    run = src["run"]
    idle = src["idle"]
    defend = src["defend"]
    return {
        "idle": idle,
        "walk": [warp(f, dx=2, angle=-7.0, sy=0.985) for f in run[0:5]],
        "run": run[0:5],
        "jump": [
            warp(idle[0], dy=6, sx=1.03, sy=0.93),
            warp(run[4], dy=-2, angle=4.0),
            warp(run[5], dy=-10, angle=6.0),
            warp(run[6], dy=-16, angle=6.0),
            warp(run[7], dy=-6, angle=3.0),
        ],
        "attack": src["attack"],
        "hurt": [
            flash(warp(defend[0], dx=-4, angle=-6.0, sy=0.98), 0.55),
            flash(warp(defend[1], dx=-8, angle=-9.0, sy=0.96), 0.30),
            warp(defend[2], dx=-5, angle=-7.0),
            warp(defend[3], dx=-2, angle=-3.0),
            idle[0],
        ],
        "death": src["death"],
        "defend": defend,
    }


def werewolf_animations(src):
    run = src["run"]
    attack = src["attack"]
    hurt = src["hurt"]
    return {
        "idle": src["idle"],
        "walk": src["walk"],
        "run": run,
        "jump": [
            warp(run[0], dy=6, sx=1.04, sy=0.92),
            warp(run[1], dy=-4, angle=3.0),
            warp(run[2], dy=-14, angle=5.0),
            warp(run[4], dy=-18, angle=5.0),
            warp(run[5], dy=-8, angle=2.0),
            warp(run[6], dy=2),
        ],
        "attack": attack,
        "hurt": hurt,
        "death": src["death"],
        "defend": [
            warp(attack[0], dy=3, angle=-2.0),
            warp(attack[0], dy=7, angle=-7.0, sx=1.03, sy=0.93),
            warp(hurt[0], dy=3, angle=-5.0, sx=1.02, sy=0.96),
            warp(attack[0], dy=4, angle=-3.0),
        ],
    }


def soldier_animations(src):
    run = src["run"]
    attack = src["attack"]
    hurt = src["hurt"]
    death = src["death1"][0:8] + src["death2"][4:7]
    return {
        "idle": src["idle"],
        "walk": src["walk"],
        "run": run,
        "jump": [
            warp(run[0], dy=7, sx=1.04, sy=0.92),
            warp(run[1], dy=-3, angle=3.0),
            warp(run[3], dy=-12, angle=4.0),
            warp(run[5], dy=-16, angle=4.0),
            warp(run[6], dy=-7, angle=2.0),
            warp(run[7], dy=3),
        ],
        "attack": attack,
        "hurt": hurt,
        "death": death,
        "defend": [
            warp(attack[0], dy=3, angle=-2.0, sx=1.01, sy=0.97),
            warp(attack[1], dy=5, angle=-4.0, sx=1.02, sy=0.95),
            warp(attack[2], dy=4, angle=-3.0),
            warp(hurt[0], dy=2, angle=-4.0),
        ],
    }


# ---------------------------------------------------------------- writing
def write_frames_tres(res_dir, rel_folder, animations, fps_override=None):
    fps_table = dict(FPS)
    if fps_override:
        fps_table.update(fps_override)
    manifest = []
    for anim in ANIM_ORDER:
        for i, fr in enumerate(animations[anim]):
            name = f"{anim}_{i}.png"
            Image.fromarray(fr, "RGBA").save(os.path.join(res_dir, name))
            manifest.append((anim, i, f"res://Assets/enemies/{rel_folder}/{name}", f"t_{anim}_{i}"))

    Image.fromarray(animations["idle"][0], "RGBA").save(os.path.join(res_dir, "preview.png"))

    tres = os.path.join(res_dir, "frames.tres")
    with open(tres, "w", encoding="utf-8") as f:
        f.write(f'[gd_resource type="SpriteFrames" load_steps={len(manifest) + 2} format=3]\n\n')
        for anim, i, path, tid in manifest:
            f.write(f'[ext_resource type="Texture2D" path="{path}" id="{tid}"]\n')
        f.write("\n[resource]\nanimations = [")
        entries = []
        for anim in ANIM_ORDER:
            fps, loop = fps_table[anim]
            frames = [(a, i, p, t) for a, i, p, t in manifest if a == anim]
            body = ",\n".join(
                '{{\n"duration": 1.0,\n"texture": ExtResource("{}")\n}}'.format(t)
                for _, _, _, t in frames
            )
            entries.append(
                '{\n"frames": [\n' + body + '\n],\n'
                f'"loop": {"true" if loop else "false"},\n'
                f'"name": &"{anim}",\n'
                f'"speed": {fps:.1f}\n}}'
            )
        f.write(",\n".join(entries))
        f.write("\n]\n")
    return {"frames": len(manifest), "animations": {a: len(animations[a]) for a in ANIM_ORDER}}


def build_enemies():
    report = {}
    for key, spec in ENEMIES.items():
        print("=" * 50)
        print(key)
        src, meta = load_source(spec)
        print("  placement", meta)
        if key == "skeleton":
            anims = skeleton_animations(src)
        elif key == "werewolf":
            anims = werewolf_animations(src)
        else:
            anims = soldier_animations(src)
        res_dir = os.path.join(OUT_ROOT, spec["folder"])
        os.makedirs(res_dir, exist_ok=True)
        death_override = {"death": (14.0, False)} if key == "soldier" else None
        info = write_frames_tres(res_dir, spec["folder"], anims, death_override)
        info["placement"] = meta
        info["folder"] = spec["folder"]
        report[key] = info
        print("  wrote", info)

        # debug contact sheet of the final animations
        rows = {a: anims[a] for a in ANIM_ORDER}
        contact(rows, os.path.join(DEBUG, f"anim_{key}.png"))
    with open(os.path.join(DEBUG, "anim_report.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=2)
    return report


# ---------------------------------------------------------------- boss compat
def build_boss():
    """Recreate the missing boss_abomination SpriteFrames from the legacy boss art."""
    src = os.path.join(r"C:\Users\johan\Downloads\dark-knight-main\dark-knight-main", "Assets", "enemies", "boss.png")
    if not os.path.exists(src):
        print("boss source missing, skipping")
        return None
    im = Image.open(src).convert("RGBA")
    a = np.array(im)
    ys, xs = np.where(a[:, :, 3] > 8)
    im = im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    # fit legacy boss onto a 320x256 canvas (foot 240, center 160)
    bw, bh = im.size
    s = min(1.0, 208.0 / bh, 232.0 / bw)
    im = im.resize((max(1, int(round(bw * s))), max(1, int(round(bh * s)))), Image.LANCZOS)
    a = np.array(im)
    ys, xs = np.where(a[:, :, 3] > 8)
    cx = (xs.min() + xs.max()) / 2.0
    canvas = np.zeros((256, 320, 4), np.uint8)
    dest_x = int(round(160 - cx))
    dest_y = int(round(240 - ys.max()))
    x1, y1 = max(0, dest_x), max(0, dest_y)
    x2, y2 = min(320, dest_x + a.shape[1]), min(256, dest_y + a.shape[0])
    canvas[y1:y2, x1:x2] = a[y1 - dest_y:y2 - dest_y, x1 - dest_x:x2 - dest_x]
    base = canvas

    # boss frames use the same 320x256 layout as the animated enemies
    def bwarp(fr, dx=0, dy=0, angle=0, sx=1.0, sy=1.0):
        return warp(fr, dx=dx, dy=dy, angle=angle, sx=sx, sy=sy, pivot=(160, 240))

    anims = {
        "idle": [
            bwarp(base, dy=(-1, 0, 1, 1, 0, -1)[i], angle=(-0.8, -0.3, 0.4, 0.8, 0.3, -0.4)[i],
                  sy=(1.0, 1.004, 1.008, 1.006, 1.002, 0.998)[i])
            for i in range(6)
        ],
        "walk": [bwarp(base, dx=(-3, 0, 3, 0, -2, 2)[i], dy=(-1, 0, 0, -1, 0, 0)[i], angle=(-2, 0, 2, -2, 0, 2)[i]) for i in range(6)],
        "run": [bwarp(base, dx=(-6, -2, 3, 7, 5, 1, -4, -7)[i], angle=(-6, -3, 2, 6, 5, 1, -4, -6)[i], dy=(-3, -1, 0, -3, -1, 0, -2, -3)[i]) for i in range(8)],
        "jump": [
            bwarp(base, dy=6, sy=0.92, sx=1.04),
            bwarp(base, dy=-10, sy=1.04, sx=0.97),
            bwarp(base, dy=-20, sy=1.02, sx=0.98),
            bwarp(base, dy=-12, angle=2),
            bwarp(base, dy=4, sy=0.95, sx=1.03),
        ],
        "attack": [
            bwarp(base, dx=-4, angle=-4, sy=0.98),
            bwarp(base, dx=-7, angle=-7, sy=0.96),
            bwarp(base, dx=-10, angle=-9, sy=0.95),
            bwarp(base, dx=-8, angle=-8, sy=0.96),
            bwarp(base, dx=7, angle=6, sx=1.05, sy=1.03),
            bwarp(base, dx=14, angle=9, sx=1.07, sy=1.05),
            bwarp(base, dx=10, angle=7, sx=1.05),
            bwarp(base, dx=5, angle=3),
        ],
        "hurt": [
            flash(bwarp(base, dx=-5, angle=-6), 0.5),
            flash(bwarp(base, dx=-9, angle=-9), 0.3),
            bwarp(base, dx=-5, angle=-5),
            bwarp(base, dx=-3, angle=-3),
            base,
        ],
        "death": [
            darken(bwarp(base, angle=-2, sy=0.97, sx=1.02), 0.03),
            darken(bwarp(base, angle=-4, sy=0.90, sx=1.05), 0.06),
            darken(bwarp(base, angle=-6, sy=0.82, sx=1.09), 0.09),
            darken(bwarp(base, angle=-7, sy=0.73, sx=1.13), 0.12),
            darken(bwarp(base, angle=-8, sy=0.63, sx=1.17), 0.15),
            darken(bwarp(base, angle=-8, sy=0.53, sx=1.21), 0.18),
            darken(bwarp(base, angle=-7, sy=0.44, sx=1.24), 0.22),
            darken(bwarp(base, angle=-6, sy=0.36, sx=1.27), 0.28),
        ],
        "defend": [
            bwarp(base, dx=-3, angle=-2, sy=0.97),
            bwarp(base, dx=-6, angle=-5, sy=0.92, sx=1.02),
            bwarp(base, dx=-4, angle=-3, sy=0.95, sx=1.01),
            bwarp(base, dx=-2, angle=-1, sy=0.98),
        ],
    }
    res_dir = os.path.join(OUT_ROOT, "boss_abomination")
    os.makedirs(res_dir, exist_ok=True)
    fps = {"idle": (6, True), "walk": (8, True), "run": (11, True), "jump": (9, False),
           "attack": (11, False), "hurt": (12, False), "death": (8, False), "defend": (7, True)}
    manifest = []
    for anim in ANIM_ORDER:
        for i, fr in enumerate(anims[anim]):
            name = f"{anim}_{i}.png"
            Image.fromarray(fr, "RGBA").save(os.path.join(res_dir, name))
            manifest.append((anim, i, f"res://Assets/enemies/boss_abomination/{name}", f"t_{anim}_{i}"))
    Image.fromarray(anims["idle"][0], "RGBA").save(os.path.join(res_dir, "preview.png"))
    with open(os.path.join(res_dir, "frames.tres"), "w", encoding="utf-8") as f:
        f.write(f'[gd_resource type="SpriteFrames" load_steps={len(manifest) + 2} format=3]\n\n')
        for anim, i, path, tid in manifest:
            f.write(f'[ext_resource type="Texture2D" path="{path}" id="{tid}"]\n')
        f.write("\n[resource]\nanimations = [")
        entries = []
        for anim in ANIM_ORDER:
            speed, loop = fps[anim]
            frames = [m for m in manifest if m[0] == anim]
            body = ",\n".join('{{\n"duration": 1.0,\n"texture": ExtResource("{}")\n}}'.format(t) for _, _, _, t in frames)
            entries.append('{\n"frames": [\n' + body + '\n],\n' f'"loop": {"true" if loop else "false"},\n' f'"name": &"{anim}",\n' f'"speed": {speed}.0\n}}')
        f.write(",\n".join(entries))
        f.write("\n]\n")
    print("boss compatibility frames written")
    return {"frames": len(manifest), "animations": {a: len(anims[a]) for a in ANIM_ORDER}}


if __name__ == "__main__":
    rep = build_enemies()
    rep["boss"] = build_boss()
    print(json.dumps(rep, indent=2))
