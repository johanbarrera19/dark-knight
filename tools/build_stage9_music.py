"""Render the original Dark Knight score and its synchronized stereo stems."""

from pathlib import Path
import sys
import wave

import numpy as np

ROOT = Path(__file__).resolve().parents[1] / "Assets" / "audio"
RATE = 24000
TAU = 2 * np.pi

# Chords are voiced at their written octave. Each melody entry is
# (bar, beat, MIDI note, length in beats).
LEVELS = {
    "forest": (
        58, 4, "strings",
        [(38, 53, 57, 64), (38, 53, 57, 60), (34, 50, 57, 65), (34, 53, 57, 62),
         (43, 55, 58, 62), (43, 50, 58, 65), (33, 52, 57, 62), (33, 52, 55, 61)],
        [(0, 1, 69, 2.7), (1, 2, 65, 1.7), (2, 1, 64, 2.4), (3, 2, 62, 1.8),
         (4, 1, 70, 2.6), (5, 2, 69, 1.6), (6, 1, 64, 2.8), (7, 2, 61, 1.6)],
    ),
    "village": (
        68, 4, "lute",
        [(45, 52, 57, 60), (45, 53, 58, 64), (41, 53, 57, 60), (41, 53, 60, 64),
         (36, 51, 55, 62), (36, 51, 55, 63), (40, 52, 56, 62), (40, 50, 56, 65)],
        [(0, .5, 69, 1.0), (0, 2, 72, .8), (1, .75, 70, 1.6), (2, 1, 76, 1.3),
         (3, 1.5, 74, 1.2), (4, .5, 67, .7), (4, 2, 75, 1.4), (5, 1.5, 74, 1.2),
         (6, .5, 71, 1.2), (7, 2, 68, 1.7)],
    ),
    "catacombs": (
        63, 3.5, "horn",
        [(37, 49, 55, 61), (37, 49, 52, 62), (38, 50, 53, 62), (38, 53, 56, 64),
         (32, 44, 52, 58), (32, 47, 54, 59), (43, 49, 55, 61), (44, 51, 56, 62)],
        [(0, 1, 55, 1.0), (1, 2, 52, 1.1), (2, 1, 62, 1.3), (3, 2, 56, 1.2),
         (4, .5, 58, 1.8), (6, 1, 55, 1.1), (7, 2, 51, 1.1)],
    ),
    "cathedral": (
        64, 4, "bell",
        [(36, 51, 55, 60), (36, 50, 55, 63), (32, 48, 55, 60), (32, 51, 55, 58),
         (41, 48, 56, 60), (41, 53, 56, 62), (43, 50, 55, 59), (43, 53, 59, 63)],
        [(0, 1, 60, 2.8), (1, 2, 67, 1.5), (2, 1, 68, 2.8),
         (4, 1, 65, 2.4), (5, 2, 63, 1.7), (6, 1, 62, 2.4), (7, 2, 59, 1.6)],
    ),
}

BOSSES = {
    "forest": (
        74, 4, "bell",
        [(38, 53, 57, 62), (38, 53, 57, 64), (43, 50, 58, 67), (43, 53, 58, 62),
         (34, 53, 58, 65), (34, 50, 57, 62), (33, 52, 57, 61), (45, 55, 61, 64)],
        [(0, 0, 74, 2.5), (1, 1, 69, 2.3), (2, 0, 70, 2.4), (3, 2, 67, 1.5),
         (4, 0, 77, 2.5), (5, 1, 74, 2.1), (6, 0, 76, 2.2), (7, 2, 73, 1.5)],
    ),
    "village": (
        106, 3, "strings",
        [(45, 52, 57, 60), (45, 52, 57, 65), (46, 53, 58, 62), (46, 53, 60, 65),
         (41, 53, 57, 64), (38, 50, 53, 62), (40, 52, 56, 59), (40, 50, 56, 65)],
        [(0, 0, 81, .8), (0, 1, 76, .7), (0, 2, 84, .8), (1, .4, 77, 1.5),
         (2, 0, 82, .85), (2, 1, 77, .75), (2, 2, 86, .8), (3, .5, 84, 2.0),
         (4, 0, 81, .65), (4, .7, 84, .7), (4, 1.5, 88, 1.2), (5, 0, 86, 2.2),
         (6, 0, 83, .9), (6, 1.25, 80, 1.6), (7, .25, 77, .9), (7, 1.4, 80, 1.5)],
    ),
    "catacombs": (
        102, 3.5, "horn",
        [(37, 49, 55, 61), (37, 49, 52, 62), (38, 50, 56, 62), (38, 50, 53, 64),
         (32, 44, 54, 59), (43, 49, 55, 62), (37, 49, 55, 64), (44, 51, 56, 62)],
        [(0, 0, 49, 1.5), (0, 2, 55, 1.1), (1, 0, 52, 1.9), (2, 0, 50, 1.4),
         (2, 2, 56, 1.2), (3, 0, 64, 1.15), (3, 1.5, 62, 1.6), (4, 0, 59, 2),
         (5, .5, 61, 1.8), (6, 0, 67, 1.25), (6, 2, 64, 1.3), (7, 0, 62, 2.3)],
    ),
    "cathedral": (
        85, 4, "horn",
        [(36, 48, 55, 63), (36, 51, 55, 62), (32, 48, 56, 63), (32, 51, 56, 60),
         (41, 53, 56, 60), (41, 53, 56, 63), (43, 50, 55, 59), (43, 53, 59, 62)],
        [(0, 0, 60, 2.7), (1, .75, 67, 2.7), (2, 0, 68, 2.9), (3, .75, 72, 2.6),
         (4, 0, 77, 2.3), (5, 0, 75, 2.9), (6, 0, 74, 2.4), (7, 1, 71, 2.7)],
    ),
}

