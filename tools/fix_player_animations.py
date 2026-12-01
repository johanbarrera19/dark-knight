"""Repair the protagonist attack/walk frames and build the arrow projectile set.

The source frames were sliced from the AI sheet with connected-component
segmentation.  Two things went wrong there:

* neighbouring poses bled into each other (a second scythe in the scythe
  strike, a detached sword blade in the sword walk cycle);
* the crossbow firing poses were drawn crouched.

This script works from the pristine frames kept in
``tools/player_frame_originals`` so it can be run repeatedly without
degrading the images.  It also cuts the 18 arrow frames out of
``Assets/flecha/Animacion_flecha.png`` and writes a SpriteFrames resource
for the projectile.
"""
from __future__ import annotations

import os
import sys
from typing import Iterable

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_new_enemy_assets import label_components  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "Assets")
PLAYER = os.path.join(ASSETS, "player_new")
BACKUP = os.path.join(ROOT, "tools", "player_frame_originals")
FECHA_DIR = os.path.join(ASSETS, "flecha")
FECHA_FRAMES_DIR = os.path.join(FECHA_DIR, "frames")

CANVAS_W = 384
CANVAS_H = 320
FLOOR = 279

# Canonical frames -> every texture file that frames.tres points at.
GUADANA_ALIASES = {
    "attack_2": [
        "attack_2", "attack_strike_0", "combo2_0", "combo2_windup_0",
    ],
    "attack_3": [
        "attack_3", "attack_strike_1", "combo2_1", "combo2_strike_0",
        "combo3_0", "combo3_windup_0",
    ],
}

BALLESTA_ATTACK_ALIASES = {
    "attack_0": ["attack_0", "attack_windup_0"],
    "attack_1": ["attack_1", "attack_windup_1"],
    "attack_2": [
        "attack_2", "attack_strike_0", "combo2_0", "combo2_windup_0",
    ],
    "attack_3": [
        "attack_3", "attack_strike_1", "combo2_1", "combo2_strike_0",
        "combo3_0", "combo3_windup_0",
    ],
    "attack_4": [
        "attack_4", "attack_recovery_0", "combo2_2",
        "combo2_recovery_0", "combo3_1", "combo3_recovery_0",
        "combo3_strike_0",
    ],
}

BALLESTA_CHARGED_ALIASES = {
    "charged_0": ["charged_0", "charged_windup_0"],
    "charged_1": ["charged_1", "charged_windup_1"],
    "charged_2": ["charged_2", "charged_windup_2"],
    "charged_3": ["charged_3", "charged_strike_0"],
    "charged_4": ["charged_4", "charged_strike_1", "charged_recovery_0"],
}

# Arrow sheet layout.  The sheet is three rows of six poses: launch,
# steady flight and impact.
ARROW_ROWS = {
    "launch": (40, 175),
    "flight": (270, 380),
    "impact": (420, 700),
}
ARROW_FLIGHT_CANVAS = (420, 260)
ARROW_FLIGHT_REF = (400, 130)
ARROW_IMPACT_CANVAS = (420, 300)
ARROW_IMPACT_REF = (210, 150)


def _load(weapon: str, name: str) -> np.ndarray:
    path = os.path.join(BACKUP, weapon, name + ".png")
    if not os.path.exists(path):
        raise SystemExit("Missing pristine frame: %s" % path)
    return np.array(Image.open(path).convert("RGBA"))


def _save(weapon: str, name: str, frame: np.ndarray) -> None:
    path = os.path.join(PLAYER, weapon, name + ".png")
    Image.fromarray(frame, "RGBA").save(path)


def _write_aliases(weapon: str, frame: np.ndarray, aliases: Iterable[str]) -> None:
    for alias in aliases:
        _save(weapon, alias, frame)


def _dark_mask(frame: np.ndarray) -> np.ndarray:
    """Character pixels (dark hood/armour), ignoring the purple effects."""
    return (
        (frame[:, :, 3] > 8)
        & (frame[:, :, 0] < 95)
        & (frame[:, :, 1] < 95)
        & (frame[:, :, 2] < 105)
    )


