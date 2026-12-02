"""Render original music and foley for DARK KNIGHT with NumPy."""

import numpy as np

from build_stage9_music import ROOT, TAU, Track, bowed, bronze, choir, drum, envelope, hz, noise, pipes, until, write_wav
from build_stage9_sfx import blade, chain, debris, grit, liquid, magic, metal, scrape, voice, write


MENUS = {
    "menu": (64, [38, 34, 41, 33, 38, 36, 34, 33], [69, 65, 64, 62, 69, 72, 70, 61], "organ"),
    "selection": (74, [45, 43, 41, 40, 45, 38, 41, 40], [57, 60, 64, 62, 69, 65, 64, 56], "lute"),
    "map": (54, [37, 36, 35, 32, 37, 31, 34, 36], [61, 67, 63, 59, 68, 55, 58, 60], "whisper"),
    "rest": (57, [38, 41, 36, 34, 38, 43, 34, 33], [65, 69, 67, 65, 62, 70, 69, 64], "lute"),
    "prologue": (51, [33, 34, 29, 31, 33, 38, 34, 28], [57, 58, 60, 55, 64, 62, 58, 56], "strings"),
}


def menu_scores():
    for index, (name, (tempo, roots, motif, color)) in enumerate(MENUS.items()):
        rng = np.random.default_rng(1206 + index)
        beat = 60 / tempo
        bar = 4 * beat
        track = Track(len(roots) * bar, rng)
        for i, (root, note) in enumerate(zip(roots, motif)):
            at = i * bar
            held = until(bar + .62)
            bass = pipes(held, hz(root), rng, color == "whisper") if color in {"organ", "whisper"} else bowed(held, hz(root), rng)
            track.put(at - .24, bass, .16, -.24)
            third = 4 if name == "rest" and i in {1, 4} else 3
            track.put(at - .16, choir(held, hz(root + 12 + third), rng), .13, .30)
            track.put(at + .23, bowed(until(bar * .92), hz(root + 19), rng), .083, -.35)
            if color == "whisper":
                t = until(2.58)
                whisper = scrape(t, rng, 630, 2930) * (.27 + .73 * np.sin(TAU * 1.2 * t) ** 4)
                track.put(at + .40, whisper + .26 * voice(t, rng, 175 + 9 * i, -.34, .46), .04, (-1)**i * .72)
            lead = bowed if color == "strings" else bronze
            for offset, lead_note in [(1.0, note), (2.55, note - (5 if i % 2 == 0 else 2))]:
                t = until(1.7 if color == "lute" else 2.48)
                melody = bronze(t, hz(lead_note), rng, True) if color == "lute" else lead(t, hz(lead_note), rng)
                track.put(at + beat * offset, melody, .11, .17)
        write_wav(ROOT / "music" / "menus" / f"{name}.wav", track.room(.76))

    for name, notes, length, step in [
        ("defeat", [53, 49, 45, 38], 3.2, .37),
        ("victory", [43, 50, 58, 62, 67], 4.8, .48),
    ]:
        rng = np.random.default_rng(1541 + len(notes))
        track = Track(length, rng)
        for i, note in enumerate(notes):
            at = i * step
            t = until(length - at - .05)
            track.put(at, bronze(t, hz(note), rng), .17, .35 * (-1)**i)
            track.put(at + .06, choir(until(length - at - .10), hz(note - 12), rng), .13, -.17)
        tail = envelope(until(length), .014, .78)
        write_wav(ROOT / "music" / "stingers" / f"{name}.wav", track.room(.52) * tail[:, None])


