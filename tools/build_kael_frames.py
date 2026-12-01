"""Build Kael's anchored PNGs and Godot SpriteFrames from the supplied artwork."""

from pathlib import Path
from math import atan2, degrees
import json

import cv2
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "Assets" / "kael"
SOURCE = Image.open(ROOT / "Segundo personaje" / "segundo.png").convert("RGBA")
SIZE = 288, 208
ORIGIN = 144, 174


def polygon_mask(size, points):
    mask = Image.new("L", size)
    ImageDraw.Draw(mask).polygon(points, fill=255)
    return mask


def cut(box, body_polygon=None, exclude=()):
    rgba = np.array(SOURCE.crop(box))
    alpha = rgba[:, :, 3].astype(np.float32)
    # Remove the source's soft gray matte, keeping strong blue sword trails.
    blue = rgba[:, :, 2].astype(np.float32)
    chroma = blue - rgba[:, :, 0]
    coverage = np.clip((alpha - 201) / 40, 0, 1)
    if body_polygon:
        points = [(x - box[0], y - box[1]) for x, y in body_polygon]
        body = np.asarray(polygon_mask((rgba.shape[1], rgba.shape[0]), points)) > 0
        coverage *= body
    _, labels, stats, _ = cv2.connectedComponentsWithStats((coverage > 0.03).astype(np.uint8))
    largest = 1 + np.argmax(stats[1:, cv2.CC_STAT_AREA])
    coverage *= labels == largest
    if body_polygon:
        # Separate thin luminous strokes from the dark halo surrounding them.
        trail = np.clip((blue - 58) / 102, 0, 1) * np.clip((chroma - 18) / 43, 0, 1)
        trail = np.maximum(trail, np.clip((blue - 164) / 79, 0, 1))
        trail *= np.clip((alpha - 105) / 110, 0, 1)
        yy, xx = np.indices(alpha.shape)
        edge = np.minimum.reduce([xx, xx.max() - xx, yy, yy.max() - yy])
        coverage = np.maximum(coverage, trail * np.clip(edge / 5, 0, 1))
    for polygon in exclude:
        points = [(x - box[0], y - box[1]) for x, y in polygon]
        coverage[np.asarray(polygon_mask((rgba.shape[1], rgba.shape[0]), points)) > 0] = 0
    rgba[:, :, 3] = (coverage * 255).astype(np.uint8)
    rgba[rgba[:, :, 3] == 0] = 0
    return Image.fromarray(rgba)


# Reuse the original blade where it was hidden behind the coat or omitted.
BLADE = cut((22, 79, 69, 134))
BLADE_GRIP = 41, 5
BLADE_ANGLE = degrees(atan2(47, -38))
BLADE_MASK = polygon_mask(BLADE.size,
    [(0, 53), (6, 40), (36, 7), (40, 0), (46, 4), (44, 10), (35, 19), (11, 46), (3, 54)],
)
BLADE.putalpha(Image.fromarray(np.minimum(np.asarray(BLADE.getchannel("A")), np.asarray(BLADE_MASK))))


def held_blade(canvas, hand, angle):
    blade = Image.new("RGBA", SIZE)
    blade.alpha_composite(BLADE, (hand[0] - BLADE_GRIP[0], hand[1] - BLADE_GRIP[1]))
    blade = blade.rotate(BLADE_ANGLE - angle, Image.Resampling.BICUBIC, center=hand)
    # Keep the knuckles in front of the hilt.
    cover = Image.new("L", SIZE, 255)
    x, y = hand
    ImageDraw.Draw(cover).ellipse((x - 4, y - 4, x + 4, y + 4), fill=0)
    blade.putalpha(Image.fromarray(np.minimum(np.asarray(blade.getchannel("A")), np.asarray(cover))))
    canvas.alpha_composite(blade)


def pose(box, anchor, sword=None, body_polygon=None, lift=0, exclude=()):
    """Place an independently measured crop using the hips and boot contact."""
    canvas = Image.new("RGBA", SIZE)
    dx, dy = ORIGIN[0] - anchor[0], ORIGIN[1] - anchor[1] - lift
    canvas.alpha_composite(cut(box, body_polygon, exclude), (box[0] + dx, box[1] + dy))
    if sword is not None:
        hand_x, hand_y, direction = sword
        held_blade(canvas, (hand_x + dx, hand_y + dy), direction)
    return canvas


