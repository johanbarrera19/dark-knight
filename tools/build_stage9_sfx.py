"""Bake original character, environment and interface foley for Dark Knight."""

from zlib import crc32

import numpy as np

from build_stage9_music import ROOT, RATE, TAU, bronze, choir, drum, envelope, hz, noise, until, write_wav


def event(out, at, sample, level=1.0):
    start = round(at * RATE)
    size = min(sample.size, out.size - start)
    if size > 0:
        out[start:start + size] += sample[:size] * level


def grit(t, rng, low, high, decay):
    return noise(rng, t.size, low, high) * np.exp(-t * decay) * envelope(t, .009, .075)


def scrape(t, rng, low, high):
    motion = (.66 + .34 * np.cos(TAU * 13.1 * t + t * t * 79))
    return noise(rng, t.size, low, high) * motion * envelope(t, .04, .11)


def metal(t, rng, base):
    sound = np.zeros(t.size)
    for i, partial in enumerate([.73, 1.0, 1.45, 1.78, 2.47, 3.92]):
        sound += np.sin(TAU * t * base * partial + rng.uniform(0, TAU)) * np.exp(-t * (4.1 + i * 3.2)) / (1 + i * .44)
    return .38 * sound * envelope(t, .003, .052) + .42 * grit(t, rng, 900, 6400, 29)


def blade(t, rng, weight, edge):
    sound = scrape(t, rng, 100 + 460 * edge, 1540 + 4200 * edge) * .56
    span = .16 if weight > .58 else .099
    event(sound, .035, metal(until(span), rng, 660 + 1680 * edge), .22 + .19 * edge)
    if weight > .58:
        event(sound, .056, drum(until(.32), rng, -11), .51 * weight)
    return sound


def debris(t, rng, weight, bits):
    sound = .40 * grit(t, rng, 160, 1700 + 2000 * (1 - weight), 5.8)
    event(sound, .014, drum(until(.37), rng, -13 + 30 * (1 - weight)), .77 * weight)
    for i in range(bits):
        at = .039 + i * (.26 / bits) * rng.uniform(.73, 1.25)
        event(sound, at, grit(until(.16), rng, 330 + 173 * i, 6000, 21 + i), .33 / (1 + i * .34))
    return sound


def voice(t, rng, root, contour, roughness):
    n = t.size
    age = t / (n / RATE)
    glottis = np.cumsum(TAU * root * (1 + contour * age + .068 * np.sin(TAU * 7.7 * t)) / RATE)
    voice = np.zeros(n)
    for h in range(1, 15):
        freq = root * h
        formant = .41 + .51 * np.exp(-((freq - (320 + 230 * age)) / 270) ** 2)
        formant += .25 * np.exp(-((freq - 1190) / 330) ** 2)
        voice += np.sin(glottis * h + rng.uniform(0, TAU)) * formant / h ** 1.11
    rattle = noise(rng, n, 140, 4200)
    voice = np.tanh(voice * (1.07 + roughness))
    voice += rattle * roughness * (.35 + .65 * np.sin(glottis * .49) ** 2)
    return voice * envelope(t, .095, .22) * (.80 + .20 * np.cos(TAU * 4.1 * t))


def howl(t, rng, infernal):
    sound = .49 * voice(t, rng, 115 if infernal else 193, -.19, .57 if infernal else .27)
    if infernal:
        event(sound, .13, voice(t, rng, 71, -.21, .64), .55)
        event(sound, .27, voice(t, rng, 168, -.31, .38), .26)
        event(sound, .055, drum(until(.6), rng, -9), .63)
    event(sound, .36, np.roll(sound, 400) * .13)
    return sound * envelope(t, .12, .26)


def magic(t, rng, base, bright):
    cloud = choir(t, base * .5, rng, bright) * .42
    air = scrape(t, rng, 160, 5500 if bright else 2180)
    twinkle = bronze(t, base * 2, rng, bright)
    return cloud + .26 * air + .44 * twinkle


def liquid(t, rng, root):
    air = .37 * scrape(t, rng, 114, 910)
    for at in np.linspace(.018, .16, 5):
        fizz = until(.22 + rng.uniform(0, .12))
        freq = root * rng.uniform(.76, 1.37)
        bubble = np.sin(TAU * (freq * fizz + 5.3 * (1 - np.exp(-fizz * 21))))
        event(air, at, bubble * np.exp(-fizz * 15) * envelope(fizz, .005, .04), .23)
    return air


def chain(t, rng, count, base):
    sound = np.zeros(t.size)
    for index in range(count):
        at = (index / count) ** 1.3 * min(.62, t[-1] * .69)
        event(sound, at, metal(until(.29), rng, base * rng.uniform(.83, 1.29)), 1 / (1 + index * .23))
    return sound


