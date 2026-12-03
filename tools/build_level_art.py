"""Paint terrain from LevelData without modifying collision or encounters.

The baked slices share one level-space grid. Regenerate this art when a
walkable tile changes, or when a theme's rock and ledge source art is updated.
"""

from pathlib import Path
import random
import re

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageOps

ROOT = Path(__file__).resolve().parents[1]
BIOMES = ROOT / "Assets" / "world"
TILE = 48
CHUNK = 16 * TILE

PALETTES = {
    "forest": {"ink": (16, 29, 35), "wall": (45, 58, 55), "edge": (139, 155, 114),
               "accent": (80, 101, 73), "light": (89, 116, 100), "courses": (12, 22), "stone": (18, 63)},
    "village": {"ink": (24, 21, 30), "wall": (67, 57, 56), "edge": (166, 142, 111),
                "accent": (119, 86, 66), "light": (134, 97, 64), "courses": (11, 22), "stone": (21, 55)},
    "catacombs": {"ink": (30, 17, 29), "wall": (66, 44, 50), "edge": (164, 123, 114),
                  "accent": (130, 104, 89), "light": (137, 61, 60), "courses": (15, 28), "stone": (24, 69)},
    "cathedral": {"ink": (20, 16, 33), "wall": (57, 47, 68), "edge": (174, 146, 138),
                  "accent": (123, 91, 90), "light": (130, 58, 82), "courses": (17, 33), "stone": (33, 96)},
}


def shade(color, amount):
    return tuple(round(max(0, min(255, c + amount))) for c in color)


def blend(a, b, factor):
    return tuple(round(x + (y - x) * factor) for x, y in zip(a, b, strict=True))


def runs(row, char):
    return ((part.start(), part.end()) for part in re.finditer(re.escape(char) + "+", row))


def maps():
    data = (ROOT / "scripts" / "level_data.gd").read_text(encoding="utf-8-sig")
    for theme, body in re.findall(r'"theme": "([^"]+)"[^[]+\[(.*?)\]', data, flags=re.S):
        rows = re.findall(r'"([.#=^!~A-Za-z]+)"', body)
        if len({len(row) for row in rows}) != 1:
            raise ValueError(f"Level must be rectangular: {theme}")
        yield theme, rows