BOSS_BRIDGES = {
    "forest": (
        [(34, 53, 58, 65), (34, 53, 60, 65), (36, 51, 55, 62), (36, 55, 60, 63),
         (43, 53, 58, 65), (40, 55, 58, 64), (33, 52, 57, 62), (33, 52, 58, 61)],
        [(0, .5, 77, 2.5), (1, 1, 74, 2.4), (2, .5, 75, 2.8), (3, 2, 72, 1.7),
         (4, 0, 70, 2.7), (5, 1, 76, 2.3), (6, 1, 74, 2.1), (7, 2, 73, 1.6)],
    ),
    "village": (
        [(38, 53, 57, 62), (38, 53, 57, 65), (41, 53, 60, 64), (41, 53, 59, 64),
         (46, 53, 58, 65), (43, 50, 58, 62), (40, 55, 59, 65), (40, 56, 62, 65)],
        [(0, 0, 86, 1.3), (0, 1.7, 84, 1.2), (1, .5, 81, 1.6), (2, 0, 89, 1.2),
         (2, 1.5, 88, 1.4), (3, 0, 83, .6), (3, .75, 84, .6), (3, 1.5, 76, 1.2),
         (4, .3, 82, 1.7), (5, .4, 79, 1.9), (6, 0, 83, 1.3), (7, .6, 80, 1.4)],
    ),
    "catacombs": (
        [(32, 44, 54, 59), (32, 47, 54, 58), (31, 43, 49, 58), (31, 46, 55, 61),
         (38, 50, 56, 64), (38, 53, 62, 68), (37, 49, 55, 62), (44, 51, 58, 63)],
        [(0, 0, 54, 1.7), (0, 2.5, 59, .8), (1, .5, 58, 1.7), (2, .5, 49, 1.3),
         (3, 0, 55, 2.2), (4, 0, 68, 1.3), (4, 2, 64, 1.2), (5, .5, 62, 1.6),
         (6, 0, 61, 1.2), (6, 1.5, 67, 1.5), (7, .5, 63, 1.4)],
    ),
    "cathedral": (
        [(39, 51, 55, 62), (39, 50, 58, 63), (44, 48, 56, 67), (44, 51, 60, 68),
         (41, 53, 56, 60), (41, 53, 60, 65), (43, 50, 59, 63), (43, 53, 59, 62)],
        [(0, 0, 75, 2.8), (1, .5, 70, 2.9), (2, 0, 72, 2.8), (3, .5, 80, 2.8),
         (4, 0, 77, 2.9), (5, .5, 72, 2.8), (6, 0, 75, 2.5), (7, .5, 71, 2.9)],
    ),
}


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def until(seconds):
    return np.arange(round(RATE * seconds)) / RATE


def smooth(a):
    a = np.clip(a, 0, 1)
    return a * a * (3 - 2 * a)


def envelope(t, attack, release):
    return smooth(t / attack) * smooth((t.size / RATE - t) / release)


