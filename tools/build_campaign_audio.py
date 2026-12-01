"""Compose the four original soundscapes as seam-matched PCM loops."""

from pathlib import Path
import wave

import numpy as np

ROOT = Path(__file__).resolve().parents[1] / "Assets" / "world"
RATE = 22050
SECONDS = 24
COUNT = RATE * SECONDS
TIME = np.arange(COUNT) / RATE
TAU = 2 * np.pi

SCORES = {
    "forest": ([38, 41, 36, 38], [62, 69, 65, 60, 64, 62], (0.8, 0.3, 0.17), 1.8),
    "village": ([33, 36, 34, 31], [57, 60, 64, 61, 55, 58], (0.72, 0.51, 0.34), 1.4),
    "catacombs": ([37, 37, 32, 34], [49, 56, 50, 61, 56, 47], (1, 0.21, 0.43), 1.15),
    "cathedral": ([36, 32, 29, 31], [60, 67, 68, 65, 63, 59], (0.92, 0.61, 0.42), 2.8),
}


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def oscillator(t, freq, color):
    phase = TAU * freq * t
    voice = np.zeros_like(t)
    for i, gain in enumerate(color, start=1):
        voice += gain * np.sin(phase * i + 0.23 * np.sin(TAU * (0.72 + i * .20) * t))
    return voice / sum(color)


def event(signal, when, duration, sample):
    samples = np.arange(int(duration * RATE)) / RATE
    index = (int(when * RATE) + np.arange(samples.size)) % COUNT
    signal[index] += sample(samples)


def score(theme):
    roots, motif, color, lead_tail = SCORES[theme]
    track = np.zeros(COUNT)
    for phrase, note in enumerate(roots):
        intervals = [0, 7, 12, 15] if theme in {"forest", "cathedral"} else [0, 7, 13]
        levels = [0.13, 0.065, 0.032, 0.028]
        for n, gain in zip(intervals, levels):
            def pad(t, freq=hz(note + n), volume=gain):
                held = np.sin(np.pi * t / 8.0) ** 1.3
                return oscillator(t, freq, color) * held * volume
            event(track, phrase * 6 - 0.75, 8.0, pad)
    for i, note in enumerate(motif):
        when = 1.2 + i * 3.5 + (0.45 if i % 3 == 1 else 0)
        def instrument(t, freq=hz(note)):
            attack = np.minimum(t * (5.0 if theme == "cathedral" else 24.0), 1)
            release = np.exp(-t / lead_tail) * np.minimum((4.0 - t) * 2.3, 1)
            harmonics = oscillator(t, freq, color) + 0.21 * np.sin(TAU * freq * 2.74 * t) * np.exp(-t * 3)
            tremolo = 0.85 + 0.15 * np.sin(TAU * (4 if theme == "village" else 1.2) * t)
            return harmonics * attack * release * tremolo * 0.062
        event(track, when, 4.0, instrument)
        event(track, when + 0.24, 4.0, lambda t: instrument(t) * 0.27)
    if theme in {"catacombs", "cathedral"}:
        for i in range(12 if theme == "catacombs" else 6):
            event(track, i * (2 if theme == "catacombs" else 4) + 0.35, 0.9,
                  lambda t: np.sin(TAU * (49 * t + 0.53 * (1 - np.exp(-t * 9)))) *
                  np.minimum(t * 72, 1) * np.exp(-t * 4.2) * 0.058)
    return track


def colored_noise(rng, cutoff, rolloff):
    frequencies = np.fft.rfftfreq(COUNT, 1 / RATE)
    space = np.fft.rfft(rng.normal(size=COUNT))
    space *= (1 + (frequencies / cutoff) ** 2) ** (-rolloff)
    noise = np.fft.irfft(space, COUNT)
    return noise / np.std(noise)


def soundscape(theme, index):
    rng = np.random.default_rng(954 + index)
    lows = colored_noise(rng, 85, 1.35)
    mid = colored_noise(rng, 850, 0.65)
    swell = .77 + .13 * np.sin(TAU * TIME / 12) + .1 * np.sin(TAU * TIME / 6)
    if theme == "forest":
        layer = (lows * 0.026 + mid * 0.009) * swell
        for when in [3.4, 3.9, 15.2, 15.6, 16.1]:
            def crow(t):
                return np.tanh(1.8 * oscillator(t, 515, (1, .62, .35))) * np.sin(np.pi * t / .27) * \
                    (.5 + .5 * np.sin(t * 85)) * .039
            event(layer, when, .27, crow)
    elif theme == "village":
        layer = (mid * .026 + lows * .022 + rng.normal(size=COUNT) * .007) * swell
        for when in rng.uniform(0, SECONDS, 35):
            event(layer, when, .12, lambda t: rng.normal(size=t.size) * np.sin(np.pi * t / .12) * .027)
    elif theme == "catacombs":
        layer = lows * .024 * swell + (mid * .008) * (0.7 + 0.3 * np.cos(TAU * TIME / 8))
        for when in rng.uniform(0, SECONDS, 29):
            freq = rng.uniform(360, 740)
            event(layer, when, .74, lambda t: np.sin(TAU * t * freq + 3 * np.exp(-t * 19)) *
                  np.minimum(t * 100, 1) * np.exp(-t * 8) * .044)
    else:
        layer = lows * .031 * swell + mid * .014
        for when in rng.uniform(0, SECONDS, 80):
            event(layer, when, .06, lambda t: rng.normal(size=t.size) * np.sin(np.pi * t / .06) * .032)
        for when in [2.4, 10.3, 19.4]:
            event(layer, when, 1.1, lambda t: oscillator(t, 116, (1, .5, .8, .5)) *
                  np.minimum(t * 110, 1) * np.exp(-5 * t) * .040)
    return layer


def save(path, signal):
    with wave.open(str(path), "wb") as output:
        output.setparams((1, 2, RATE, COUNT, "NONE", "not compressed"))
        output.writeframes(np.around(np.clip(signal, -.99, .99) * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    for index, theme in enumerate(SCORES):
        target = ROOT / theme
        save(target / "music.wav", score(theme))
        save(target / "ambience.wav", soundscape(theme, index))
