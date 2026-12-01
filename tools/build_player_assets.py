"""Build the final protagonist animation sets, UI icons and crossbow assets."""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
import os
import sys
import json

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_player_frames import SHEETS, build_sheet, CANVAS_W, CANVAS_H, FLOOR, CENTER

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_BASE = os.path.join(ROOT, "Assets", "player_new")
os.makedirs(OUT_BASE, exist_ok=True)
DEBUG = os.path.join(ROOT, "tools", "sheet_analysis")

KEYS = {
    "espada": {"folder": "espada", "title": "espada"},
    "guadana": {"folder": "guadana", "title": "guadaña"},
    "ballesta": {"folder": "ballesta", "title": "ballesta"},
}

ANIMS = [
    "idle", "walk", "run", "jump", "fall",
    "attack_windup", "attack_strike", "attack_recovery",
    "combo2_windup", "combo2_strike", "combo2_recovery",
    "combo3_windup", "combo3_strike", "combo3_recovery",
    "attack", "combo2", "combo3",
    "charged_windup", "charged_strike", "charged_recovery", "charged",
    "block", "hurt", "death", "weapon_switch",
]

FPS = {
    "idle": (6.0, True), "walk": (10.0, True), "run": (13.0, True),
    "jump": (10.0, False), "fall": (10.0, False),
    "attack_windup": (14.0, False), "attack_strike": (16.0, False),
    "attack_recovery": (12.0, False),
    "combo2_windup": (16.0, False), "combo2_strike": (18.0, False),
    "combo2_recovery": (14.0, False),
    "combo3_windup": (18.0, False), "combo3_strike": (20.0, False),
    "combo3_recovery": (16.0, False),
    "attack": (14.0, False), "combo2": (16.0, False), "combo3": (18.0, False),
    "charged_windup": (8.0, True), "charged_strike": (12.0, False),
    "charged_recovery": (10.0, False), "charged": (10.0, False),
    "block": (6.0, True), "hurt": (12.0, False), "death": (8.0, False),
    "weapon_switch": (16.0, False),
}


def warp(fr, dx=0.0, dy=0.0, angle=0.0, sx=1.0, sy=1.0, pivot=None):
    px, py = pivot if pivot is not None else (CENTER, FLOOR)
    rad = np.radians(angle)
    ca, sa = np.cos(rad), np.sin(rad)
    A, B = ca / sx, sa / sx
    C = -A * (px + dx) - B * (py + dy) + px
    D, E = -sa / sy, ca / sy
    F = sa / sy * (px + dx) - ca / sy * (py + dy) + py
    im = Image.fromarray(fr, "RGBA")
    out = im.transform(im.size, Image.AFFINE, (A, B, C, D, E, F), resample=Image.BICUBIC)
    a = np.array(out)
    a[a[:, :, 3] < 6] = 0
    return a


def flash(fr, amount=0.35, color=(150, 90, 255)):
    out = fr.astype(np.float32)
    m = out[:, :, 3] > 10
    for c in range(3):
        out[m, c] = np.clip(out[m, c] * (1.0 + amount * 0.5) + color[c] * amount * 0.45, 0, 255)
    return out.astype(np.uint8)


def tint(fr, color=(120, 80, 255), amount=0.1):
    out = fr.astype(np.float32)
    m = out[:, :, 3] > 10
    for c in range(3):
        out[m, c] = np.clip(out[m, c] * (1.0 - amount) + color[c] * amount, 0, 255)
    return out.astype(np.uint8)


def composite(base, overlay):
    b = Image.fromarray(base, "RGBA")
    o = Image.fromarray(overlay, "RGBA")
    b.alpha_composite(o)
    return np.array(b)


def centered_overlay(overlay, cx, cy):
    h, w = overlay.shape[:2]
    canvas = np.zeros((CANVAS_H, CANVAS_W, 4), np.uint8)
    x = int(round(cx - w / 2.0))
    y = int(round(cy - h / 2.0))
    x1, y1 = max(0, x), max(0, y)
    x2, y2 = min(CANVAS_W, x + w), min(CANVAS_H, y + h)
    if x1 < x2 and y1 < y2:
        canvas[y1:y2, x1:x2] = overlay[y1 - y:y2 - y, x1 - x:x2 - x]
    return canvas


