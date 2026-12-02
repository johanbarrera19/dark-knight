"""Pack the supplied Rael poses into a shared, foot-aligned Godot atlas."""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "Assets/NUEVO_PROTA/NUEVO.png"
DEST = ROOT / "Assets/player_new/espada"
REFERENCE_SCALE = 1536 / 1250
DRAW_SCALE = 1.53
CANVAS = (544, 264)
PIVOT = (272, 252)
ATLAS_WIDTH = 2048

# Coordinates measured on the 1250 px wide proof of the supplied sheet.
# Each entry gives the cell's x edges and the body axis above the planted feet.
ROWS = {
    "idle": (17, 134, [(142, 209, 175), (209, 279, 247), (280, 350, 319),
        (350, 420, 389), (420, 494, 460), (494, 565, 531)]),
    "walk": (17, 131, [(605, 706, 670), (706, 782, 746), (782, 864, 825),
        (864, 937, 903), (937, 1013, 982), (1013, 1089, 1058),
        (1089, 1163, 1135), (1163, 1250, 1205)]),
    "run": (144, 242, [(145, 230, 186), (230, 309, 265), (309, 387, 346),
        (387, 465, 426), (465, 543, 505), (543, 618, 579), (618, 709, 660)]),
    "jump": (130, 250, [(720, 801, 757), (801, 874, 838), (874, 962, 916),
        (962, 1050, 1005), (1050, 1150, 1095)]),
    "cut": (251, 371, [(4, 85, 45), (86, 171, 128), (174, 267, 221),
        (269, 352, 308), (355, 459, 404), (460, 561, 511), (561, 651, 606),
        (653, 750, 703), (749, 857, 792), (857, 988, 903),
        (988, 1155, 1036), (1157, 1241, 1198)]),
    "power": (372, 501, [(11, 91, 53), (92, 200, 145), (200, 294, 235),
        (294, 372, 330), (375, 482, 423), (483, 593, 531),
        (594, 771, 646), (772, 869, 819), (869, 994, 913),
        (994, 1093, 1030), (1094, 1167, 1130), (1168, 1246, 1208)]),
    "guard": (502, 605, [(9, 96, 53), (101, 198, 151),
        (200, 309, 247), (310, 412, 355), (415, 510, 459), (512, 607, 551)]),
    "dash": (503, 605, [(613, 722, 661), (724, 817, 766), (820, 923, 874),
        (923, 1010, 968), (1010, 1091, 1055), (1092, 1161, 1125),
        (1162, 1244, 1201)]),
    "hurt": (606, 708, [(9, 96, 54), (98, 185, 145), (187, 267, 224), (270, 344, 305)]),
    "crouch": (606, 708, [(407, 491, 451), (491, 581, 540),
        (583, 688, 627), (688, 768, 729)]),
    "death": (711, 831, [(15, 97, 57), (109, 208, 159), (215, 310, 257),
        (326, 451, 387), (459, 602, 516), (605, 760, 667),
        (763, 927, 830), (937, 1118, 998)]),
}

# Old source cells overlap across these curved effect boundaries. The polygons
# retain each blade and its own trail while excluding the next pose's pixels.
CROP_MASKS = {
    ("cut", 8): [(749, 251), (855, 251), (855, 371), (749, 371)],
    ("cut", 9): [(857, 251), (977, 251), (1000, 282), (1000, 318),
        (988, 326), (988, 371), (857, 371)],
    ("cut", 10): [(977, 251), (1155, 251), (1155, 371), (988, 371),
        (988, 326), (1000, 318), (1000, 282)],
    ("power", 1): [(92, 372), (202, 372), (202, 416), (194, 426), (194, 501), (92, 501)],
    ("power", 2): [(200, 372), (294, 372), (294, 418), (285, 430), (285, 501), (200, 501)],
    ("power", 7): [(780, 372), (869, 372), (869, 501), (772, 501), (772, 440), (780, 433)],
    ("power", 8): [(869, 372), (983, 372), (1001, 409), (1002, 441),
        (991, 451), (991, 501), (869, 501)],
    ("power", 9): [(983, 372), (1093, 372), (1093, 501), (991, 501),
        (991, 451), (1002, 441), (1001, 409)],
}

# Measurements on proofs at the specified width. Baselines stay constant
# within each row so airborne poses retain their authored height.
GENERATED = {
    "walk_new": ("walk", 920, [0, 230, 460, 690, 920], [0, 230, 460, 690],
        [211, 442, 671], [125, 125, 123, 124], 0.606),
    "run_new": ("run", 900, [0, 225, 450, 675, 900], [0, 224, 445, 667, 889],
        [210, 433, 652, 878], [128, 126, 127, 125], 0.676),
    "charge": ("charge", 840, [0, 280, 560, 840], [0, 280, 560, 840],
        [254, 534, 814], [143, 145, 145], 0.516),
}