def lean(frame, angle, x=0, y=0, pivot=38):
    """Draw an in-between with a pivot above the boots and no rescaling."""
    rotated = frame.rotate(angle, Image.Resampling.BICUBIC, center=(ORIGIN[0], ORIGIN[1] - pivot))
    canvas = Image.new("RGBA", SIZE)
    canvas.alpha_composite(rotated, (x, y))
    return canvas


idle = [
    pose((23, 4, 124, 143), (83, 140)),
    pose((149, 5, 250, 143), (208, 140)),
    pose((277, 5, 378, 143), (336, 140)),
    pose((402, 4, 512, 143), (463, 140)),
    pose((526, 4, 626, 143), (584, 140)),
]

walk = [
    pose((14, 151, 116, 262), (81, 259)),
    pose((138, 152, 240, 264), (200, 260)),
    pose((270, 153, 360, 264), (327, 259), (318, 209, 139)),
    pose((380, 153, 478, 263), (443, 259), (434, 207, 151)),
    pose((654, 15, 741, 140), (714, 137), (705, 95, 143)),
    pose((756, 14, 850, 136), (816, 130), (815, 92, 148), lift=3),
    pose((871, 17, 966, 140), (934, 137), (930, 98, 143)),
    pose((983, 14, 1073, 140), (1046, 137)),
]

run = [
    pose((600, 158, 708, 262), (667, 259)),
    pose((727, 159, 829, 263), (785, 258), (777, 208, 160), lift=3),
    pose((843, 159, 950, 263), (907, 258), (901, 210, 156)),
    pose((960, 158, 1064, 261), (1025, 257), (1013, 206, 160), lift=4),
    pose((1078, 161, 1185, 263), (1144, 260), (1134, 213, 157)),
    pose((1202, 155, 1301, 258), (1263, 254), (1253, 205, 157), lift=3),
    pose((1320, 164, 1421, 262), (1380, 260), (1370, 214, 162)),
    pose((1443, 155, 1529, 258), (1490, 255), (1481, 206, 139), lift=2),
]


# The upright travel strip starts after the five idle drawings. All frames
# share the same ground line so the lighter passing poses can lift in the cycle.
walk_cycle = [
    pose((654, 14, 745, 140), (712, 137), (707, 75, 125)),
    pose((756, 14, 850, 140), (820, 137), (819, 69, 129)),
    pose((871, 15, 966, 140), (935, 137), (930, 77, 128)),
    pose((983, 14, 1076, 140), (1048, 137), (1045, 69, 126)),
    pose((1097, 13, 1210, 140), (1166, 137), (1162, 70, 129)),
    pose((1210, 13, 1326, 140), (1278, 137), (1275, 70, 130)),
    pose((1326, 13, 1436, 140), (1391, 137), (1387, 70, 132)),
    pose((1436, 13, 1534, 140), (1502, 137), (1498, 70, 128)),
]

# These eight consecutive drawings are the faster stride on the second row.
# Grips and crop bounds are measured per drawing, including the tucked arm.
run_cycle = [
    pose((600, 156, 708, 264), (667, 259), (654, 206, 144)),
    pose((728, 156, 832, 264), (786, 259), (775, 207, 144)),
    pose((844, 156, 952, 264), (909, 259), (901, 206, 146)),
    pose((960, 156, 1065, 264), (1025, 259), (1005, 202, 150)),
    pose((1078, 156, 1185, 264), (1146, 259), (1133, 205, 146)),
    pose((1202, 155, 1302, 264), (1267, 259), (1287, 206, 154)),
    pose((1320, 160, 1423, 264), (1382, 259), (1368, 207, 145)),
    pose((1443, 155, 1533, 264), (1493, 259), (1476, 206, 143)),
]


dash = [
    pose((16, 280, 131, 374), (77, 371)),
    pose((134, 280, 248, 374), (194, 371)),
    pose((245, 282, 360, 374), (306, 371)),
    pose((369, 282, 476, 374), (422, 371), (419, 332, 171)),
    pose((486, 282, 593, 374), (541, 371), (537, 333, 167)),
]

