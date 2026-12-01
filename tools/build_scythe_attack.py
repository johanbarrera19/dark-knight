"""Rebuild the scythe attack as one continuous, full-size sequence.

The original sheet only contains five attack poses and they are drawn in a
deep crouch, which made the attack look like a few frozen images and made the
knight shrink next to idle/walk/jump.  This tool:

* rescales every attack pose about the feet so the knight keeps the same
  height and proportions as when walking (no squash, no non-uniform scale);
* synthesises extra in-between poses by rotating those drawings around the
  feet / shoulder, so the body, arms and scythe move together;
* lays the result out on a wider canvas (the feet stay at the texture centre,
  so the sprite still stands on the same spot);
* rewrites the attack/combo/charged entries of ``frames.tres`` and leaves
  every other animation untouched.

Run from the project root:  python tools/build_scythe_attack.py
"""
from PIL import Image
import numpy as np
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDER = os.path.join(ROOT, "Assets", "player_new", "guadana")
TRES = os.path.join(FOLDER, "frames.tres")

CW, CH = 512, 320          # attack canvas (wider so the big arc is never cut)
FOOT = (256, 280)          # feet must sit at the horizontal centre
BASE_FOOT = (192, 280)     # feet position used by the 384x320 frames
K_ATTACK = 1.20            # brings the crouched attack poses to idle height
K_CHARGE = 1.15            # charged poses are slightly more upright

ATK_FRAMES = 13
CHG_FRAMES = 9
ATK_FPS = ATK_FRAMES / 0.64        # windup .22 + active .14 + recovery .28
CHG_FPS = CHG_FRAMES / 0.54        # active .20 + recovery .34


# ------------------------------------------------------------------ image ops
def load(name):
    return Image.open(os.path.join(FOLDER, name + ".png")).convert("RGBA")


def place(src, k):
    """Scale the whole drawing about the feet and centre it on the new canvas."""
    w, h = src.size
    big = src.resize((int(round(w * k)), int(round(h * k))), Image.LANCZOS)
    canvas = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    canvas.alpha_composite(big, (int(round(FOOT[0] - BASE_FOOT[0] * k)),
                                 int(round(FOOT[1] - BASE_FOOT[1] * k))))
    return canvas


def dark_bottom(im):
    a = np.array(im).astype(np.float32)
    alpha = a[:, :, 3] > 40
    lum = 0.299 * a[:, :, 0] + 0.587 * a[:, :, 1] + 0.114 * a[:, :, 2]
    ys, _ = np.where(alpha & (lum < 95))
    return int(ys.max()) if len(ys) else CH - 1


def snap(im, floor=280):
    """Keep the feet on the same ground line after a rotation."""
    d = floor - dark_bottom(im)
    if d == 0:
        return im
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.alpha_composite(im, (0, d))
    return out


def rot(im, angle, pivot=FOOT):
    """Rotate the complete pose so body, arms and scythe move as one piece."""
    return im.rotate(angle, resample=Image.BICUBIC, center=pivot, expand=False)


def blend(a, b, t):
    """Alpha-correct cross dissolve, used only for the after-image frames."""
    A = np.array(a).astype(np.float32)
    B = np.array(b).astype(np.float32)
    aa = A[:, :, 3:4] / 255.0
    ba = B[:, :, 3:4] / 255.0
    oa = aa * (1.0 - t) + ba * t
    rgb = (A[:, :, :3] * aa * (1.0 - t) + B[:, :, :3] * ba * t) / np.maximum(oa, 1e-6)
    out = np.zeros_like(A)
    out[:, :, :3] = np.clip(rgb, 0.0, 255.0)
    out[:, :, 3:4] = np.clip(oa * 255.0, 0.0, 255.0)
    return Image.fromarray(out.astype(np.uint8), "RGBA")


# ------------------------------------------------------------------- sequences
def attack_sequence():
    atk = [snap(place(load("attack_%d" % i), K_ATTACK)) for i in range(5)]
    idle = snap(place(load("idle_0"), 1.0))
    shoulder = (FOOT[0] - 6, 176)
    seq = [
        rot(atk[0], 2.0),                   # guard
        rot(atk[0], 5.0),                   # anticipation, weight back
        rot(atk[1], 3.0),                   # scythe lifted
        rot(atk[1], 1.0),                   # hold at the top
        rot(atk[2], 9.0, shoulder),         # unwind, arc trailing behind
        rot(atk[2], 3.0, shoulder),         # first contact
        rot(atk[3], -2.0, shoulder),        # full sweep
        rot(atk[4], -3.0, shoulder),        # follow-through
        rot(atk[3], 5.0, shoulder),         # trail retracts
        rot(atk[2], 7.0, shoulder),         # body comes back up
        rot(atk[1], 3.0),                   # weapon returns
        rot(atk[0], 1.0),                   # ready again
        idle,                               # blends into the idle animation
    ]
    return [snap(f) for f in seq]