def arpeggio(t, rng, notes, pace, metal_body):
    chime = np.zeros(t.size)
    for index, note in enumerate(notes):
        length = max(.16, t[-1] - index * pace)
        event(chime, index * pace, bronze(until(length), hz(note), rng, not metal_body), .58 / (1 + index * .12))
    return chime


def write(cue, duration, recipe, peak):
    rng = np.random.default_rng(crc32(cue.encode()))
    t = until(duration)
    sample = recipe(t, rng)
    # Antialias the very top of the foley spectrum and leave room for simultaneous voices.
    sample = .70 * sample + .23 * np.roll(sample, 1) + .07 * np.roll(sample, 2)
    sample *= envelope(t, .009, .046)
    sample *= peak / max(.01, np.max(np.abs(sample)))
    write_wav(ROOT / f"{cue}.wav", sample)


def make_characters():
    for hero, heavy in [("azrael", True), ("kael", False)]:
        folder = f"characters/{hero}"
        write(f"{folder}/swing", .23 if heavy else .14, lambda t, r: blade(t, r, .85 if heavy else .36, .26 if heavy else .94), .48)
        write(f"{folder}/aerial", .25 if heavy else .18, lambda t, r: blade(t, r, .68 if heavy else .32, .39 if heavy else 1.0), .40)
        write(f"{folder}/impact", .29 if heavy else .18,
              lambda t, r: debris(t, r, .85 if heavy else .57, 3) * .72 + metal(t, r, 510 if heavy else 1580) * .28, .48)
        write(f"{folder}/heavy", .43 if heavy else .32,
              lambda t, r: debris(t, r, .97 if heavy else .65, 5) + metal(t, r, 456 if heavy else 1130) * .23, .58)
        write(f"{folder}/jump", .25 if heavy else .18,
              lambda t, r: scrape(t, r, 220, 1750 if heavy else 3300) + .18 * debris(t, r, .63, 2), .29)
        write(f"{folder}/land", .26 if heavy else .22, lambda t, r: debris(t, r, .69 if heavy else .43, 4), .32)
        write(f"{folder}/hurt", .50, lambda t, r: voice(t, r, 116 if heavy else 172, -.18, .41) + .28 * debris(t, r, .51, 3), .47)
        write(f"{folder}/death", 1.17, lambda t, r: voice(t, r, 94 if heavy else 143, -.33, .47) * .54 + .44 * debris(t, r, .83, 5), .57)
    write("characters/kael/dash", .31, lambda t, r: scrape(t, r, 480, 4590) + .26 * metal(t, r, 1140), .43)
    write("characters/kael/unsheathe", .31, lambda t, r: scrape(t, r, 1300, 5800) + .30 * chain(t, r, 2, 1430), .48)
    for name, freq, length, bright in [("soul_cut", 129, .74, False), ("reaper_storm", 147, .47, False),
            ("judgement", 95, 1.04, False), ("shadow_cut", 218, .55, True),
            ("steel_dance", 244, .29, True), ("blood_moon", 136, .91, True)]:
        write(f"characters/skills/{name}", length, lambda t, r: magic(t, r, freq, bright) + .32 * blade(t, r, .74 if not bright else .35, .6), .54)
    write("characters/skills/charge", .61, lambda t, r: magic(t, r, 106, False), .35)


def make_enemies():
    for name, base, rough, drag in [("skeleton", 285, .20, .09), ("vampire", 141, .45, .11),
            ("zombie", 88, .57, .60), ("werewolf", 103, .68, .31), ("healer", 132, .46, .38)]:
        folder = f"enemies/{name}"
        if name == "skeleton":
            write(f"{folder}/alert", .44, lambda t, r: chain(t, r, 5, 1640), .36)
            write(f"{folder}/death", .84, lambda t, r: debris(t, r, .38, 11) + .25 * chain(t, r, 7, 1300), .49)
        else:
            write(f"{folder}/alert", .73, lambda t, r: voice(t, r, base, .11 if name == "werewolf" else -.10, rough), .42)
            write(f"{folder}/death", .90, lambda t, r: voice(t, r, base * .82, -.37, rough) * .67 + debris(t, r, .62, 6) * .44, .48)
        write(f"{folder}/step", .23, lambda t, r: debris(t, r, .54, 3) * (.62 - .41 * drag) + drag * scrape(t, r, 320, 1960), .25)
        write(f"{folder}/strike", .33, lambda t, r: blade(t, r, .5, 1.0 if name in {"vampire", "skeleton"} else .2) * .51 + .51 * debris(t, r, .42, 3), .43)
    write("enemies/werewolf/howl", 1.22, lambda t, r: howl(t, r, False), .49)
    write("enemies/werewolf/bite", .30, lambda t, r: debris(t, r, .73, 3) + .55 * liquid(t, r, 210), .50)
    write("enemies/zombie/bite", .30, lambda t, r: liquid(t, r, 120) * .55 + debris(t, r, .41, 2), .40)
    write("enemies/healer/heal", .63, lambda t, r: magic(t, r, 172, False), .45)
    write("enemies/healer/infect", .62, lambda t, r: liquid(t, r, 220) * .74 + .38 * voice(t, r, 185, -.37, .62), .43)
    write("enemies/vampire/rush", .36, lambda t, r: scrape(t, r, 330, 5250) + .3 * voice(t, r, 222, -.26, .31), .40)