kneel = pose((602, 286, 706, 375), (673, 360))
low_end = pose((978, 302, 1068, 362), (1027, 358), (1017, 344, 169))
rise = pose((1081, 287, 1163, 365), (1131, 357))
step_up = pose((1195, 275, 1282, 365), (1244, 360))
fall_extend = pose((1306, 266, 1401, 365), (1357, 361), lift=8)
fall_brace = pose((1420, 271, 1522, 368), (1479, 365), lift=2)

attack_ready = pose((18, 403, 134, 501), (76, 497))
attack_draw = pose((137, 400, 273, 501), (207, 497))
attack_out = pose((275, 405, 406, 501), (343, 497))
attack_sweep = pose((414, 397, 598, 502), (474, 497), body_polygon=[
    (414, 429), (472, 409), (505, 411), (507, 441), (557, 479), (525, 484), (505, 500), (414, 500),
])
attack_lower = pose((599, 387, 752, 502), (658, 497), body_polygon=[
    (599, 455), (636, 439), (640, 410), (680, 410), (691, 445), (718, 500), (599, 501),
])
attack_high = pose((766, 411, 873, 501), (822, 497), (834, 425, 26), body_polygon=[
    (767, 462), (785, 447), (790, 418), (843, 415), (846, 435), (855, 461), (869, 500), (767, 500),
])
attack_lunge = pose((875, 373, 1081, 501), (978, 497), body_polygon=[
    (914, 452), (939, 431), (970, 410), (996, 410), (1002, 439), (1067, 453),
    (1048, 464), (1007, 467), (1013, 500), (914, 500),
], exclude=([(874, 400), (905, 409), (898, 460), (874, 460)],))

guard = pose((18, 520, 131, 621), (73, 617))
guard_step = pose((142, 520, 279, 621), (202, 617))
thrust = pose((285, 522, 437, 621), (345, 617))
thrust_high = pose((439, 523, 616, 620), (507, 615))
wide_sweep = pose((599, 509, 772, 621), (670, 616), body_polygon=[
    (601, 568), (639, 546), (659, 529), (693, 529), (700, 554), (761, 569), (704, 586), (699, 620), (601, 620),
], exclude=([(598, 536), (617, 536), (619, 552), (598, 552)],))
wide_follow = pose((786, 501, 991, 621), (862, 616), body_polygon=[
    (794, 563), (817, 553), (833, 531), (877, 528), (906, 550), (978, 567), (896, 582),
    (899, 619), (794, 619),
])

hurt = [
    pose((3, 734, 115, 816), (80, 812)),
    pose((136, 735, 247, 813), (214, 808)),
    pose((263, 735, 362, 811), (328, 807)),
    pose((385, 736, 494, 810), (449, 806), (436, 775, 156)),
]
stumble = pose((523, 735, 631, 808), (581, 805), (564, 777, 164))
collapse = pose((658, 747, 771, 808), (704, 803), (698, 779, 171))
fall_forward = pose((803, 736, 919, 809), (854, 804), (864, 775, 163))
down_first = pose((946, 747, 1083, 795), (1008, 787))
down_next = pose((1093, 752, 1227, 795), (1153, 786))
down_final = pose((1240, 754, 1374, 796), (1306, 787))
up_first = pose((18, 961, 123, 1019), (69, 1012), (110, 1008, 3))
up_push = pose((160, 959, 272, 1020), (213, 1014), (254, 1009, 2))
up_knee = pose((453, 956, 550, 1019), (509, 1014), (503, 989, 166))
up_sword = pose((587, 948, 684, 1019), (647, 1013))