def _dark_bounds(frame: np.ndarray) -> tuple[int, int]:
    mask = _dark_mask(frame)
    rows = np.where(mask.sum(axis=1) > 2)[0]
    if len(rows) == 0:
        return 0, FLOOR
    return int(rows.min()), int(rows.max())


def _purple_mask(frame: np.ndarray) -> np.ndarray:
    r = frame[:, :, 0].astype(np.int32)
    g = frame[:, :, 1].astype(np.int32)
    b = frame[:, :, 2].astype(np.int32)
    return (
        (frame[:, :, 3] > 40)
        & (b > 70)
        & (b > g * 1.15)
        & (r > 35)
        & ((b - r) > 8)
    )


def _keep_large_components(mask: np.ndarray, minimum: int) -> np.ndarray:
    labels, comps = label_components(mask)
    keep = np.zeros_like(mask, dtype=bool)
    for comp in comps:
        if comp["n"] >= minimum:
            keep |= labels == comp["id"]
    return keep


def fix_guadana() -> None:
    """Remove the neighbouring frame's scythe and give the transition frame
    a visible swing smear so the scythe never vanishes behind the body."""
    strike = _load("guadana", "attack_3")

    # Strike frame: cut the scythe/arm that belongs to the previous pose on
    # the left and the sliver of the next pose on the right.
    mask = strike[:, :, 3] > 8
    mask[:, :162] = False
    mask[:, 320:] = False
    keep = _keep_large_components(mask, 200)
    clean_strike = strike.copy()
    clean_strike[~keep] = 0

    # Transition frame: drop the stray effect components first.
    transition = _load("guadana", "attack_2")
    mask2 = transition[:, :, 3] > 8
    keep2 = _keep_large_components(mask2, 800)
    clean_transition = transition.copy()
    clean_transition[~keep2] = 0

    # Reuse only the bright swing arc from the clean strike frame.  It is
    # scaled down and rotated so it reads as the scythe sweeping in front of
    # the body instead of a second scythe appearing behind it.
    r = clean_strike[:, :, 0].astype(np.int32)
    g = clean_strike[:, :, 1].astype(np.int32)
    b = clean_strike[:, :, 2].astype(np.int32)
    arc_mask = (
        (clean_strike[:, :, 3] > 80)
        & (b > 110)
        & (b > g * 1.35)
        & (r > 55)
        & ((b - r) > 20)
    )
    arc_mask[:, :195] = False
    arc = clean_strike.copy()
    arc[~arc_mask] = 0
    bbox = _alpha_bbox(arc)
    if bbox is not None:
        x0, y0, x1, y1 = bbox
        arc_img = Image.fromarray(arc, "RGBA").crop(bbox)
        arc_img = arc_img.resize(
            (max(1, int(round(arc_img.width * 0.80))),
             max(1, int(round(arc_img.height * 0.80)))),
            Image.LANCZOS,
        )
        arc_img = arc_img.rotate(-15, resample=Image.BICUBIC, expand=True)
        arc_np = np.array(arc_img)
        arc_np[:, :, 3] = (arc_np[:, :, 3].astype(np.float32) * 0.82).astype(np.uint8)
        arc_np[arc_np[:, :, 3] < 6] = 0
        target_center = (x0 + (x1 - x0) * 0.72 + 32, y0 + (y1 - y0) * 0.50 - 18)
        paste = (
            int(round(target_center[0] - arc_np.shape[1] / 2.0)),
            int(round(target_center[1] - arc_np.shape[0] / 2.0)),
        )
        out = Image.fromarray(clean_transition, "RGBA")
        out.alpha_composite(Image.fromarray(arc_np, "RGBA"), paste)
        clean_transition = np.array(out)

    _write_aliases("guadana", clean_transition, GUADANA_ALIASES["attack_2"])
    _write_aliases("guadana", clean_strike, GUADANA_ALIASES["attack_3"])
    print("guadana: transition and strike frames repaired")


