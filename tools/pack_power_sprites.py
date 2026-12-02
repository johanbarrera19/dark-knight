"""Pack generated Cael and Rael effects into small transparent game atlases."""

import argparse
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1] / "Assets" / "fx" / "powers"
CELL = (144, 108)
SHEETS = {
    "cael": ("shadow_cut", "steel_dance", "blood_moon", "recharge"),
    "rael": ("soul_cut", "reaper_storm", "judgement", "recharge"),
}
WAVE_ROWS = {"cael": {0, 1, 2}, "rael": {0, 2}}


def crop_key(source, col, row, wave):
    w, h = source.size
    left, right = round(w * col / 4), round(w * (col + 1) / 4)
    top, bottom = round(h * row / 4), round(h * (row + 1) / 4)
    tile = source.crop((left + 7, top + 9, right - 7, bottom - 12))
    # The sheet occasionally scatters almost invisible pixels at the gutter.
    alpha = tile.getchannel("A").point(lambda value: 0 if value < 24 else value)
    tile.putalpha(alpha)
    width = round(tile.width * .42)
    height = round(tile.height * .42)
    if wave:
        height = round(height * .84)
    tile = tile.resize((width, height), Image.Resampling.LANCZOS)
    box = tile.getbbox(alpha_only=True)
    if box is None:
        raise ValueError(f"Missing artwork in row {row + 1}, column {col + 1}")
    tile = tile.crop(box)
    tile.thumbnail((CELL[0] - 18, CELL[1] - 12), Image.Resampling.LANCZOS)
    cell = Image.new("RGBA", CELL)
    x = CELL[0] - 9 - tile.width if wave else (CELL[0] - tile.width) // 2
    y = (CELL[1] - tile.height) // 2 if wave else CELL[1] - 6 - tile.height
    cell.alpha_composite(tile, (x, y))
    return cell


def pack(hero, source_file):
    with Image.open(source_file) as original:
        if original.mode != "RGBA" or original.getchannel("A").getextrema()[0] != 0:
            raise ValueError(f"Missing transparent alpha in {source_file}")
        source = original.copy()
    for row, label in enumerate(SHEETS[hero]):
        wave = row in WAVE_ROWS[hero]
        keys = [crop_key(source, index, row, wave) for index in range(4)]
        frames = Image.new("RGBA", (CELL[0] * 4, CELL[1] * 3))
        for index in range(12):
            segment = min(index // 4, 2)
            phase = (index - segment * 4) / (3 if segment == 2 else 4)
            frame = Image.blend(keys[segment], keys[segment + 1], phase)
            position = (index % 4 * CELL[0], index // 4 * CELL[1])
            frames.paste(frame, position)
        folder = ROOT / hero / label
        folder.mkdir(parents=True, exist_ok=True)
        frames.save(folder / "frames.png", optimize=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cael")
    parser.add_argument("rael")
    options = parser.parse_args()
    pack("cael", options.cael)
    pack("rael", options.rael)
