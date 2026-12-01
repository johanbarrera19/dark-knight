from PIL import Image, ImageDraw
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "tools", "sheet_analysis")
weapons = ["espada", "guadana", "ballesta"]
general = ["idle", "walk", "run", "jump", "fall", "block", "hurt", "death", "weapon_switch"]
combat = ["attack_windup", "attack_strike", "attack_recovery", "combo2_windup",
          "combo2_strike", "combo2_recovery", "combo3_windup", "combo3_strike",
          "combo3_recovery", "attack", "combo2", "combo3", "charged_windup",
          "charged_strike", "charged_recovery", "charged"]


def sheet(weapon, anims, name):
    cols = 6
    cell = 160
    img = Image.new("RGBA", (cols * cell, len(anims) * cell + 18), (28, 26, 34, 255))
    d = ImageDraw.Draw(img)
    for yy in range(18, img.height, 16):
        for xx in range(0, img.width, 16):
            if ((xx // 16) + (yy // 16)) % 2 == 0:
                d.rectangle([xx, yy, xx + 15, yy + 15], fill=(55, 52, 65, 255))
    for r, anim in enumerate(anims):
        files = sorted([f for f in os.listdir(os.path.join(ROOT, "Assets", "player_new", weapon))
                        if re.fullmatch(re.escape(anim) + r"_\d+\.png", f)],
                       key=lambda x: int(x.rsplit("_", 1)[1].split(".")[0]))
        for c, f in enumerate(files[:cols]):
            im = Image.open(os.path.join(ROOT, "Assets", "player_new", weapon, f)).convert("RGBA").resize((cell, cell), Image.LANCZOS)
            img.alpha_composite(im, (c * cell, 18 + r * cell))
        d.text((4, 2 + r * cell), anim, fill=(255, 220, 150))
    img.convert("RGB").save(os.path.join(OUT, name))


for w in weapons:
    sheet(w, general, f"final_{w}_general.png")
    sheet(w, combat, f"final_{w}_combat.png")
print("done")