def _alpha_bbox(frame: np.ndarray) -> tuple[int, int, int, int] | None:
    ys, xs = np.where(frame[:, :, 3] > 8)
    if len(xs) == 0:
        return None
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def fix_espada_walk() -> None:
    """Drop the blade fragment that leaked from the previous walk pose.

    The fragment is a thin diagonal sliver from (96, 202) to (139, 234), with
    a dark outline touching the cloak at its lower-right end.  Colour
    thresholding alone leaves that outline behind, so the sliver is erased
    along its own axis and the last two pixels are left untouched so the
    cloak edge stays intact.
    """
    frame = _load("espada", "walk_5").astype(np.int32)
    height, width = frame.shape[:2]
    yy, xx = np.mgrid[0:height, 0:width]
    sliver = ((xx < 138) & (yy > 214) & (yy < 246)) | (
        (xx < 116) & (yy >= 198) & (yy <= 216)
    )
    frame[sliver] = 0

    # Remove any translucent purple speck that survived next to the sliver.
    purple = _purple_mask(frame)
    purple[:, 140:] = False
    purple[:200] = False
    frame[purple] = 0
    _save("espada", "walk_5", frame.astype(np.uint8))
    print("espada: walk_5 cleaned (%d sliver pixels)" % int(sliver.sum()))


def _stretch_frame(frame: np.ndarray, sy: float, bottom: int) -> np.ndarray:
    """Vertical stretch anchored on the feet; the model stands up without
    changing the floor contact or the width of the character."""
    img = Image.fromarray(frame, "RGBA")
    # y' = FLOOR + (y - bottom) * sy  =>  y = (1 / sy) * y' + bottom - FLOOR / sy
    e = 1.0 / sy
    f = bottom - FLOOR / sy
    out = img.transform(
        img.size,
        Image.AFFINE,
        (1.0, 0.0, 0.0, 0.0, e, f),
        resample=Image.BICUBIC,
    )
    data = np.array(out)
    data[data[:, :, 3] < 6] = 0
    return data


def _stand_up(weapon: str, aliases: dict[str, list[str]], target_top: int) -> None:
    for canonical, names in aliases.items():
        frame = _load(weapon, canonical)
        top, bottom = _dark_bounds(frame)
        if bottom <= top:
            continue
        sy = (FLOOR - target_top) / float(bottom - top)
        sy = float(np.clip(sy, 1.0, 1.40))
        fixed = _stretch_frame(frame, sy, bottom)
        fixed_top, fixed_bottom = _dark_bounds(fixed)
        _write_aliases(weapon, fixed, names)
        print(
            "  %-10s top %3d -> %3d  bottom %3d  scale %.3f"
            % (canonical, top, fixed_top, fixed_bottom, sy)
        )


def fix_ballesta() -> None:
    """Make the crossbow shooting poses stand upright.  Charged shots get a
    gentler stretch so their aura keeps its shape."""
    print("ballesta: standing up normal shots")
    _stand_up("ballesta", BALLESTA_ATTACK_ALIASES, 100)
    print("ballesta: standing up charged shots")
    _stand_up("ballesta", BALLESTA_CHARGED_ALIASES, 106)


def _row_groups(sheet: np.ndarray, y0: int, y1: int) -> list[dict]:
    sub = sheet[y0:y1]
    mask = sub[:, :, 3] > 8
    labels, comps = label_components(mask)
    comps = [c for c in comps if c["n"] > 30]
    comps.sort(key=lambda c: c["bbox"][0])
    groups: list[dict] = []
    for comp in comps:
        x, _, w, _ = comp["bbox"]
        if groups and x - groups[-1]["x1"] < 25:
            groups[-1]["x1"] = max(groups[-1]["x1"], x + w)
            groups[-1]["comps"].append(comp)
        else:
            groups.append({"x0": x, "x1": x + w, "comps": [comp]})
    # The last impact pose is split into two particle clusters.
    while len(groups) > 6:
        tail = groups.pop()
        groups[-1]["x1"] = max(groups[-1]["x1"], tail["x1"])
        groups[-1]["comps"].extend(tail["comps"])
    return groups


def _arrow_tip(crop: np.ndarray) -> tuple[int, int]:
    r = crop[:, :, 0].astype(np.int32)
    g = crop[:, :, 1].astype(np.int32)
    b = crop[:, :, 2].astype(np.int32)
    dark = (crop[:, :, 3] > 8) & (r < 120) & (g < 120) & (b < 165)
    ys, xs = np.where(dark)
    if len(xs) == 0:
        return crop.shape[1] - 1, crop.shape[0] // 2
    tip_x = int(xs.max())
    near = ys[xs >= tip_x - 6]
    tip_y = int(np.median(near)) if len(near) else int(ys.mean())
    return tip_x, tip_y


