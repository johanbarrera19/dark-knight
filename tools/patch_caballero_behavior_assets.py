import pathlib

p = pathlib.Path("tools/build_caballero.py")
s = p.read_text(encoding="utf-8")
s = s.replace('("land", 9.0, False, [(99, 0), (3, 6)]),', '("land", 9.0, False, [(3, 6)]),')
s = s.replace('("attack_slash", 12.0, False, [(4, 2), (4, 3), (4, 4)]),',
              '("attack_slash", 12.0, False, [(4, 2), (4, 3)]),')
s = s.replace('("combo", 12.0, False, [(4, 0), (4, 2), (4, 3), (4, 4)]),',
              '("combo", 12.0, False, [(4, 0), (4, 2), (4, 3)]),')
# Generate a single sword overlay texture from the clean idle frame.
s = s.replace('''    sheet.save(os.path.join(BOSS, "caballero_frames.png"))''', '''    # Sword overlay for the fireball poses (the sheet's cast frames omit it).
    idle_patch = frames.get((0, 0))
    if idle_patch is not None:
        sw = Image.fromarray(idle_patch, "RGBA")
        # right-side weapon region of the idle pose
        crop = sw.crop((int(sw.width * 0.52), int(sw.height * 0.20),
                        sw.width, int(sw.height * 0.95)))
        canvas = Image.new("RGBA", (crop.width + 16, crop.height + 16), (0, 0, 0, 0))
        canvas.alpha_composite(crop, (8, 8))
        canvas.save(os.path.join(BOSS, "caballero_sword.png"))

    sheet.save(os.path.join(BOSS, "caballero_frames.png"))''')
p.write_text(s, encoding="utf-8")
print("patched")