def future_scores():
    profiles = {
        "wrath": ((31, 34, 30, 33, 31, 39, 32, 30), (55, 58, 54, 60, 55, 63, 56, 54), 114, 3.5),
        "heresy": ((36, 35, 32, 30, 36, 33, 37, 35), (60, 59, 56, 66, 67, 57, 61, 59), 69, 4),
    }
    for index, (theme, (roots, motif, tempo, beats)) in enumerate(profiles.items()):
        for boss in (False, True):
            rng = np.random.default_rng(1789 + index + 28 * boss)
            beat = 60 / (tempo + 19 * boss)
            bar = beat * beats
            count = 16 if boss else 8
            tracks = [Track(count * bar, rng) for _ in range(3)]
            bed, tension, fury = tracks
            for i in range(count):
                at = i * bar
                root = roots[i % 8] + (5 if i >= 8 else 0) - 2 * boss
                note = motif[(i + 2 * boss) % 8] + (5 if i >= 8 else 0)
                held = until(bar + .70)
                bed.put(at - .21, pipes(held, hz(root), rng, index == 1), .19, -.15)
                bed.put(at - .08, choir(held, hz(root + (18 if index else 19)), rng), .25 if boss else .14, .36)
                bed.put(at + .40, bowed(until(bar * .80), hz(note), rng), .18, -.31)
                if index == 0 or boss:
                    bed.put(at, drum(until(1.16), rng, -7 + index * 5), .23 if boss else .16)
                for j, offset in enumerate((0, .75, 1.50, 2.50, beats - .25)):
                    n = root + (12, 18, 15, 19, 13)[j]
                    t = until(.46 + beat * .37)
                    tone = pipes(t, hz(n), rng, True) if index else bowed(t, hz(n), rng)
                    tension.put(at + offset * beat, tone, .16, .39 * (-1)**j)
                    if index == 0 or j % 2 == 0:
                        fury.put(at + offset * beat, drum(until(.78), rng, j * 3), .27 if j == 0 else .18, -.20)
                fury.put(at + .12, choir(until(bar * .97), hz(note + 12), rng), .24, .38)
                if index or boss:
                    fury.put(at + 1.0, bronze(until(2.8), hz(root + 12), rng), .18, -.35)
            names = ("score", "rise", "fury") if boss else ("score", "tension", "combat")
            for name, track, wet in zip(names, tracks, (.59, .49, .38)):
                folder = "bosses" if boss else "circles"
                write_wav(ROOT / "music" / folder / theme / f"{name}.wav", track.room(wet))

        rng = np.random.default_rng(7654 + index)
        field = Track(32, rng)
        n = len(field.samples)
        low = noise(rng, n, 29, 160 + 33 * index)
        air = noise(rng, n, 440, 2800 - index * 350)
        modulation = .65 + .24 * np.cos(np.arange(n) / n * TAU * 3)
        for i in range(2):
            field.samples[:, i] = modulation * (.030 * np.roll(low, i * 191) + .018 * np.roll(air, i * 71))
        for at in rng.uniform(0, 32, 43):
            t = until(.8)
            field.put(at, grit(t, rng, 180 + index * 930, 1700 + 2200 * index, 8), .025, rng.uniform(-.8, .8))
        write_wav(ROOT / "ambience" / theme / "bed.wav", field.room(.45))


def foot(t, rng, material, rael, running):
    body = drum(t, rng, 12 if rael else -7) * (.48 if running else .34)
    if material == "water":
        face = liquid(t, rng, 280 if rael else 154) + .24 * grit(t, rng, 850, 4900, 18)
    elif material == "metal":
        face = .60 * chain(t, rng, 2, 1050 if rael else 680)
    elif material == "wood":
        face = .62 * debris(t, rng, .43, 2) + .19 * voice(t, rng, 177, -.31, .21)
    elif material == "dirt":
        face = .66 * grit(t, rng, 420, 4400, 17) + .34 * debris(t, rng, .35, 4)
    else:
        face = .66 * debris(t, rng, .73, 3) + .22 * grit(t, rng, 710, 2250, 24)
    return body + face + .11 * metal(t, rng, 1950 if rael else 860)