def pose(row, *indices):
    return [(row, index) for index in indices]


def sequence(row):
    return pose(row, *range(len(ROWS[row][2])))


IDLE = pose("idle", 0)
ATTACKS = {
    "attack": (pose("cut", 1, 2), pose("cut", 4, 5), pose("cut", 6, 3, 11)),
    "combo2": (pose("cut", 3, 2), pose("cut", 5, 6), pose("cut", 3, 1)),
    "combo3": (pose("cut", 7), pose("cut", 8, 9, 10), pose("cut", 3, 11)),
    "charged": (pose("power", 0, 1, 2), pose("power", 6), pose("power", 10, 11)),
}
CLIPS = {
    "idle": (7, True, sequence("idle")),
    "walk": (10, True, pose("walk_new", 0, 1, 2, 3, 4, 5, 6, 7, 11, 8, 9, 10)),
    "run": (14, True, pose("run_new", *range(16))),
    "jump": (14, False, pose("jump", 0, 1, 2)),
    "fall": (12, False, pose("jump", 2, 3, 4)),
    "land": (22, False, pose("jump", 4) + pose("crouch", 1, 3) + IDLE),
    "hurt": (13, False, pose("hurt", 0, 1, 2) + pose("crouch", 3)),
    "death": (9, False, sequence("death")),
    "dash": (21, False, sequence("dash")),
    "crouch": (16, False, pose("crouch", 0, 1, 2)),
    "crouch_release": (18, False, pose("crouch", 1, 3) + IDLE),
    "weapon_guard": (14, False, pose("guard", 0, 1, 2)),
    "guard_hold": (9, True, pose("guard", 2, 3)),
    "guard_impact": (16, False, pose("guard", 3, 4, 2)),
    "guard_recovery": (15, False, pose("guard", 2, 4, 5)),
    "attack_link": (19, False, pose("cut", 6, 3)),
    "combo2_link_windup": (18, False, pose("cut", 3, 2)),
    "combo2_link": (19, False, pose("cut", 6, 7)),
    "combo3_link_windup": (18, False, pose("cut", 7)),
    "spectral_windup": (15, False, pose("cut", 1, 2)),
    "spectral_strike": (16, False, pose("cut", 8, 9)),
    "spectral_recovery": (14, False, pose("cut", 3, 11)),
    "abyss_windup": (10, False, pose("power", 0, 1, 2)),
    "abyss_strike": (14, False, pose("power", 6)),
    "abyss_recovery": (12, False, pose("power", 10, 11)),
    "storm_windup": (15, False, pose("cut", 1, 2)),
    "storm_strike_1": (20, False, pose("cut", 4, 3)),
    "storm_strike_2": (20, False, pose("cut", 5, 6)),
    "storm_strike_3": (20, False, pose("cut", 8, 7)),
    "storm_finisher": (18, False, pose("power", 8, 9)),
    "storm_recovery": (12, False, pose("power", 10, 11)),
    "recharge_entry": (7, False, IDLE + pose("charge", 0, 1, 2)),
    "recharge_hold": (4, True, pose("charge", 3, 4, 5)),
    "recharge_release": (10, False, pose("charge", 6, 7, 8) + IDLE),
}
for attack, parts in ATTACKS.items():
    for suffix, frames in zip(("windup", "strike", "recovery"), parts):
        CLIPS[f"{attack}_{suffix}"] = (18, False, frames)
    CLIPS[attack] = (18, False, sum(parts, []))


def main_silhouette(alpha, torso, threshold):
    silhouette = alpha.point(lambda v: 255 if v >= threshold else 0).filter(ImageFilter.MaxFilter(3))
    if silhouette.getpixel(torso) != 255:
        cx, cy = torso
        candidates = [(abs(x - cx) + abs(y - cy), x, y)
            for y in range(max(0, cy - 32), min(alpha.height, cy + 33))
            for x in range(max(0, cx - 32), min(alpha.width, cx + 33))
            if silhouette.getpixel((x, y)) == 255]
        _, x, y = min(candidates)
        torso = (x, y)
    ImageDraw.floodfill(silhouette, torso, 128)
    keep = silhouette.point(lambda v: 255 if v == 128 else 0).filter(ImageFilter.MaxFilter(3))
    return ImageChops.multiply(alpha, keep)