def build_arrow_frames() -> None:
    os.makedirs(FECHA_FRAMES_DIR, exist_ok=True)
    sheet_path = os.path.join(FECHA_DIR, "Animacion_flecha.png")
    sheet = np.array(Image.open(sheet_path).convert("RGBA"))
    out_paths: list[tuple[str, str]] = []

    for row, (y0, y1) in ARROW_ROWS.items():
        groups = _row_groups(sheet, y0, y1)
        if len(groups) != 6:
            raise SystemExit("arrow %s row: expected 6 poses, found %d" % (row, len(groups)))
        for index, group in enumerate(groups):
            ys = [c["bbox"][1] for c in group["comps"]]
            ye = [c["bbox"][1] + c["bbox"][3] for c in group["comps"]]
            y_min, y_max = min(ys), max(ye)
            crop = sheet[y0 + y_min:y0 + y_max, group["x0"]:group["x1"]]
            crop_img = Image.fromarray(crop, "RGBA")

            if row == "impact":
                size = ARROW_IMPACT_CANVAS
                ref = ARROW_IMPACT_REF
                canvas = Image.new("RGBA", size, (0, 0, 0, 0))
                pos = (
                    int(round(ref[0] - crop_img.width / 2.0)),
                    int(round(ref[1] - crop_img.height / 2.0)),
                )
            else:
                size = ARROW_FLIGHT_CANVAS
                ref = ARROW_FLIGHT_REF
                canvas = Image.new("RGBA", size, (0, 0, 0, 0))
                tip_x, tip_y = _arrow_tip(crop)
                pos = (ref[0] - tip_x, ref[1] - tip_y)

            x, y = pos
            if x < 0 or y < 0 or x + crop_img.width > size[0] or y + crop_img.height > size[1]:
                raise SystemExit(
                    "arrow %s_%d does not fit: pos=%s size=%s canvas=%s"
                    % (row, index, pos, crop_img.size, size)
                )
            canvas.alpha_composite(crop_img, pos)
            name = "%s_%d.png" % (row, index)
            canvas.save(os.path.join(FECHA_FRAMES_DIR, name))
            out_paths.append((row, name))

    _write_arrow_frames_resource()
    print("flecha: %d frames extracted from Animacion_flecha.png" % len(out_paths))


def _write_arrow_frames_resource() -> None:
    lines = [
        '[gd_resource type="SpriteFrames" load_steps=20 format=3]',
        "",
    ]
    for row in ("launch", "flight", "impact"):
        for index in range(6):
            lines.append(
                '[ext_resource type="Texture2D" '
                'path="res://Assets/flecha/frames/%s_%d.png" id="t_%s_%d"]'
                % (row, index, row, index)
            )
    lines += ["", "[resource]", "animations = ["]
    entries = []
    for row, speed, loop in (("launch", 24.0, False), ("flight", 18.0, True), ("impact", 22.0, False)):
        body = ",\n".join(
            '{\n"duration": 1.0,\n"texture": ExtResource("t_%s_%d")\n}' % (row, i)
            for i in range(6)
        )
        entries.append(
            '{\n"frames": [\n' + body + '\n],\n'
            '"loop": %s,\n' % ("true" if loop else "false")
            + '"name": &"%s",\n' % row
            + '"speed": %.1f\n}' % speed
        )
    lines.append(",\n".join(entries))
    lines.append("]")
    path = os.path.join(FECHA_DIR, "flecha_frames.tres")
    with open(path, "w", encoding="utf-8") as handle:
        handle.write("\n".join(lines) + "\n")
    print("flecha: wrote %s" % os.path.relpath(path, ROOT))


def main() -> None:
    print("Repairing protagonist frames...")
    fix_guadana()
    fix_espada_walk()
    fix_ballesta()
    build_arrow_frames()


if __name__ == "__main__":
    main()