def noise(rng, size, low, high):
    frequencies = np.fft.rfftfreq(size, 1 / RATE)
    band = (frequencies / (frequencies + low)) ** 2 / (1 + (frequencies / high) ** 4)
    wave = np.fft.irfft(np.fft.rfft(rng.standard_normal(size)) * band, size)
    return wave / max(0.001, wave.std())


def bowed(t, freq, rng):
    sound = np.zeros(t.size)
    for cents in [-11, 0, 8]:
        base = TAU * t * freq * (2 ** (cents / 1200))
        base += freq / 500 * np.sin(TAU * (4.5 + cents * .055) * t + rng.uniform(0, TAU))
        for h in range(1, min(18, int(9500 / freq))):
            body = .44 + .65 * np.exp(-((freq * h - 465) / 310) ** 2)
            rasp = .80 + .20 * np.sin(TAU * .36 * t + h * .7 + cents)
            sound += np.sin(base * h + rng.uniform(0, TAU)) * body * rasp / h ** 1.18
    return (sound / 3 + .023 * noise(rng, t.size, 530, 4600)) * envelope(t, .24, .38)


def choir(t, freq, rng, bright=False):
    sound = np.zeros(t.size)
    vowel = (640, 1270, 2450) if bright else (360, 850, 2280)
    for cents in [-13, -4, 4, 13]:
        phase = TAU * t * freq * 2 ** (cents / 1200)
        phase += freq / 430 * np.sin(TAU * (4.1 + cents * .062) * t + rng.uniform(0, TAU))
        for h in range(1, min(24, int(8200 / freq))):
            tone = freq * h
            body = .18 + .65 * np.exp(-((tone - vowel[0]) / 180) ** 2)
            body += .35 * np.exp(-((tone - vowel[1]) / 250) ** 2)
            body += .18 * np.exp(-((tone - vowel[2]) / 380) ** 2)
            sound += np.sin(phase * h + rng.uniform(0, TAU)) * body / h ** .85
    breath = .036 * noise(rng, t.size, 620, 3300)
    return (sound / 3 + breath) * envelope(t, .43, .53)


def horn(t, freq):
    phase = TAU * t * freq + .13 * np.sin(t * 19)
    low = np.sin(phase) * .57
    for h in range(2, 9):
        low += np.sin(phase * h + .3 * h) * (.62 / h ** .9) * (1 - .25 * np.exp(-t * 2))
    return low * envelope(t, .13, .27)


def pipes(t, freq, rng, harsh=False):
    phase = TAU * freq * t + .018 * np.sin(TAU * 4.1 * t)
    stops = ((.5, .27), (1, .54), (2, .18), (3, .09), (4, .043), (6, .024))
    air = .014 * noise(rng, len(t), 380, 2400)
    organ = sum(a * np.sin(phase * ratio + rng.uniform(0, TAU)) for ratio, a in stops)
    if harsh:
        organ += .13 * np.sin(phase * 1.49 + .47 * np.sin(TAU * 2.17 * t))
    return (organ + air) * envelope(t, .12, .37)


def bronze(t, freq, rng, plucked=False):
    ratios = [1, 2, 3.01, 4.023, 5.08, 6.18] if plucked else [.503, 1, 1.196, 1.515, 2.037, 2.641, 3.733, 5.39]
    tones = np.zeros(t.size)
    for i, partial in enumerate(ratios):
        decay = (1.45 if plucked else 2.75) / (1 + .33 * i)
        tones += np.sin(TAU * freq * partial * t + rng.uniform(0, TAU)) * np.exp(-t / decay) / (1 + .51 * i)
    transient = noise(rng, t.size, 740, 5400) * np.exp(-t * 87) * .14
    return (tones * .53 + transient) * envelope(t, .009, .29)


def drum(t, rng, depth=.0):
    phase = TAU * ((43 + depth) * t + 1.02 * (1 - np.exp(-t * 31)))
    fundamental = np.sin(phase) * np.exp(-t * 5.8) * .64
    head = np.sin(2.08 * phase + .6 * np.sin(phase)) * np.exp(-t * 10) * .20
    stick = noise(rng, t.size, 230, 2650) * np.exp(-t * 24) * .28
    return (fundamental + head + stick) * envelope(t, .008, .10)