def make_bosses():
    for name, base in [("guardian", 83), ("countess", 193), ("king", 70)]:
        folder = f"bosses/{name}"
        write(f"{folder}/intro", 1.25, lambda t, r: magic(t, r, base, name == "countess") + .35 * chain(t, r, 4, base * 5), .59)
        write(f"{folder}/phase", 1.39, lambda t, r: voice(t, r, base, -.16, .35) * .57 + .5 * magic(t, r, base * 1.51, False), .59)
        write(f"{folder}/death", 1.48, lambda t, r: voice(t, r, base * .93, -.33, .37) * .50 + .62 * debris(t, r, .76, 8), .56)
    cues = {
        "roar": (1.50, lambda t, r: howl(t, r, True) * .82 + .24 * chain(t, r, 5, 420)),
        "howl": (2.10, lambda t, r: howl(t, r, True)),
        "bite": (.37, lambda t, r: debris(t, r, .84, 5) + .66 * liquid(t, r, 181)),
        "claw": (.40, lambda t, r: blade(t, r, .96, .42) + .30 * debris(t, r, .68, 4)),
        "slam": (.57, lambda t, r: debris(t, r, 1.1, 9)),
        "charge": (.59, lambda t, r: voice(t, r, 83, .23, .56) * .65 + .72 * chain(t, r, 6, 505)),
        "energy": (.74, lambda t, r: magic(t, r, 90, False) + .56 * voice(t, r, 94, .34, .52)),
        "chains": (.74, lambda t, r: chain(t, r, 7, 585)),
        "death": (1.90, lambda t, r: voice(t, r, 77, -.48, .65) + .65 * debris(t, r, .96, 7)),
    }
    for name, (duration, recipe) in cues.items():
        write(f"bosses/cerberus/{name}", duration, recipe, .59 if name in {"roar", "howl", "death"} else .50)


def make_traps():
    edges = {"spikes": 1.0, "blade": .81, "axe": .59, "saw": .94, "arrow": .93, "pressure": .80}
    stones = {"collapse": .80, "block": .95, "crusher": 1.0}
    for name, edge in edges.items():
        folder = f"traps/{name}"
        write(f"{folder}/warn", .38, lambda t, r: chain(t, r, 3, 523 + edge * 532), .39)
        write(f"{folder}/active", .48, lambda t, r: blade(t, r, .92 - .47 * edge, edge) + (scrape(t, r, 630, 3920) * .65 if name == "saw" else .35 * chain(t, r, 3, 803)), .45)
    for name, mass in stones.items():
        folder = f"traps/{name}"
        write(f"{folder}/warn", .60, lambda t, r: scrape(t, r, 116, 1790) + .2 * chain(t, r, 4, 474), .36)
        write(f"{folder}/active", .77, lambda t, r: debris(t, r, mass, 9), .57)
    for name, base in [("flame", 182), ("blood", 137), ("poison", 323), ("rune", 224), ("hands", 98)]:
        folder = f"traps/{name}"
        write(f"{folder}/warn", .51,
              lambda t, r: magic(t, r, base, name in {"rune", "flame"}) * .52 + .37 * liquid(t, r, base), .35)
        write(f"{folder}/active", .64,
              lambda t, r: .66 * scrape(t, r, base, 2030 + base * 7) + .48 * (liquid(t, r, base) if name in {"blood", "poison"} else magic(t, r, base * .77, True)), .48)
    write("traps/reset", .35, lambda t, r: chain(t, r, 2, 596), .25)
    write("traps/impact", .39, lambda t, r: debris(t, r, .84, 4), .40)
    write("traps/bridge", .88, lambda t, r: debris(t, r, .73, 12) + .50 * scrape(t, r, 360, 3400), .55)
    write("traps/branch", .62, lambda t, r: debris(t, r, .42, 9) + .38 * scrape(t, r, 660, 5450), .48)