def build_guard_arc():
    size = 128
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    # outer glow
    for width, color, box in [
        (22, (70, 20, 160, 60), (18, 18, 110, 110)),
        (14, (120, 55, 240, 130), (24, 24, 104, 104)),
        (8, (190, 140, 255, 220), (32, 32, 96, 96)),
        (3, (245, 230, 255, 255), (38, 38, 90, 90)),
    ]:
        layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        d.arc(box, start=-62, end=62, fill=color, width=width)
        canvas = Image.alpha_composite(canvas, layer)
    canvas = canvas.filter(ImageFilter.GaussianBlur(0.6))
    canvas.save(os.path.join(ROOT, "Assets", "fx", "guard_arc.png"))
    return np.array(canvas)


def build_bolt():
    w, h = 96, 24
    canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(canvas)
    # glow
    for pad, color in [(5, (100, 40, 220, 50)), (3, (160, 90, 255, 110)), (1, (230, 200, 255, 230))]:
        d.line([(8, h // 2), (58, h // 2)], fill=color, width=10 - pad * 2)
        d.polygon([(52, h // 2 - 8), (82, h // 2), (52, h // 2 + 8)], fill=color)
    d.line([(12, h // 2), (58, h // 2)], fill=(255, 245, 255, 255), width=3)
    d.polygon([(56, h // 2 - 4), (76, h // 2), (56, h // 2 + 4)], fill=(255, 245, 255, 255))
    canvas = canvas.filter(ImageFilter.GaussianBlur(0.5))
    canvas.save(os.path.join(ROOT, "Assets", "fx", "bolt_purple.png"))
    return np.array(canvas)


def build_animations(key, placed, guard, bolt, scale):
    idle = placed["idle"]
    attack = placed["attack"]
    charged = placed["charged"]

    def subset(frames, idxs):
        return [frames[i] for i in idxs if 0 <= i < len(frames)]

    anims = {
        "idle": idle,
        "walk": placed["walk"],
        "run": placed["run"],
        "jump": placed["jump"],
        "fall": placed["fall"],
        "attack": attack,
        "combo2": subset(attack, [2, 3, 4]),
        "combo3": subset(attack, [3, 4]),
        "attack_windup": subset(attack, [0, 1]),
        "attack_strike": subset(attack, [2, 3]),
        "attack_recovery": subset(attack, [4]),
        "combo2_windup": subset(attack, [2]),
        "combo2_strike": subset(attack, [3]),
        "combo2_recovery": subset(attack, [4]),
        "combo3_windup": subset(attack, [3]),
        "combo3_strike": subset(attack, [4]),
        "combo3_recovery": subset(attack, [4]),
        "charged": charged,
        "charged_windup": subset(charged, [0, 1, 2] if len(charged) >= 5 else [0, 1]),
        "charged_strike": subset(charged, [3, 4] if len(charged) >= 5 else [2]),
        "charged_recovery": subset(charged, [len(charged) - 1]),
        "hurt": placed["hurt"],
        "death": placed["death"],
    }

    # Block: a guard pose with a purple shield arc in front.
    base = placed["attack"][0] if key != "ballesta" else placed["idle"][0]
    block = []
    for i, (dx, ang, sy, arc_scale, arc_alpha, arc_x) in enumerate([
        (-2, -3.0, 0.975, 0.86, 0.55, 244),
        (-3, -4.5, 0.965, 0.98, 0.85, 250),
        (-2, -3.0, 0.975, 0.92, 0.68, 246),
    ]):
        fr = warp(base, dx=dx, dy=2, angle=ang, sy=sy)
        fr = tint(fr, (110, 70, 255), 0.08)
        arc = np.array(Image.fromarray(guard, "RGBA").resize(
            (int(128 * arc_scale), int(128 * arc_scale)), Image.LANCZOS
        ))
        arc[:, :, 3] = (arc[:, :, 3].astype(np.float32) * arc_alpha).astype(np.uint8)
        fr = composite(fr, centered_overlay(arc, arc_x, 176))
        block.append(fr)
    anims["block"] = block

    # Weapon switch.
    if "weapon_switch" in placed and placed["weapon_switch"]:
        anims["weapon_switch"] = placed["weapon_switch"]
    else:
        # Sword sheet has no dedicated swap row: build one from the idle poses.
        frames = [idle[0], idle[1], idle[2], idle[3] if len(idle) > 3 else idle[0]]
        seq = []
        for i, fr in enumerate(frames):
            seq.append(flash(warp(fr, dy=-1 if i in (1, 2) else 0, angle=-2 if i == 1 else (2 if i == 2 else 0)),
                             0.28 if i in (1, 2) else 0.12))
        anims["weapon_switch"] = seq

    return anims


def write_frames(res_dir, rel_folder, anims):
    manifest = []
    for anim in ANIMS:
        frames = anims.get(anim, [])
        if not frames:
            frames = [anims["idle"][0]]
        for i, fr in enumerate(frames):
            name = f"{anim}_{i}.png"
            Image.fromarray(fr, "RGBA").save(os.path.join(res_dir, name))
            manifest.append((anim, i, f"res://{rel_folder}/{name}", f"t_{anim}_{i}"))
    Image.fromarray(anims["idle"][0], "RGBA").save(os.path.join(res_dir, "preview.png"))
    tres = os.path.join(res_dir, "frames.tres")
    with open(tres, "w", encoding="utf-8") as f:
        f.write(f'[gd_resource type="SpriteFrames" load_steps={len(manifest) + 2} format=3]\n\n')
        for anim, i, path, tid in manifest:
            f.write(f'[ext_resource type="Texture2D" path="{path}" id="{tid}"]\n')
        f.write("\n[resource]\nanimations = [")
        entries = []
        for anim in ANIMS:
            fps, loop = FPS[anim]
            items = [m for m in manifest if m[0] == anim]
            body = ",\n".join(
                '{{\n"duration": 1.0,\n"texture": ExtResource("{}")\n}}'.format(t)
                for _, _, _, t in items
            )
            entries.append(
                '{\n"frames": [\n' + body + '\n],\n'
                f'"loop": {"true" if loop else "false"},\n'
                f'"name": &"{anim}",\n'
                f'"speed": {fps:.1f}\n}}'
            )
        f.write(",\n".join(entries))
        f.write("\n]\n")
    return {"frames": len(manifest), "anims": {a: len(anims.get(a, [])) for a in ANIMS}}


def make_ui_icon(frame, path):
    a = frame
    ys, xs = np.where(a[:, :, 3] > 8)
    if len(ys) == 0:
        return
    x0, x1 = xs.min(), xs.max() + 1
    y0, y1 = ys.min(), ys.max() + 1
    # bust crop: upper 72% of the character, plus a little padding
    bh = max(1, int((y1 - y0) * 0.72))
    pad = 8
    cx0, cy0 = max(0, x0 - pad), max(0, y0 - pad)
    cx1, cy1 = min(a.shape[1], x1 + pad), min(a.shape[0], y0 + bh + pad)
    crop = a[cy0:cy1, cx0:cx1]
    im = Image.fromarray(crop, "RGBA")
    w, h = im.size
    side = max(w, h)
    square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    square.alpha_composite(im, ((side - w) // 2, (side - h) // 2))
    square = square.resize((96, 96), Image.LANCZOS)
    square.save(path)


def main():
    guard = build_guard_arc()
    bolt = build_bolt()
    report = {}
    placed_by_key = {}
    for key in KEYS:
        placed, scale, clip = build_sheet(key, SHEETS[key])
        placed_by_key[key] = placed
        anims = build_animations(key, placed, guard, bolt, scale)
        rel = f"Assets/player_new/{KEYS[key]['folder']}"
        res_dir = os.path.join(ROOT, rel.replace("/", os.sep))
        os.makedirs(res_dir, exist_ok=True)
        info = write_frames(res_dir, rel, anims)
        report[key] = info
        print(key, info, "scale", scale, "clip", clip)
    # UI icons from each idle pose
    for key in KEYS:
        make_ui_icon(placed_by_key[key]["idle"][0],
                     os.path.join(ROOT, "Assets", "ui", f"weapon_{key}_new.png"))
    with open(os.path.join(DEBUG, "player_assets_report.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=2)
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