def write_wav(path, signal):
    path.parent.mkdir(parents=True, exist_ok=True)
    channels = 1 if signal.ndim == 1 else signal.shape[1]
    with wave.open(str(path), "wb") as file:
        file.setparams((channels, 2, RATE, signal.shape[0], "NONE", "not compressed"))
        assert np.max(np.abs(signal)) < .98, path
        file.writeframes(np.round(signal * 32767).astype("<i2").tobytes())


class Track:
    def __init__(self, length, rng):
        self.samples = np.zeros((round(length * RATE), 2), dtype=np.float32)
        self.rng = rng

    def put(self, at, sound, level, pan=0):
        indices = (round(at * RATE) + np.arange(sound.size)) % self.samples.shape[0]
        image = np.sqrt([.5 - .5 * pan, .5 + .5 * pan])
        self.samples[indices] += (sound * level)[:, None] * image

    def room(self, wet):
        # Circular taps put the decay back at the start of the same loop.
        # Tone-dependent decay softens reflections and keeps room tails out of combat transients.
        room = np.zeros_like(self.samples)
        softened = sum(np.roll(self.samples, i, axis=0) for i in [0, 2, 6, 15, 38]) * .20
        for delay, gain, stereo in [(17, .30, False), (37, .24, True), (61, .17, True),
                                    (97, .13, False), (153, .10, True), (229, .08, False),
                                    (317, .064, True), (436, .047, False), (581, .033, True),
                                    (806, .026, False), (1093, .018, True)]:
            room += np.roll(softened[:, ::-1] if stereo else softened, round(delay * RATE / 1000), axis=0) * gain
        return self.samples + wet * room


def instrument(name, t, pitch, rng):
    if name == "strings":
        return bowed(t, pitch, rng)
    if name in {"lute", "bell"}:
        return bronze(t, pitch, rng, name == "lute")
    return horn(t, pitch)


