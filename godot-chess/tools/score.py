"""Render the original 6/8 battle theme and spell effects. No samples.
Run with Python, NumPy, SciPy and ffmpeg from any working directory.
"""
from pathlib import Path
import subprocess
import wave

import numpy as np
from scipy import signal

OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
RATE = 44100
rng = np.random.default_rng(29105)
TAU = 2 * np.pi


def tspan(seconds):
    return np.arange(round(RATE * seconds)) / RATE


def hz(n):
    return 440 * 2 ** ((n - 69) / 12)


def wind(t, center, width):
    low, high = center / width, center * width
    eq = signal.butter(2, [low, high], btype="bandpass", fs=RATE, output="sos")
    return signal.sosfilt(eq, rng.normal(size=t.size))


def gong(t, f, rate=4.7):
    wavelet = sum(a * np.sin(TAU * f * r * t) * np.exp(-t * rate * r ** .58)
                  for r, a in [(1, 1), (1.006, .37), (1.493, .43),
                               (2.68, .27), (3.88, .21), (6.03, .15)])
    return (1 - np.exp(-t * 162)) * wavelet


def drum(t, f):
    skin = np.sin(TAU * f * (t + .019 * (1 - np.exp(-64 * t))))
    overtone = np.sin(TAU * 1.65 * f * t)
    return ((skin + .34 * overtone) * np.exp(-5.6 * t)
            + .53 * wind(t, 1560, 1.9) * np.exp(-40 * t)) * (1 - np.exp(-640 * t))


def effect(name, data, level):
    data[-2048:] *= np.linspace(1, 0, 2048)
    with wave.open(str(OUT / (name + ".wav")), "wb") as f:
        f.setparams((1, 2, RATE, 0, "NONE", ""))
        f.writeframes((np.tanh(data) * level * 32760).astype("<i2").tobytes())


def spells():
    t = tspan(1.74)
    x = np.maximum(0, t - .16)
    puff = np.exp(-((t - .108) / .077) ** 2)
    sweep = puff * (wind(t, 751, 2.8) + .16 * np.sin(TAU * (245 * t - 271 * t ** 2)))
    effect("blade", sweep + .45 * gong(x, 762, 7.8) + .43 * drum(x, 125), .71)
    effect("vault", .51 * sweep + drum(x, 82) + .46 * gong(x, 289) +
           1.67 * wind(x, 220, 3.) * np.exp(-x * 5.) * (x > 0), .67)
    effect("heal", sum(gong(np.maximum(t - i * .076, 0), hz(n), 4.3) * .39
                       for i, n in enumerate([69, 74, 81, 88])) +
           wind(t, 3821, 1.7) * .081 * np.sin(t * 2) ** 2, .45)
    effect("guard", gong(t, hz(50), 3.8) * .48 + gong(x, hz(69)) * .41 +
           np.sin(2.7 * t) ** 2 * wind(t, 625, 2.1) * .23 * np.exp(-3 * t), .54)
    y = np.maximum(0, t - .29)
    effect("siege", .74 * drum(t, 105) + .33 * wind(t, 1194, 2.6) * np.exp(-14.2 * t)
           + drum(y, 62) + 2.15 * wind(t, 287, 2.6) * np.exp(-6.7 * y) * (y > 0), .77)
    effect("meteor", wind(t, 594, 4.2) * np.exp(-((t - .238) / .14) ** 2) +
           .87 * drum(y, 65) + .67 * gong(y, 174, 3.) +
           .31 * gong(np.maximum(t - .36, 0), 494, 4.2), .71)
    effect("occupy", sum(.33 * gong(np.maximum(t - i * .098, 0), hz(n))
                         for i, n in enumerate([50, 57, 62, 65, 69])), .54)


# A four-phrase rondeau. The repeat varies the voicing, density and bass.
HARMONY = [
    (38, 45, 53, 57, 64), (34, 41, 50, 57, 62),
    (36, 43, 52, 55, 62), (33, 40, 52, 55, 61),
    (38, 45, 53, 57, 62), (41, 48, 53, 57, 60),
    (31, 38, 50, 58, 62), (33, 40, 52, 57, 61),
    (34, 41, 50, 53, 62), (36, 43, 52, 55, 60),
    (38, 45, 53, 57, 64), (33, 40, 49, 55, 64),
    (31, 38, 50, 57, 62), (34, 41, 53, 57, 62),
    (36, 43, 52, 55, 62), (33, 45, 52, 55, 61)]