def make_interfaces_and_rooms():
    for name, notes, length, pace in [
        ("select", [50, 69], .22, .047), ("confirm", [52, 59], .34, .091),
        ("cancel", [58, 46], .37, .10), ("error", [47, 48], .38, .12),
        ("pause", [62, 50], .44, .11), ("resume", [48, 62], .49, .13),
        ("save", [50, 57, 62], .68, .15), ("rest", [45, 52, 57, 64], 1.27, .21),
        ("weapon", [45, 52, 60, 69], .97, .14), ("armor", [42, 49, 57, 64], .99, .14),
        ("technique", [48, 55, 60, 67], 1.06, .14), ("souls", [54, 61, 69], .49, .10),
        ("secret", [45, 51, 60], .92, .14), ("altar_open", [40, 47, 52], .62, .12),
    ]:
        write(f"ui/{name}", length, lambda t, r: arpeggio(t, r, notes, pace, name in {"weapon", "armor", "save", "pause"}), .23 if name in {"select", "cancel"} else .38)
    for rarity, notes in [("chest", [48, 55, 60]), ("chest_rare", [43, 55, 62, 70]),
                           ("chest_legendary", [45, 52, 60, 69, 76])]:
        write(f"interactions/{rarity}", 1.10, lambda t, r: chain(t, r, 3, 861) * .55 + .53 * arpeggio(t, r, notes, .135, True), .43)
    write("interactions/lever", .43, lambda t, r: chain(t, r, 3, 818) + .35 * debris(t, r, .69, 4), .42)
    write("interactions/gate", .94, lambda t, r: .57 * scrape(t, r, 185, 2330) + .56 * chain(t, r, 6, 530) + .41 * debris(t, r, .91, 7), .52)
    write("interactions/shortcut", 1.04, lambda t, r: .55 * chain(t, r, 5, 565) + .33 * arpeggio(t, r, [46, 53, 58], .14, True), .48)
    write("interactions/break", .43, lambda t, r: debris(t, r, .56, 8), .54)
    write("interactions/platform", .87, lambda t, r: chain(t, r, 7, 531) + .30 * scrape(t, r, 180, 960), .36)
    write("interactions/clasp", .28, lambda t, r: metal(t, r, 1160) * .65 + .26 * scrape(t, r, 600, 4200), .38)
    for theme, cues in {
        "forest": [
            ("crow", .89, lambda t, r: voice(t, r, 634, -.53, .60) * (.4 + .6 * np.sin(TAU * 2.7 * t) ** 4)),
            ("twig", .47, lambda t, r: debris(t, r, .32, 7)),
            ("whisper", 1.21, lambda t, r: .83 * scrape(t, r, 618, 4220) + .28 * voice(t, r, 181, -.32, .54)),
            ("bell", 1.80, lambda t, r: bronze(t, 147, r)),
        ],
        "village": [
            ("wood", 1.19, lambda t, r: scrape(t, r, 390, 2100) + .27 * voice(t, r, 118, .38, .42)),
            ("chain", .94, lambda t, r: chain(t, r, 6, 608)),
            ("murmer", 1.20, lambda t, r: voice(t, r, 217, -.26, .75) * .56 + .62 * scrape(t, r, 450, 2610)),
            ("thunder", 2.05, lambda t, r: noise(r, t.size, 32, 154) * envelope(t, .12, .66) *
             (.59 + .41 * np.cos(t * 7.64) ** 2) + .13 * grit(t, r, 185, 1250, 2.7)),
        ],
        "catacombs": [
            ("bubbles", .84, lambda t, r: liquid(t, r, 188)),
            ("breath", 1.65, lambda t, r: voice(t, r, 80, -.31, .74) * .65 + .46 * scrape(t, r, 118, 1850)),
            ("drip", .76, lambda t, r: liquid(t, r, 416) * envelope(t, .008, .63)),
        ],
        "cathedral": [
            ("bell", 2.17, lambda t, r: bronze(t, 99, r)),
            ("gears", 1.24, lambda t, r: chain(t, r, 9, 441) + .34 * debris(t, r, .75, 6)),
            ("weight", 1.23, lambda t, r: debris(t, r, .86, 8) + .12 * chain(t, r, 4, 728)),
        ],
    }.items():
        for name, length, recipe in cues:
            write(f"ambience/{theme}/{name}", length, recipe, .22)
    write("ambience/sanctuary", 1.53, lambda t, r: .61 * choir(t, 98, r) + .37 * choir(t, 147, r, True), .31)


if __name__ == "__main__":
    make_characters()
    make_enemies()
    make_bosses()
    make_traps()
    make_interfaces_and_rooms()