def arrange(theme, score, is_boss, seed):
    tempo, beats, lead, chords, melody = score
    if is_boss:
        bridge, answer = BOSS_BRIDGES[theme]
        melody = melody + [(bar + len(chords), offset, note, length) for bar, offset, note, length in answer]
        chords = chords + bridge
    rng = np.random.default_rng(seed)
    beat = 60 / tempo
    bar = beat * beats
    tracks = [Track(bar * len(chords), rng) for _ in range(3)]
    bed, tension, combat = tracks
    for step, chord in enumerate(chords):
        at = step * bar
        bass, third, fifth, top = chord
        t = until(bar * 1.20)
        dark_choir = theme in {"catacombs", "cathedral"}
        bed.put(at - .34, bowed(t, hz(bass), rng), .21 if not is_boss else .23, -.31)
        bed.put(at - .19, bowed(t, hz(third), rng), .10, .37)
        bed.put(at - .26, choir(t, hz(fifth - (12 if dark_choir else 0)), rng), .16 if dark_choir else .10, -.12)
        bed.put(at - .14, choir(t, hz(top), rng, theme == "village"), .12 if is_boss else .082, .36)
        if theme == "cathedral":
            bed.put(at - .24, pipes(t, hz(bass), rng), .14 if is_boss else .18, .02)
            tension.put(at + .13, pipes(t, hz(third), rng), .10, -.24)
        if is_boss or theme in {"catacombs", "cathedral"}:
            bed.put(at, drum(until(1.05), rng, -8 if theme == "catacombs" else 5),
                    .24 if is_boss else .106, -.07)
        if step % 2 == 0 and theme in {"forest", "cathedral"}:
            bed.put(at + .25, bronze(until(3.6), hz(bass + 12), rng), .13, .31)

        pattern = [0, .75, 1.5, 2.5] if beats == 3.5 else [0, .5, 1.5, 2.5]
        if beats == 4:
            pattern.append(3.5)
        if theme == "forest" and not is_boss:
            pattern = [0, 1.5, 2.5]
        for index, offset in enumerate(pattern):
            pan = [-.43, .28, -.12, .38][index % 4]
            note = [bass + 12, fifth, top - 12, third, fifth][index]
            if theme in {"catacombs", "cathedral"}:
                ostinato = horn(until(.59 * beat + .23), hz(note - 12))
            else:
                ostinato = bowed(until(.56 * beat + .22), hz(note), rng)
            tension.put(at + offset * beat + .016 * (index % 2), ostinato, .13, pan)
            if theme == "village":
                tension.put(at + offset * beat, bronze(until(.82), hz(note + 12), rng, True), .070, -pan)
        if is_boss:
            tension.put(at - .18, choir(t, hz(top + (12 if theme == "village" else 0)), rng, theme == "village"), .22, .34)
            tension.put(at + bar * .42, drum(until(.82), rng, -4), .185, .04)
        else:
            tension.put(at + .37, choir(t, hz(top), rng), .125, .27)
        accents = [0, 1.5, 2.5, 3.25] if theme == "catacombs" else [0, 1.18, beats - .50]
        if is_boss and theme == "village":
            accents = [0, .90, 1.65, 2.5]
        for i, offset in enumerate(accents):
            strength = .28 if i == 0 else .165
            if is_boss and theme == "catacombs":
                strength *= 1.20
            combat.put(at + offset * beat, drum(until(.92), rng, -5 + i * 8), strength, .23 * (-1)**i)
        attack_length = .75 if is_boss else .59
        combat.put(at + .39 * beat, horn(until(beat * attack_length + .25), hz(bass + 12)), .185, -.35)
        combat.put(at + beat * (beats - 1.04), horn(until(.75 * beat + .25), hz(third + 12)), .153, .33)
        if theme == "cathedral":
            combat.put(at + bar * .42, pipes(until(bar * .62), hz(fifth), rng), .13, .21)
        if is_boss and theme in {"catacombs", "cathedral"}:
            combat.put(at + .07, choir(until(bar * .90), hz(fifth), rng), .24, -.24)
        if is_boss and theme in {"forest", "cathedral"} and step % 2 == 0:
            combat.put(at + .27, bronze(until(2.5), hz(top), rng), .128, .45)

    for phrasing, (step, offset, note, length) in enumerate(melody):
        duration = beat * length + (.61 if lead in {"bell", "lute"} else .27)
        at = step * bar + offset * beat
        line = instrument(lead, until(duration), hz(note), rng)
        bed.put(at, line, .185 if not is_boss else .216, -.18 if theme == "village" else .25)
        if theme == "village" and is_boss:
            tension.put(at + .10, bowed(until(duration), hz(note - 12), rng), .122, .46)
        if is_boss and phrasing % 2 == 0:
            combat.put(at + .02, horn(until(duration), hz(note - 12)), .111, -.43)
    names = ["score", "rise", "fury"] if is_boss else ["score", "tension", "combat"]
    for name, stem, wet in zip(names, tracks, [.60, .48, .35]):
        signal = stem.room(wet)
        print(theme, "boss" if is_boss else "level", name, round(np.max(np.abs(signal)), 3))
        path = ROOT / "music" / ("bosses" if is_boss else "circles") / theme / f"{name}.wav"
        write_wav(path, signal * .86)


def ambience(theme, index):
    rng = np.random.default_rng(590 + index)
    field = Track(42.0 + index * 2, rng)
    count = field.samples.shape[0]
    t = np.arange(count) / count
    pulse = .72 + .16 * np.cos(TAU * t * 3) + .12 * np.sin(TAU * t * 7)
    center = noise(rng, count, 29 + index * 3, 152 + index * 63)
    detail = noise(rng, count, 250, [1540, 3590, 880, 1780][index])
    field.samples[:, 0] = (.024 * center + .012 * detail) * pulse
    field.samples[:, 1] = (.024 * np.roll(center, 172) + .012 * np.roll(detail, 291)) * pulse
    for when in rng.uniform(0, count / RATE, [14, 61, 24, 9][index]):
        vibration = until(rng.uniform(.15, .89))
        if index == 2:
            bubbles = np.sin(TAU * (225 * vibration + 9 * (1 - np.exp(-11 * vibration))))
            event = bubbles * np.exp(-vibration * 10) * envelope(vibration, .012, .05)
        else:
            mid = noise(rng, vibration.size, 175 + index * 390, 1200 + index * 950)
            event = mid * envelope(vibration, .022, .12) * np.exp(-vibration * 3)
        field.put(when, event, rng.uniform(.009, .032), rng.uniform(-.74, .74))
    write_wav(ROOT / "ambience" / theme / "bed.wav", field.room(.35 if index < 2 else .62))


if __name__ == "__main__":
    for number, theme in enumerate(LEVELS):
        if "--bosses" not in sys.argv:
            arrange(theme, LEVELS[theme], False, 913 + number)
            ambience(theme, number)
        arrange(theme, BOSSES[theme], True, 1277 + number)
