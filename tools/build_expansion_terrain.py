"""Paint extra terrain from authored section plans using the base-game material."""
from pathlib import Path
import argparse
import json
import zlib

from build_level_art import ROOT, bake

THEMES = {"limbo": "forest", "lujuria": "village", "gula": "catacombs", "avaricia": "cathedral"}
ROWS = 22
DRAW_FROM = 6


def grid(zone):
    floor = zone["floor"]
    width = floor[-1][0]
    rows = [["."] * width for _ in range(ROWS)]
    left = 0
    for right, height in floor:
        assert right > left and (height == 0 or DRAW_FROM < height < ROWS - 1), zone["id"]
        if height:
            for row in rows[height:]:
                row[left:right] = ["#"] * (right - left)
        left = right
    for start, length, height in zone["shelves"]:
        assert 0 <= start < start + length <= width and DRAW_FROM < height < ROWS - 1
        assert all(cell == "." for cell in rows[height][start:start + length]), (zone["id"], start, height)
        rows[height][start:start + length] = ["="] * length
    return ["".join(row) for row in rows]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("circle", choices=THEMES)
    args = parser.parse_args()
    theme = THEMES[args.circle]
    path = ROOT / "scripts" / "expansion" / f"{args.circle}.gd"
    content = path.read_text(encoding="utf-8-sig")
    pockets = path.with_name("pockets.gd").read_text(encoding="utf-8-sig")
    side_room = json.loads(pockets.split("const ZONES := ", 1)[1])[list(THEMES).index(args.circle)]
    for zone in json.loads(content.split("const ZONES := ", 1)[1]) + [side_room]:
        name = zone["id"]
        seed = zlib.crc32(f"{theme}/{name}".encode())
        print(f"{theme}/{name}", flush=True)
        target = ROOT / "Assets" / "world" / "expansion" / theme / name
        bake(theme, grid(zone), seed, target, DRAW_FROM)


if __name__ == "__main__":
    main()