def masonry(size, theme, palette, rng):
    w, h = size
    img = Image.new("RGB", size, palette["ink"])
    draw = ImageDraw.Draw(img)
    y = 0
    while y < h:
        height = rng.randint(*palette["courses"])
        x = -rng.randint(8, 44)
        while x < w:
            width = rng.randint(*palette["stone"])
            color = shade(palette["wall"], rng.randint(-13, 13))
            if theme == "forest":
                wobble = rng.randint(-3, 4)
                height_at_edge = height + wobble
            else:
                height_at_edge = height
            right = x + width
            top_left = (x + rng.randint(2, 5), y + rng.randint(1, 3))
            top_right = (right - rng.randint(3, 6), y + rng.randint(1, 3))
            bottom_right = (right - rng.randint(2, 6), y + height_at_edge - 2)
            bottom_left = (x + rng.randint(1, 4), y + height - 3)
            draw.polygon([top_left, top_right, (right - 1, y + height // 2),
                          bottom_right, bottom_left, (x, y + height // 2)], fill=color)
            draw.line([top_left, top_right, (right - 2, y + height // 2)], fill=shade(color, 12))
            draw.line([bottom_left, bottom_right], fill=shade(color, -15), width=2)
            if rng.random() > 0.44:
                at = x + rng.randint(6, width - 4)
                draw.line([(at, y + 3), (at - 3, y + height // 2), (at - 7, y + height - 3)],
                          fill=shade(color, -13))
            if theme == "cathedral" and width > 63 and rng.random() > 0.6:
                groove = (x + 11, y + 5, right - 10, y + height - 6)
                draw.rounded_rectangle(groove, radius=6, outline=shade(color, -15), width=1)
                draw.line((x + 15, y + height - 7, right - 15, y + height - 7), fill=shade(color, 12))
            x += width
        y += height
    return img


def exposure(rows):
    """For each column, track distance to the top of each contiguous solid mass."""
    grid = np.array([list(row) for row in rows])
    solid = np.repeat(np.repeat(grid == "#", TILE, axis=0), TILE, axis=1)
    depth = np.zeros(solid.shape, np.float32)
    for y in range(1, depth.shape[0]):
        depth[y] = np.where(solid[y] & solid[y - 1], depth[y - 1] + 1.0, 0.0)
    return grid, solid, depth


def painted_root(draw, start, length, palette, rng):
    x, y = start
    drift = rng.choice((-1, 1))
    controls = [(x, y), (x + drift * rng.randint(19, 37), y + length * 0.23),
                (x - drift * rng.randint(11, 25), y + length * 0.65),
                (x + rng.randint(-27, 26), y + length)]
    points = []
    for step in range(19):
        t = step / 18
        weights = ((1-t)**3, 3*(1-t)**2*t, 3*(1-t)*t*t, t**3)
        points.append(tuple(round(sum(p[axis] * w for p, w in zip(controls, weights, strict=True))) for axis in (0, 1)))
    for step, (first, last) in enumerate(zip(points, points[1:])):
        draw.line((first, last), fill=shade(palette["ink"], 9), width=max(1, 12 - step // 2))
        draw.line(((first[0] - 2, first[1]), (last[0] - 2, last[1])),
                  fill=shade(palette["wall"], 3 + rng.randint(-5, 4)), width=max(1, 3 - step // 7))
    for x, y in (points[5], points[9], points[13]):
        sign = rng.choice((-1, 1))
        draw.line([(x, y), (x + sign * 9, y + 13), (x + sign * rng.randint(12, 19), y + 21)],
                  fill=shade(palette["ink"], 11), width=2)


def relief(folder, name):
    path = folder / (name + ".png")
    if not path.exists():
        raise FileNotFoundError(f"Missing biome art: {path}")
    return Image.open(path).convert("RGBA")


def tint_relief(source, color, strength):
    data = np.array(source, dtype=np.float32)
    tone = data[..., :3].mean(axis=2, keepdims=True)
    mapped = np.array(color) + (tone - 76.0) * 0.52
    data[..., :3] = data[..., :3] * 0.24 + np.clip(mapped, 0, 255) * 0.76
    data[..., 3] *= strength
    return Image.fromarray(np.clip(data, 0, 255).astype(np.uint8))


def feather_edges(texture, pixels=9):
    data = np.array(texture)
    height, width = data.shape[:2]
    y, x = np.ogrid[:height, :width]
    distance = np.minimum(np.minimum(x, width - x - 1), np.minimum(y, height - y - 1))
    data[..., 3] = np.uint8(data[..., 3] * np.clip(distance / pixels, 0, 1))
    return Image.fromarray(data)


def decorate_foundations(image, rows, theme, palette, folder, rng):
    draw = ImageDraw.Draw(image)
    relief_name = "relief" if (folder / "relief.png").exists() else "whole_relief"
    source = tint_relief(relief(folder, relief_name), palette["wall"], 0.65)
    shadow = shade(palette["ink"], -5)
    for y, row in enumerate(rows):
        exposed = "".join("#" if c == "#" and (y == 0 or rows[y - 1][x] != "#") else "."
                          for x, c in enumerate(row))
        top = y * TILE
        for first, last in runs(exposed, "#"):
            start, end = first * TILE, last * TILE
            width = end - start
            # The rim always starts on the physical walk height.
            x = start
            while x < end:
                step = min(rng.randint(17, 52), end - x)
                height = rng.randint(6, 18)
                rock = shade(palette["wall"], rng.randint(6, 24))
                draw.polygon([(x, top), (x + step - 1, top), (x + step - 1, top + height - 3),
                              (x + step // 2, top + height), (x, top + height - 5)], fill=rock)
                draw.line((x, top, x + step - 2, top), fill=shade(palette["edge"], rng.randint(-12, 10)))
                draw.line((x + 2, top + 2, x + step - 3, top + 2), fill=shade(rock, 25))
                draw.line([(x + 1, top + 5), (x + step // 2, top + height), (x + step - 2, top + height - 3)],
                          fill=shadow)
                x += step
            for anchor in range(start + 22, end, rng.randint(112, 190)):
                if rng.random() < 0.28:
                    continue
                patch_w = min(width - 8, rng.randint(65, 142))
                patch_h = rng.randint(29, 72)
                patch = source.resize((patch_w, patch_h), Image.Resampling.LANCZOS)
                if rng.randrange(2):
                    patch = ImageOps.mirror(patch)
                image.alpha_composite(feather_edges(patch), (anchor - patch_w // 2, top + rng.randint(7, 31)))
            if theme == "forest":
                for x in range(start + 3, end, 13):
                    if rng.random() < 0.58:
                        grass = shade(palette["accent"], rng.randint(11, 40))
                        draw.line([(x, top + 4), (x - 1, top), (x - rng.randint(1, 5), top - rng.randint(2, 5))],
                                  fill=grass, width=1)
                        draw.point((x + 3, top + 2), fill=shade(grass, 24))
                for branch in range(start + 24, end, rng.randint(122, 208)):
                    painted_root(draw, (branch, top + 2), rng.randint(48, 93), palette, rng)
            elif theme in ("catacombs", "cathedral"):
                for x in range(start + 40, end, rng.randint(89, 147)):
                    hue = (106, 27, 39) if theme == "catacombs" else (82, 25, 48)
                    draw.line([(x, top + 4), (x + 1, top + 35), (x - 1, top + 53)], fill=hue, width=2)
                    draw.point((x, top + 9), fill=shade(hue, 46))
            else:
                for x in range(start + 18, end, rng.randint(75, 115)):
                    draw.line((x - 7, top + 3, x + 8, top + 5), fill=(117, 94, 76), width=2)


def draw_platform(destination, first, last, row, theme, palette, inlay, solid, rows, rng):
    left, top = first * TILE, row * TILE
    width = (last - first) * TILE
    height = min(76, solid.shape[0] - top)
    image = Image.new("RGBA", (width, height))
    draw = ImageDraw.Draw(image)
    x0, x1, y = 0, width, 0
    ink, wall = palette["ink"], palette["wall"]
    ledge = palette["edge"]
    # The cap matches collision exactly. Irregular ends and architectural
    # supports live underneath the walkable line.
    left_depth = rng.randint(14, 23)
    right_depth = rng.randint(16, 25)
    vertices = [(x0, y), (x1 - 1, y), (x1 - 1, y + 6), (x1 - 7, y + right_depth),
                (x1 - 19, y + right_depth - 4), (x0 + width * .66, y + 16),
                (x0 + width * .46, y + rng.randint(23, 31)), (x0 + 12, y + left_depth), (x0, y + 8)]
    draw.polygon(vertices, fill=shade(ink, 6))
    draw.line(vertices[3:] + [vertices[0]], fill=shade(wall, 11), width=2)

    if theme == "forest":
        for _ in range(max(2, width // 38)):
            x = rng.randint(x0 + 6, x1 - 7)
            tip = (x + rng.randint(-9, 11), y + rng.randint(23, 40))
            draw.line([(x - 6, y + 3), (x + 2, y + 15), tip], fill=shade(wall, -8), width=rng.randint(2, 6))
            draw.line([(x - 5, y + 7), (x + 2, y + 16), tip], fill=shade(wall, 17), width=1)
        shape = [(x0 + 1, y + 8), (x0 + width // 4, y + 4),
                 (x0 + width // 2, y + 12), (x1 - 7, y + 8)]
        draw.line(shape, fill=shade(palette["accent"], -5), width=6)
        draw.line([(x, z - 2) for x, z in shape], fill=shade(palette["accent"], 22), width=1)
    elif theme == "village":
        for x in range(x0 + 13, x1 - 8, rng.randint(41, 56)):
            draw.polygon([(x - 3, y + 9), (x + 7, y + 9), (x + 5, y + 39), (x - 2, y + 31)],
                         fill=shade(palette["accent"], -32))
            draw.line([(x - 1, y + 11), (x, y + 33), (min(x1 - 2, x + 22), y + 13)],
                      fill=shade(palette["accent"], 9), width=2)
            draw.point((x + 2, y + 14), fill=shade(ledge, -18))
    else:
        for x in range(x0 + 20, x1 - 13, rng.randint(51, 79)):
            high = rng.randint(21, 39) + (5 if theme == "cathedral" else 0)
            draw.polygon([(x - 14, y + 8), (x + 18, y + 8), (x + 12, y + 17),
                          (x + 5, y + high), (x - 2, y + high - 3), (x - 7, y + 18)], fill=shade(wall, -5))
            draw.line([(x - 11, y + 11), (x - 5, y + 17), (x - 1, y + high - 4)],
                      fill=shade(palette["accent"], -8), width=2)
            if theme == "cathedral":
                draw.arc((x - 6, y + 12, x + 8, y + high - 4), 183, 347, shade(ledge, -19), width=1)

    deco_width = width - 3
    sample = inlay
    if width < 3 * TILE:
        take = round(inlay.width * rng.uniform(0.59, 0.83))
        offset = rng.randrange(inlay.width - take + 1)
        sample = inlay.crop((offset, 0, offset + take, inlay.height))
    deco_height = min(64, max(21, round(deco_width * sample.height / sample.width)))
    stamp = sample.resize((deco_width, deco_height), Image.Resampling.LANCZOS)
    if rng.randrange(2):
        stamp = ImageOps.mirror(stamp)
    stamp_pixels = np.array(stamp)
    columns = np.arange(deco_width)
    blend_edge = np.clip(np.minimum(columns, deco_width - columns - 1) / 7.0, 0, 1)
    stamp_pixels[..., 3] = np.uint8(stamp_pixels[..., 3] * blend_edge)
    stamp = Image.fromarray(stamp_pixels)
    art_x = (width - deco_width) // 2
    image.alpha_composite(stamp, (art_x, y + 2))
    # Carry the actual stone or grain up to the contact line. The sculpted
    # sample often starts below its canvas and would otherwise leave a black rail.
    cap = np.array(image)
    art_present = stamp_pixels[..., 3] > 105
    first_art_row = np.argmax(art_present, axis=0)
    pigment = stamp_pixels[np.minimum(first_art_row + 2, deco_height - 1), columns, :3]
    occupied = np.any(art_present, axis=0) * blend_edge
    for dy in range(2, min(14, height)):
        factor = (0.86 - dy * 0.034) * np.clip((first_art_row + 4 - dy) / 4.0, 0, 1) * occupied
        base = cap[dy, art_x:art_x + deco_width, :3]
        cap[dy, art_x:art_x + deco_width, :3] = np.uint8(base * (1 - factor[:, None]) + pigment * factor[:, None])
    image = Image.fromarray(cap)
    draw = ImageDraw.Draw(image)
    x = x0
    while x < x1:
        segment = min(x1 - x, rng.randint(10, 37))
        cap = shade(ledge, rng.randint(-30, -4))
        draw.line((x, y, x + segment - 1, y), fill=cap)
        draw.line((x, y + 1, x + segment - 1, y + 1), fill=blend(cap, wall, 0.48))
        draw.point((x + 1, y + 3), fill=shade(ink, 15))
        for pebble in range(x + 2, x + segment, 3):
            draw.point((pebble, y + rng.choice((1, 2))), fill=blend(cap, wall, rng.uniform(0.15, 0.75)))
        x += segment
    # Bed the ledge in the abutting rock without painting into the wall.
    for end, connects in enumerate((first > 0 and rows[row][first - 1] == "#",
                                    last < len(rows[row]) and rows[row][last] == "#")):
        if not connects:
            continue
        edge_x = width - 1 if end else 0
        direction = -1 if end else 1
        draw.polygon([(edge_x, 0), (edge_x + direction * 19, 0), (edge_x + direction * 16, 5),
                      (edge_x + direction * 9, 13), (edge_x, 17)], fill=shade(wall, -4))
        draw.line((edge_x, 0, edge_x + direction * 17, 0), fill=shade(ledge, -13))
        draw.line([(edge_x + direction * 3, 11), (edge_x + direction * 11, 7),
                   (edge_x + direction * 12, 4)], fill=shade(wall, 16))
    pixels = np.array(image)
    pixels[solid[top:top + height, left:left + width]] = (0, 0, 0, 0)
    falloff = 1.0 - np.clip((np.arange(height) - 44.0) / 30.0, 0, 1)
    pixels[..., 3] = np.uint8(pixels[..., 3] * falloff[:, None])
    destination.alpha_composite(Image.fromarray(pixels), (left, top))


def bake(theme, rows, seed, target=None, crop_row=8):
    rng = random.Random(seed)
    palette = PALETTES[theme]
    folder = BIOMES / theme
    grid, solid, depth = exposure(rows)
    h, w = solid.shape
    img = masonry((w, h), theme, palette, rng).convert("RGBA")
    decorate_foundations(img, rows, theme, palette, folder, rng)
    rgba = np.array(img)
    # Use a soft ramp into subsurface shadows and broad light around authored
    # lanterns. This field spans the full map across texture slice boundaries.
    shades = np.exp(-depth / 73.0)
    grade = (0.49 + 0.48 * shades)[..., None]
    grain = np.random.default_rng(seed).integers(-4, 5, size=(h, w, 1), dtype=np.int8)
    rgb = rgba[..., :3].astype(np.float32) * grade + grain
    light = np.array(palette["light"], dtype=np.float32) * 0.33
    for y, x in np.argwhere((grid == "T") | (grid == "c")):
        left, right = max(0, x * TILE - 125), min(w, x * TILE + 165)
        top, bottom = max(0, y * TILE - 12), min(h, y * TILE + 125)
        sy, sx = np.ogrid[top:bottom, left:right]
        falloff = np.exp(-((sx - (x + 0.5) * TILE) / 74.0) ** 2 - ((sy - (y + 1) * TILE) / 55.0) ** 2)
        rgb[top:bottom, left:right] += falloff[..., None] * light
    rgba[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    rgba[~solid] = (0, 0, 0, 0)
    # Sparse vegetation sits just above the contact edge and has no gameplay footprint.
    img = Image.fromarray(rgba)
    if theme == "forest":
        draw = ImageDraw.Draw(img)
        for y in range(1, len(rows)):
            for x, cell in enumerate(rows[y]):
                if cell != "#" or rows[y - 1][x] == "#":
                    continue
                for n in range(rng.randrange(1, 5)):
                    blade = x * TILE + rng.randrange(5, TILE - 5)
                    draw.line([(blade, y * TILE + 1), (blade - 1, y * TILE - 3),
                               (blade + rng.randint(-5, 4), y * TILE - rng.randint(3, 7))],
                              fill=shade(palette["accent"], rng.randint(12, 31)))
    inlay = tint_relief(relief(folder, "ledge_art"), blend(palette["wall"], palette["accent"], 0.48), 0.97)
    for row, cells in enumerate(rows):
        for first, last in runs(cells, "="):
            draw_platform(img, first, last, row, theme, palette, inlay, solid, rows, rng)

    expansion = target is not None
    target = target if expansion else folder / "terrain"
    target.mkdir(parents=True, exist_ok=True)
    for index, left in enumerate(range(0, w, CHUNK)):
        segment = img.crop((left, TILE * crop_row, min(left + CHUNK, w), h))
        segment.save(target / f"section_{index:02d}.png", optimize=True)

    if expansion:
        return
    spike = Image.new("RGBA", (48, 26))
    draw = ImageDraw.Draw(spike)
    metal = blend(palette["edge"], (168, 178, 192), 0.44)
    draw.polygon([(2, 25), (5, 19), (41, 19), (47, 25)], fill=shade(palette["wall"], 14))
    for x, fall in [(7, 5), (18, 0), (28, 3), (40, 7)]:
        draw.polygon([(x - 4, 23), (x + 2, fall), (x + 4, 23)], fill=shade(metal, -42))
        draw.line((x - 3, 22, x + 2, fall), fill=metal)
        draw.point((x + 1, 22), fill=shade(metal, 6))
    spike.save(folder / "trap_spikes.png")
    lantern, candle = fixtures(palette)
    lantern.save(folder / "iron_lamp.png")
    candle.save(folder / "votive.png")


def fixtures(palette):
    ink = shade(palette["ink"], -4)
    metal = blend(palette["accent"], (91, 84, 74), 0.55)
    ember = (179, 105, 63)
    lantern = Image.new("RGBA", (20, 49))
    draw = ImageDraw.Draw(lantern)
    draw.line((10, 13, 10, 47), fill=ink, width=4)
    draw.line((9, 23, 9, 46), fill=metal, width=1)
    draw.polygon([(1, 12), (18, 12), (16, 18), (12, 24), (7, 23), (3, 16)], fill=ink)
    draw.polygon([(3, 13), (16, 13), (13, 19), (7, 20)], fill=metal)
    draw.line((3, 12, 16, 12), fill=shade(metal, 56))
    draw.line((6, 16, 13, 16), fill=ember, width=1)
    for x in (4, 16):
        draw.line([(10, 21), (x, 15), (x, 9)], fill=shade(metal, 12))
        draw.point((x, 10), fill=shade(metal, 39))
    draw.line((7, 46, 13, 46), fill=shade(metal, 9), width=2)
    candle = Image.new("RGBA", (15, 26))
    draw = ImageDraw.Draw(candle)
    draw.polygon([(2, 24), (5, 21), (10, 21), (13, 24), (11, 25), (3, 25)], fill=metal)
    draw.polygon([(5, 11), (8, 10), (10, 12), (10, 22), (4, 21)], fill=(117, 98, 84))
    draw.line([(6, 12), (8, 12), (8, 19)], fill=(195, 165, 127))
    draw.line((6, 20, 6, 14), fill=(146, 119, 94))
    return lantern, candle


def ground_details():
    target = BIOMES / "props"
    enemies = ROOT / "Assets" / "enemies"
    for name, source, extent in (
        ("fallen_guard", enemies / "zombies soldados new" / "death_10.png", (60, 19)),
        ("scattered_bones", enemies / "esqueletos new" / "death_7.png", (52, 16)),
    ):
        art = Image.open(source).convert("RGBA")
        art = art.crop(art.getbbox())
        art.thumbnail(extent, Image.Resampling.LANCZOS)
        art = ImageEnhance.Color(art).enhance(0.34)
        art = ImageEnhance.Brightness(art).enhance(0.67)
        art.save(target / f"{name}.png")

    sword = Image.new("RGBA", (32, 21))
    brush = ImageDraw.Draw(sword)
    brush.polygon([(7, 16), (20, 3), (25, 1), (24, 6), (12, 18)], fill=(72, 70, 76))
    brush.line((10, 16, 24, 3), fill=(147, 143, 142))
    brush.line((6, 14, 11, 19), fill=(108, 93, 71), width=2)
    brush.line((8, 16, 3, 20), fill=(103, 81, 69), width=2)
    brush.point((22, 7), fill=(152, 109, 88))
    sword.save(target / "abandoned_blade.png")

    ritual = Image.new("RGBA", (56, 12))
    brush = ImageDraw.Draw(ritual)
    brush.arc((0, 1, 55, 11), 22, 348, (137, 43, 52, 166))
    brush.arc((6, 2, 49, 10), 40, 351, (99, 34, 45, 174))
    brush.line([(14, 8), (27, 2), (43, 8), (16, 5), (42, 5), (14, 8)], fill=(140, 45, 53, 177))
    ritual.save(target / "ritual_trace.png")


if __name__ == "__main__":
    ground_details()
    for index, (theme, rows) in enumerate(maps()):
        bake(theme, rows, 5701 + index * 333)
