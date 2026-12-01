"""Generate the repeating walkable materials and their separate edge highlights."""

from pathlib import Path
import random

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1] / "Assets" / "world"
PALETTES = {
    "forest": ((27, 34, 38), (49, 63, 57), (132, 149, 119), (64, 81, 59)),
    "village": ((35, 33, 42), (75, 62, 57), (159, 139, 106), (99, 74, 62)),
    "catacombs": ((39, 21, 33), (76, 46, 54), (167, 116, 109), (94, 42, 50)),
    "cathedral": ((32, 23, 39), (67, 51, 74), (178, 138, 150), (108, 72, 102)),
}


def shade(color, amount):
    return tuple(min(255, max(0, value + amount)) for value in color)


def grain(image, rng, amount=8):
    pixels = image.load()
    for y in range(image.height):
        for x in range(image.width):
            value = pixels[x, y]
            if value[3]:
                pixels[x, y] = (*shade(value[:3], rng.randint(-amount, amount)), value[3])


def masonry(theme, colors, rng):
    mortar, stone, lip, moss = colors
    image = Image.new("RGBA", (96, 48), mortar)
    draw = ImageDraw.Draw(image)
    courses = (12, 12, 12, 12) if theme != "cathedral" else (16, 16, 16)
    y = 0
    for row, height in enumerate(courses):
        step = (24 if theme == "catacombs" else 32)
        for x in range(-step // 2 if row % 2 else 0, 96, step):
            block = shade(stone, rng.randint(-8, 8))
            draw.rectangle((x + 1, y + 1, x + step - 2, y + height - 2), fill=block)
            draw.line((x + 2, y + 2, x + step - 3, y + 2), fill=shade(block, 17))
            draw.line((x + 2, y + height - 2, x + step - 2, y + height - 2), fill=shade(block, -14))
            if rng.random() < .75:
                start = x + rng.randint(4, step - 10)
                draw.line([(start, y + 4), (start + 4, y + 5), (start + 6, y + 8)], fill=shade(block, -12))
        y += height
    if theme == "forest":
        for _ in range(21):
            x, y = rng.randrange(96), rng.randrange(48)
            draw.line([(x, y), (x + 3, y + 1), (x + 7, y + 5)], fill=shade(moss, -17), width=2)
    if theme in {"catacombs", "cathedral"}:
        for x in (14, 59, 87):
            draw.line([(x, 4), (x - 1, 12), (x + 1, 20)], fill=shade(moss, -15), width=1)
    grain(image, rng)
    return image


def edge(theme, colors, rng, floating):
    mortar, stone, lip, moss = colors
    image = Image.new("RGBA", (96, 16 if floating else 12))
    draw = ImageDraw.Draw(image)
    for x in range(0, 96, 12):
        block = shade(stone, rng.randint(-7, 9))
        draw.polygon([(x, 0), (x + 11, 0), (x + 11, 8), (x + 8, 12), (x + 2, 10), (x, 5)], fill=block)
        draw.line((x, 0, x + 11, 0), fill=lip)
        draw.line((x + 1, 2, x + 10, 2), fill=shade(lip, -24))
        if theme == "forest":
            for n in range(3):
                bx = x + rng.randint(1, 10)
                draw.line((bx, 1, bx, rng.randint(3, 8)), fill=shade(moss, 38))
        elif theme == "village" and floating:
            draw.rectangle((x + 3, 6, x + 4, 8), fill=shade(lip, -7))
        elif theme == "cathedral":
            draw.point((x + 5, 6), fill=lip)
        if floating:
            draw.line((x, 11, x + 11, 11), fill=mortar, width=2)
    grain(image, rng, 5)
    return image


if __name__ == "__main__":
    for index, (theme, colors) in enumerate(PALETTES.items()):
        rng = random.Random(775 + index)
        target = ROOT / theme
        target.mkdir(exist_ok=True)
        masonry(theme, colors, rng).save(target / "masonry.png")
        edge(theme, colors, rng, False).save(target / "edge.png")
        edge(theme, colors, rng, True).save(target / "ledge.png")