def heroes():
    for hero, rael in [("azrael", True), ("kael", False)]:
        prefix = f"characters/{hero}"
        body, edge = ((.43, .95) if rael else (.64, .59))
        for material in ("stone", "dirt", "wood", "metal", "water"):
            for mode, running in [("walk", False), ("run", True)]:
                write(f"{prefix}/steps/{material}/{mode}", .24, lambda t, r: foot(t, r, material, rael, running), .40 if running else .28)
        for i in range(3 if rael else 4):
            write(f"{prefix}/combo_{i+1}", .24 + i * .035,
                  lambda t, r: blade(t, r, body + i * .10, edge - i * .09), .52 + i * .037)
        write(f"{prefix}/charged", .54, lambda t, r: blade(t, r, .82, edge) + .31 * magic(t, r, 143 + 75 * rael, rael), .65)
        write(f"{prefix}/charge", .78, lambda t, r: scrape(t, r, 450 + 1100 * rael, 4200) + .36 * magic(t, r, 98 + rael * 79, rael), .42)
        for cue, duration, recipe in [
            ("dash", .31, lambda t, r: .82 * scrape(t, r, 350 + 450 * rael, 3500) + .4 * foot(t, r, "dirt", rael, True)),
            ("crouch", .31, lambda t, r: .63 * scrape(t, r, 280, 2700) + .30 * chain(t, r, 2, 590 + rael * 265)),
            ("guard", .35, lambda t, r: .60 * chain(t, r, 2, 611 + rael * 470) + .29 * scrape(t, r, 440, 3400)),
            ("block", .38, lambda t, r: .66 * metal(t, r, 777 + rael * 521) + .38 * debris(t, r, .72, 3)),
            ("recharge", 1.18, lambda t, r: .67 * magic(t, r, 91 + rael * 54, rael) + .43 * voice(t, r, 116 + rael * 43, .22, .31)),
            ("drink", .72, lambda t, r: .47 * chain(t, r, 3, 1120 + rael * 281) + .61 * liquid(t, r, 96 + rael * 77)),
            ("heal", 1.0, lambda t, r: .48 * choir(t, 136 + rael * 26, r) + .44 * bronze(t, 183 + rael * 71, r)),
            ("ward", .97, lambda t, r: .65 * metal(t, r, 927 + rael * 281) + .55 * magic(t, r, 139 + rael * 34, True)),
            ("soul", .65, lambda t, r: .55 * choir(t, 176 + rael * 76, r) + .58 * magic(t, r, 231 + rael * 56, rael)),
        ]:
            write(f"{prefix}/{cue}", duration, recipe, .49 if cue == "block" else .36)
    for cue, root, sharp in [("soul_cut", 116, False), ("reaper_storm", 158, True), ("judgement", 75, False),
                              ("shadow_cut", 179, True), ("steel_dance", 267, True), ("blood_moon", 91, True)]:
        for phase, duration, recipe in [
            ("gather", .29 if sharp else .56, lambda t, r: .52 * magic(t, r, root, sharp) + .43 * scrape(t, r, root * 2, 3700)),
            ("travel", .43, lambda t, r: .59 * blade(t, r, .42, .91 if sharp else .43) + .46 * magic(t, r, root * 1.8, sharp)),
            ("contact", .43, lambda t, r: .64 * debris(t, r, .61, 3) + .53 * magic(t, r, root * .81, sharp)),
            ("fade", .47, lambda t, r: .43 * choir(t, root * 1.43, r) + .43 * grit(t, r, root * 4, 2650, 15)),
        ]:
            write(f"powers/{cue}/{phase}", duration, recipe, .47 if phase == "contact" else .31)


def creatures():
    for i, name in enumerate(["skeleton", "vampire", "zombie", "werewolf", "healer"]):
        root = [241, 196, 92, 103, 142][i]
        for cue, duration, contour in [("spawn", .75, .33), ("hurt", .38, -.32), ("chase", .51, .16)]:
            def creature(t, r):
                if name == "skeleton":
                    return debris(t, r, .27, 8) + .43 * chain(t, r, 5, root * 4)
                return voice(t, r, root, contour, [.1, .42, .68, .76, .50][i]) + .30 * scrape(t, r, root * 2, 1900 + i * 280)
            write(f"enemies/{name}/{cue}", duration, creature, .31 if cue == "spawn" else .40)

    for index, (name, root) in enumerate([("guardian", 109), ("countess", 82), ("cerberus", 65), ("king", 137),
                                         ("wrath", 77), ("heresy", 119), ("ossuary", 179), ("alpha", 98)]):
        def body(t, r, contour):
            if name in {"guardian", "heresy"}:
                return .62 * choir(t, root, r) + .34 * scrape(t, r, 490, 3200)
            if name in {"king", "countess", "ossuary"}:
                return .58 * chain(t, r, 6, root * 5) + .48 * voice(t, r, root, contour, .57)
            return .70 * voice(t, r, root, contour, .77) + .49 * voice(t, r, root * 1.42, -contour, .56)
        cues = [
            ("step", .45, lambda t, r: .45 * body(t, r, -.22) + .67 * debris(t, r, .67 + index * .035, 4)),
            ("sweep", .43, lambda t, r: .72 * blade(t, r, .58 + index * .042, .72 - index * .03) + .43 * body(t, r, .14)),
            ("cast", .80, lambda t, r: .56 * body(t, r, .31) + .65 * magic(t, r, root * 1.36, index >= 3)),
            ("burst", .69, lambda t, r: .52 * body(t, r, -.2) + .65 * magic(t, r, root * .79, index >= 2)),
            ("slam", .92, lambda t, r: .74 * debris(t, r, .94, 10) + .46 * body(t, r, -.33)),
            ("hurt", .45, lambda t, r: .72 * body(t, r, -.29) + .36 * grit(t, r, 220, 1850, 13)),
            ("guard", .47, lambda t, r: .54 * body(t, r, .14) + .65 * metal(t, r, 643 + index * 131)),
            ("intro", 1.56, lambda t, r: .62 * body(t, r, .27) + .40 * bronze(t, root, r)),
            ("phase", 1.28, lambda t, r: .67 * body(t, r, .39) + .45 * drum(t, r, -9 + index * 2)),
            ("death", 1.66, lambda t, r: .71 * body(t, r, -.54) + .48 * debris(t, r, .91, 7)),
        ]
        existing = {"guardian": {"intro", "phase", "death"}, "countess": {"intro", "phase", "death"},
                    "king": {"intro", "phase", "death"}, "cerberus": {"slam", "death"}}
        for cue, duration, recipe in cues:
            if cue not in existing.get(name, set()):
                write(f"bosses/{name}/{cue}", duration, recipe, .56 if cue in {"intro", "slam", "death"} else .44)

    for name, root in [("fire", 173), ("venom", 269), ("night", 84)]:
        write(f"bosses/cerberus/{name}", .82,
              lambda t, r: .46 * voice(t, r, root * .68, -.34, .74) +
              .66 * (liquid(t, r, root) if name == "venom" else scrape(t, r, root * 3, 3450)), .51)