def charge_sequence():
    chg = [snap(place(load("charged_%d" % i), K_CHARGE)) for i in range(5)]
    idle = snap(place(load("idle_0"), 1.0))
    shoulder = (FOOT[0] - 6, 176)
    seq = [
        rot(chg[3], 3.0, shoulder),         # release: impact frame, same beat
        rot(chg[4], -2.0, shoulder),        # follow-through
        chg[4],                             # trail holds for one frame
        blend(chg[4], chg[2], 0.45),        # trail dissipates
        rot(chg[2], -4.0, shoulder),        # body recovers
        rot(chg[2], 2.0, shoulder),
        rot(chg[1], -1.0),
        idle,
        idle,
    ]
    return [snap(f) for f in seq]


def charge_wind_sequence():
    return [snap(place(load("charged_%d" % i), K_CHARGE)) for i in range(3)]


def save(prefix, frames):
    paths = []
    for i, fr in enumerate(frames):
        name = "%s_%02d.png" % (prefix, i)
        fr.save(os.path.join(FOLDER, name))
        paths.append("res://Assets/player_new/guadana/" + name)
    return paths


# --------------------------------------------------------------- frames.tres
BLOCK_RE = re.compile(
    r'\{\n"frames": \[(.*?)\],\n"loop": (true|false),\n"name": &"([a-z0-9_]+)",\n"speed": ([0-9.]+)\n\}',
    re.S,
)
PATH_RE = re.compile(r'"texture": ExtResource\("([^"]+)"\)')
EXT_RE = re.compile(r'\[ext_resource type="Texture2D" path="([^"]+)" id="([^"]+)"\]')


def parse_tres():
    text = open(TRES, encoding="utf-8").read()
    ids = {i: p for p, i in EXT_RE.findall(text)}
    anims = []
    for frames_txt, loop, name, speed in BLOCK_RE.findall(text):
        paths = [ids[i] for i in PATH_RE.findall(frames_txt)]
        anims.append({"name": name, "loop": loop == "true",
                      "speed": float(speed), "paths": paths})
    return anims


def write_tres(anims):
    used = []
    index = {}
    for a in anims:
        for p in a["paths"]:
            if p not in index:
                index[p] = len(used)
                used.append(p)
    out = ['[gd_resource type="SpriteFrames" load_steps=%d format=3]\n' % (len(used) + 2)]
    for p in used:
        out.append('[ext_resource type="Texture2D" path="%s" id="t_%d"]\n' % (p, index[p]))
    out.append("\n[resource]\nanimations = [")
    entries = []
    for a in anims:
        body = ",\n".join(
            '{\n"duration": 1.0,\n"texture": ExtResource("t_%d")\n}' % index[p]
            for p in a["paths"]
        )
        entries.append(
            '{\n"frames": [\n' + body + '\n],\n'
            '"loop": %s,\n' % ("true" if a["loop"] else "false")
            + '"name": &"%s",\n' % a["name"]
            + '"speed": %.1f\n}' % a["speed"]
        )
    out.append(",\n".join(entries))
    out.append("\n]\n")
    open(TRES, "w", encoding="utf-8", newline="\n").write("".join(out))


def main():
    atk = save("scythe_atk", attack_sequence())
    chg = save("scythe_chg", charge_sequence())
    wind = save("scythe_chg_wind", charge_wind_sequence())

    anims = parse_tres()
    by_name = {a["name"]: a for a in anims}

    def set_frames(name, paths, loop=False, speed=ATK_FPS):
        a = by_name[name]
        a["paths"] = paths
        a["loop"] = loop
        a["speed"] = speed

    def pick(src, idxs):
        return [src[i] for i in idxs]

    # Full continuous attacks: one playback covers windup + strike + recovery,
    # so the animation is never restarted halfway through the swing.
    set_frames("attack", atk[:13])
    set_frames("combo2", pick(atk, list(range(1, 13)) + [12]))
    set_frames("combo3", pick(atk, list(range(2, 13)) + [12, 12]))

    # Phase slices are kept for the editor and for any fallback playback.
    set_frames("attack_windup", pick(atk, [0, 1, 2, 3, 4]))
    set_frames("attack_strike", pick(atk, [5, 6, 7]))
    set_frames("attack_recovery", pick(atk, [8, 9, 10, 11, 12]))
    set_frames("combo2_windup", pick(atk, [1, 2, 3, 4]))
    set_frames("combo2_strike", pick(atk, [5, 6, 7, 8]))
    set_frames("combo2_recovery", pick(atk, [9, 10, 11, 12, 12]))
    set_frames("combo3_windup", pick(atk, [2, 3, 4, 5]))
    set_frames("combo3_strike", pick(atk, [6, 7, 8, 9]))
    set_frames("combo3_recovery", pick(atk, [10, 11, 12, 12, 12]))

    set_frames("charged", chg[:9], speed=CHG_FPS)
    set_frames("charged_windup", wind[:3], loop=True, speed=8.0)
    set_frames("charged_strike", pick(chg, [0, 1, 2, 3, 4]), speed=CHG_FPS)
    set_frames("charged_recovery", pick(chg, [4, 5, 6, 7, 8]), speed=CHG_FPS)

    write_tres(anims)

    print("attack frames :", len(atk), "fps %.2f" % ATK_FPS)
    print("charged frames:", len(chg), "fps %.2f" % CHG_FPS)
    print("wind frames   :", len(wind))
    for a in anims:
        print("  %-18s %2d frames  loop=%-5s %.1f fps"
              % (a["name"], len(a["paths"]), a["loop"], a["speed"]))


if __name__ == "__main__":
    main()