MELODY = [
    (69, 74, 76), (77, 74, 69), (67, None, 72), (73, None, 69),
    (74, 77, 81), (79, 77, 72), (70, None, 67), (69, None, None),
    (65, 69, 70), (72, None, 67), (69, 74, 76), (73, 69, 64),
    (65, 67, 70), (74, None, 77), (76, 72, 67), (69, None, None)]
EIGHTH = 0.353
LENGTH = round(48 * 6 * EIGHTH * RATE)
mix = np.zeros((LENGTH, 2), dtype=np.float32)


def add(note, at, level, pan):
    i = round(RATE * at * EIGHTH) % LENGTH
    m = np.array(note * level, dtype=np.float32)
    p = np.stack((m * np.sqrt(.5 - pan * .47), m * np.sqrt(.5 + pan * .47)), axis=1)
    n = min(len(p), LENGTH - i)
    mix[i:i + n] += p[:n]
    if n < len(p):
        mix[:len(p) - n] += p[n:]


def bowed(n, seconds, attack):
    t = tspan(seconds + .84)
    f = hz(n)
    random_phase = TAU * rng.random()
    phase = TAU * t * f + .153 * np.sin(t * 27.42 + random_phase)
    tone = np.zeros_like(t)
    for harmonic, weight in enumerate([.79, .31, .26, .12, .045, .036, .014], 1):
        p = phase * harmonic + random_phase
        tone += weight * (.52 * np.sin(p) + .25 * np.sin(p * 1.0027) +
                          .23 * np.sin(p * .9981 + .2))
    env = (1 - np.exp(-t / attack)) * np.exp(-4.61 * np.maximum(0, t - seconds))
    return tone * env * (.86 + .14 * np.sin(t * 2.66))


def pluck(n):
    t = tspan(2.37)
    p = TAU * hz(n) * t
    body = np.sin(p) + .47 * np.sin(p * 2.003) + .29 * np.sin(p * 3.001) * np.exp(-t * 6.4)
    return body * np.exp(-t * 3.66) * (1 - np.exp(-t * 489))


def theme():
    for bar in range(48):
        start = 6 * bar
        i = bar % 16
        bass, fifth, lower, upper, high = chord = HARMONY[i]
        for j, n in enumerate([bass, lower, upper, high]):
            add(bowed(n, 1.97, .32), start - .13 + .029 * j, .121 if not j else .069, j * .36 - .61)
        if bar < 40:
            add(drum(tspan(1.39), 62), start, .193 if bar % 4 else .285, -.11)
            if 8 <= bar < 32:
                add(drum(tspan(.92), 107), start + 3, .126, .34)
                if bar % 4 == 3:
                    add(drum(tspan(.88), 115), start + 5, .117, .34)
        for j, n in enumerate([bass + 12, upper, high, fifth + 12, upper, lower]):
            if (j in [1, 4] and bar < 16) or (j % 3 and bar >= 32):
                continue
            add(pluck(n), start + j + rng.uniform(-.036, .036), .158 if j % 3 == 0 else .075, -.25)
        for j, n in enumerate(MELODY[i]):
            if not n or bar < 4 or (j == 1 and bar < 8):
                continue
            at = start + [0, 2, 3][j]
            if bar < 32:
                add(bowed(n - 12, [.59, .275, .91][j], .104), at, .13, .247)
            if j == 0 or bar >= 32:
                add(pluck(n), at + .052, .114 if j == 0 else .083, .21)
        if bar % 8 == 0:
            add(gong(tspan(4.9), hz(69), 1.9), start, .082, .5)
    for channel in range(2):
        t = tspan(2.6)
        impulse = wind(t, 817, 4.) * .015 * np.exp(-2.06 * t)
        impulse[:1740] = 0
        trail = signal.fftconvolve(mix[:, channel], impulse.astype(np.float32))
        mix[:, channel] += trail[:LENGTH]
        mix[:len(trail) - LENGTH, channel] += trail[LENGTH:]
    data = np.tanh(mix * 1.38)
    raw = (data * .84 / np.max(abs(data))).astype("<f4").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar",
                    str(RATE), "-ac", "2", "-i", "-", "-codec:a", "libvorbis",
                    "-q:a", "4", str(OUT / "march.ogg")], input=raw, check=True)


if __name__ == "__main__":
    spells()
    theme()