def world():
    for cue, duration, recipe in [
        ("combat/armor", .37, lambda t, r: .62 * metal(t, r, 1130) + .46 * debris(t, r, .73, 3)),
        ("combat/clash", .42, lambda t, r: .80 * metal(t, r, 1720) + .32 * chain(t, r, 3, 1170)),
        ("combat/stone", .39, lambda t, r: debris(t, r, .81, 6) + .33 * metal(t, r, 1540)),
        ("interactions/portal_open", 1.12, lambda t, r: .55 * choir(t, 92, r) + .52 * magic(t, r, 157, False)),
        ("interactions/portal_travel", .91, lambda t, r: .58 * scrape(t, r, 310, 4200) + .61 * magic(t, r, 173, True)),
        ("ambience/local/fire", 1.30, lambda t, r: .72 * scrape(t, r, 290, 2240) + .25 * debris(t, r, .28, 11)),
        ("ambience/local/water", 1.36, lambda t, r: .61 * scrape(t, r, 380, 3900) + .48 * liquid(t, r, 254)),
        ("ambience/local/chain", 1.21, lambda t, r: .57 * chain(t, r, 5, 560) + .19 * scrape(t, r, 430, 2680)),
        ("ambience/local/scream", 1.59, lambda t, r: .60 * voice(t, r, 291, -.40, .52) + .31 * choir(t, 129, r)),
        ("ambience/local/lava", 1.68, lambda t, r: .65 * liquid(t, r, 97) + .47 * scrape(t, r, 182, 1170)),
        ("ui/setting", .26, lambda t, r: .38 * metal(t, r, 846) + .45 * bronze(t, 234, r, True)),
        ("ui/map", .31, lambda t, r: .44 * metal(t, r, 673) + .37 * magic(t, r, 155, False)),
        ("ui/purchase", .57, lambda t, r: .50 * chain(t, r, 4, 1550) + .43 * bronze(t, 294, r, True)),
        ("ui/unlock", 1.30, lambda t, r: .50 * chain(t, r, 5, 840) + .57 * bronze(t, 196, r)),
    ]:
        write(cue, duration, recipe, .54 if cue.startswith("combat/") else .33)
    for kind, mass in [("saw", .38), ("blade", .56), ("axe", .69), ("collapse", .88), ("block", .92),
                       ("crusher", 1.0), ("spikes", .62), ("arrow", .36), ("pressure", .66), ("rune", .49),
                       ("hands", .64), ("blood", .67), ("poison", .55), ("flame", .81), ("guillotine", .91)]:
        write(f"traps/{kind}/impact", .38 + .22 * mass,
              lambda t, r: .65 * debris(t, r, mass, 5) +
              .54 * (liquid(t, r, 150 + mass * 150) if kind in {"blood", "poison"} else metal(t, r, 1340 - mass * 500)), .47)
    write("traps/guillotine/warn", .47, lambda t, r: chain(t, r, 3, 595) + .28 * scrape(t, r, 340, 1700), .38)
    write("traps/guillotine/active", .50, lambda t, r: .64 * blade(t, r, .91, .68) + .45 * debris(t, r, .76, 5), .51)


if __name__ == "__main__":
    menu_scores()
    future_scores()
    heroes()
    creatures()
    world()