# Frame weights are relative to the FPS of each animation.
animations = {
    "idle": ("idle", 5.0, True, idle + idle[3:0:-1], [1, 1, 1, 1, 1.5, 1, 1, 1]),
    "walk": ("walk", 15.0, True, walk_cycle, None),
    "run": ("run", 19.5, True, run_cycle, None),
    "jump": ("jump", 13.0, False, [lean(walk[1], 6, y=-2), lean(walk[3], 9, y=-6), lean(run[5], 13, y=-12),
                                   lean(run[7], 9, y=-13), lean(step_up, 12, y=-12)], [1, 1, 1.1, 1.2, 2]),
    "fall": ("fall", 11.0, False, [lean(step_up, 8, y=-12), fall_extend, fall_brace], [1.2, 1.4, 2]),
    "land": ("land", 23.0, False, [rise, low_end, kneel, step_up], [0.65, 0.8, 0.75, 0.9]),
    "crouch": ("crouch", 16.0, False, [rise, lean(kneel, -2), kneel], [0.6, 0.75, 1]),
    "block": ("block", 15.0, False, [guard, guard_step, lean(thrust, 15, x=-2)], [0.8, 0.7, 1]),
    "attack_windup": ("attack", 24.0, False, [attack_ready, lean(attack_ready, 6, x=-2), attack_draw], [1, 1, 0.9]),
    "attack_strike": ("attack", 30.0, False, [attack_sweep, attack_lower, attack_out], [1.3, 1.1, 0.6]),
    "attack_recovery": ("attack", 24.0, False, [attack_out, lean(attack_ready, -4, x=1), guard, fall_brace],
                         [0.8, 1, 1.1, 0.9]),
    "combo2_windup": ("combo", 30.0, False, [attack_ready, lean(attack_high, -5, x=-2)], [1, 1.4]),
    "combo2_strike": ("combo", 30.0, False, [attack_lunge, thrust], [1.2, 1.2]),
    "combo2_recovery": ("combo", 26.0, False, [thrust, guard_step, guard, idle[0]], [0.9, 1, 1, 0.7]),
    "combo3_windup": ("combo", 30.0, False, [guard_step, thrust_high], [1, 1.5]),
    "combo3_strike": ("combo", 30.0, False, [wide_sweep, wide_follow], [1, 1]),
    "combo3_recovery": ("combo", 28.0, False, [thrust, attack_out, attack_ready, idle[0]], [1, 1, 1, 0.6]),
    "dash": ("dash", 31.25, False, dash, [0.8, 1, 1.15, 1.1, 0.95]),
    "hurt": ("hurt", 16.0, False, [lean(hurt[0], 9, x=-2), *hurt, stumble], [0.65, 0.85, 1, 0.85, 1, 1]),
    "get_up": ("get_up", 17.0, False, [up_first, up_push, up_knee, up_sword, rise, step_up, idle[0]],
                [0.8, 0.75, 0.85, 1, 0.7, 0.75, 0.6]),
    "death": ("death", 10.0, False, [hurt[0], hurt[2], stumble, collapse, fall_forward, down_first, down_next, down_final],
              [0.8, 0.8, 0.8, 0.85, 1, 1.2, 1.05, 2]),
}


def build():
    resources = []
    entries = []
    for name, (folder, fps, loop, frames, weights) in animations.items():
        target = OUTPUT / folder
        target.mkdir(parents=True, exist_ok=True)
        files = []
        for index, (frame, weight) in enumerate(zip(frames, weights or [1] * len(frames), strict=True)):
            filename = f"{name}_{index:02}.png"
            bounds = frame.getbbox()
            if not bounds or bounds[0] <= 0 or bounds[1] <= 0 or bounds[2] >= SIZE[0] or bounds[3] >= SIZE[1]:
                raise ValueError(f"Invalid silhouette bounds for {filename}: {bounds}")
            frame.save(target / filename, optimize=True)
            resource_id = f"{len(resources) + 1}_frame"
            path = f"res://Assets/kael/{folder}/{filename}"
            resources.append(f'[ext_resource type="Texture2D" path="{path}" id="{resource_id}"]')
            files.append(f'{{"duration": {float(weight)}, "texture": ExtResource("{resource_id}")}}')
        entries.append(
            '{\n"frames": [' + ", ".join(files) + f'],\n"loop": {str(loop).lower()},'
            f'\n"name": &{json.dumps(name)},\n"speed": {fps}\n}}'
        )
    header = f'[gd_resource type="SpriteFrames" load_steps={len(resources) + 1} format=3]'
    lines = [header, "", *resources, "", "[resource]", "animations = [" + ",\n".join(entries) + "]", ""]
    (OUTPUT / "frames.tres").write_text("\n".join(lines), encoding="utf-8")
    BLADE.transpose(Image.Transpose.ROTATE_180).save(OUTPUT / "katana.png")


if __name__ == "__main__":
    build()