def crop_pose(source, row, index):
    top, bottom, cells = ROWS[row]
    left, right, axis = cells[index]
    polygon = CROP_MASKS.get((row, index))
    if polygon:
        left = min(x for x, _ in polygon)
        right = max(x for x, _ in polygon)
    x0, y0, x1, y1 = [round(v * REFERENCE_SCALE) for v in (left, top, right, bottom)]
    image = source.crop((x0, y0, x1, y1))
    alpha = image.getchannel("A").point(lambda v: v if v > 12 else 0)
    if polygon:
        mask = Image.new("L", image.size)
        ImageDraw.Draw(mask).polygon([(round(x * REFERENCE_SCALE) - x0,
            round(y * REFERENCE_SCALE) - y0) for x, y in polygon], fill=255)
        alpha = ImageChops.multiply(alpha, mask)
        seed_x = round(axis * REFERENCE_SCALE) - x0
        alpha = main_silhouette(alpha, (seed_x, round(image.height * 0.57)), 42)
    image.putalpha(alpha)
    sole = alpha.crop((max(0, round((axis - left - 20) * REFERENCE_SCALE)), 0,
        min(image.width, round((axis - left + 23) * REFERENCE_SCALE)), image.height))
    foot = sole.point(lambda v: 255 if v > 125 else 0).getbbox()
    bounds = image.getbbox()
    image = image.crop(bounds)
    image = image.resize(tuple(round(v * DRAW_SCALE) for v in image.size), Image.Resampling.LANCZOS)
    x = PIVOT[0] + round((x0 + bounds[0] - axis * REFERENCE_SCALE) * DRAW_SCALE)
    y = PIVOT[1] + round((bounds[1] - foot[3]) * DRAW_SCALE)
    return image, (x, y)


def isolated_pose(source, row, index):
    _, proof_width, edges_x, edges_y, baselines, hips, draw_scale = GENERATED[row]
    column_count = len(edges_x) - 1
    y, x = divmod(index, column_count)
    ratio = source.width / proof_width
    left, top, right, bottom = [round(v * ratio) for v in
        (edges_x[x], edges_y[y], edges_x[x + 1], edges_y[y + 1])]
    hip = round((edges_x[x] + hips[x]) * ratio) - left
    baseline = round(baselines[y] * ratio) - top
    image = source.crop((left, top, right, bottom))
    alpha = image.getchannel("A")
    alpha = alpha.point(lambda v: v if v > 14 else 0)
    image.putalpha(main_silhouette(alpha, (hip, round(image.height * 0.52)), 66))
    bounds = image.getbbox()
    image = image.crop(bounds)
    image = image.resize(tuple(round(v * draw_scale) for v in image.size), Image.Resampling.LANCZOS)
    return image, (PIVOT[0] + round((bounds[0] - hip) * draw_scale),
        PIVOT[1] + round((bounds[1] - baseline) * draw_scale))


def main():
    source = Image.open(SOURCE).convert("RGBA")
    artwork = {row: Image.open(SOURCE.with_name(f"rael_{spec[0]}.png")).convert("RGBA")
        for row, spec in GENERATED.items()}
    used = sorted({frame for _, _, frames in CLIPS.values() for frame in frames})
    poses = []
    for row, index in used:
        frame, offset = (isolated_pose(artwork[row], row, index)
            if row in artwork else crop_pose(source, row, index))
        if offset[0] < 0 or offset[1] < 0 or offset[0] + frame.width > CANVAS[0] or offset[1] + frame.height > CANVAS[1]:
            raise ValueError(f"Pose {row} {index} exceeds the common drawing canvas")
        poses.append((f"{row}_{index}", frame, offset))
    packed = []
    x, y, height = 2, 2, 0
    for name, frame, offset in sorted(poses, key=lambda pose: -pose[1].height):
        if x + frame.width + 2 > ATLAS_WIDTH:
            x, y, height = 2, y + height + 4, 0
        packed.append((name, frame, (x, y), offset))
        x += frame.width + 4
        height = max(height, frame.height)
    atlas = Image.new("RGBA", (ATLAS_WIDTH, y + height + 2))
    lines = [
        '[gd_resource type="SpriteFrames" format=3]',
        '',
        '[ext_resource type="Texture2D" path="res://Assets/player_new/espada/renewal.png" id="1"]',
    ]
    for name, image, (x, y), (left, top) in packed:
        atlas.paste(image, (x, y))
        width, height = image.size
        lines.extend([
            '',
            f'[sub_resource type="AtlasTexture" id="{name}"]',
            'atlas = ExtResource("1")',
            f'region = Rect2({x}, {y}, {width}, {height})',
            f'margin = Rect2({left}, {top}, {CANVAS[0] - width}, {CANVAS[1] - height})',
            'filter_clip = true',
        ])
    animations = []
    for name, (speed, loop, frames) in CLIPS.items():
        weights = [f'{{"duration": 1.0, "texture": SubResource("{row}_{index}")}}' for row, index in frames]
        clips = ",\n".join(weights)
        animations.append(f'{{\n"frames": [{clips}],\n"loop": {str(loop).lower()},\n"name": &"{name}",\n"speed": {float(speed)}\n}}')
    lines.extend(["", "[resource]", f'animations = [{",\n".join(animations)}]', ""])
    atlas.save(DEST / "renewal.png", optimize=True)
    (DEST / "frames.tres").write_text("\n".join(lines), encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
