"""The sound of the opening films, made from sines and filtered noise. With --real the blows, the air, glass, fire and people
are sounds of art/sound instead (real.py); that is what the game uses.

python sound.py <folder> [instrument ..]      writes <instrument>.wav, 48 kHz stereo, as long as the film
python sound.py --real <cut sounds> <folder> [instrument ..]      the same with real.py
python sound.py --test <folder>               every voice alone, on its lowest and highest note, with a report

All times are frames from timeline.py, the same ones the pictures use. Needs numpy and scipy.
"""
import os
import sys

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt

from timeline import BEAT, CASE_OF, DECIDE, FILMS, FPS, HITS, LIGHTS, LOCK, Marks

SR = 48000
NAMES = {n: i for i, n in enumerate("C C# D D# E F F# G G# A A# B".split())}


def hz(note):
    """440 for "A4"."""
    return 440 * 2 ** ((NAMES[note[:-1]] + 12 * (int(note[-1]) + 1) - 69) / 12)


def up(f, semitones):
    return f * 2 ** (semitones / 12)


def tt(sec):
    return np.arange(int(sec * SR)) / SR


def filt(x, kind, f, order=2):
    return sosfilt(butter(order, f, kind, fs=SR, output="sos"), x)


def ends(x, a=.004, b=.02):
    """No clicks at both ends."""
    n, m = max(1, int(a * SR)), max(1, int(b * SR))
    x = x.copy()
    x[:n] *= np.linspace(0, 1, n)
    x[-m:] *= np.linspace(1, 0, m)
    return x


def plus(*xs):
    """Sounds of different lengths together."""
    y = np.zeros(max(map(len, xs)))
    for x in xs:
        y[:len(x)] += x
    return y


class Mix:
    def __init__(s, frames, seed):
        s.n = int(frames / FPS * SR)
        s.dry, s.wet = np.zeros((s.n + SR * 5, 2)), np.zeros((s.n + SR * 5, 2))
        s.rng = np.random.default_rng(seed)
        s.after = []  # what sounds in the breath before the last part

    def put(s, x, f, gain=1., pan=0., send=.2, late=False):
        """x at frame f. pan -1 left, 1 right. late: also heard while everything else holds its breath."""
        if late:
            s.after.append((x, f, gain, pan, send))
            return
        s._put(s.dry, s.wet, x, f, gain, pan, send)

    def _put(s, dry, wet, x, f, gain, pan, send):
        i = int(round(f / FPS * SR))
        if i < 0:
            x, i = x[-i:], 0
        x = x[:len(dry) - i]
        lr = np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)]) * 1.2
        if x.ndim == 1:
            x = x[:, None] * lr
        dry[i:i + len(x)] += x * gain
        wet[i:i + len(x)] += x * gain * send

    def noise(s, sec):
        return s.rng.standard_normal(int(sec * SR))


# ---------------------------------------------------------------- things that hit
def boom(sec=1.5, f=46., drop=30., bend=22.):
    """A deep blow: a sine that falls."""
    t = tt(sec)
    return ends(np.sin(2 * np.pi * (f * t + drop / bend * (1 - np.exp(-t * bend)))) * np.exp(-t * 3.4 / sec), .003, .1)


def thud(m, sec=.5, low=420):
    return ends(filt(m.noise(sec), "lowpass", low) * np.exp(-tt(sec) * 13), .002, .05)


def taiko(m, f=62., sec=1.1):
    t = tt(sec)
    y = np.sin(2 * np.pi * (f * t + 1.5 * (1 - np.exp(-t * 28)))) * np.exp(-t * 4.6)
    y += .35 * np.sin(2 * np.pi * f * 1.59 * t) * np.exp(-t * 9) + .5 * filt(m.noise(sec), "lowpass", 900) * np.exp(-t * 38) + .30 * filt(m.noise(sec), "bandpass", (500, 1800)) * np.exp(-t * 26)
    return ends(y, .002, .05)


def clack(m, f=1500.):
    """A metal latch."""
    t = tt(.16)
    y = filt(m.noise(.16), "bandpass", (f * .5, f * 1.4)) * np.exp(-t * 90)
    y += sum(g * np.sin(2 * np.pi * f * k * t) * np.exp(-t * d) for k, g, d in ((.61, .5, 38), (1., .34, 48), (1.47, .2, 60)))
    y[int(.045 * SR):] += .5 * y[:-int(.045 * SR)]
    return ends(y, .001, .03)


def crash(m, sec=2.2, low=2600, high=9000):
    t = tt(sec)
    return ends(filt(m.noise(sec), "bandpass", (low, high)) * np.exp(-t * 3.6 / sec * 1.3), .002, .2)


def whoosh(m, sec, f0, f1, peak=.7):
    """Air that passes. The filter wanders from f0 to f1."""
    n, x = 7, m.noise(sec)
    u = np.linspace(0, 1, len(x))
    out = np.zeros(len(x))
    for i in range(n):
        c = f0 * (f1 / f0) ** (i / (n - 1))
        out += filt(x, "bandpass", (c * .72, c * 1.38)) * np.exp(-((u - i / (n - 1)) * n * .75) ** 2)
    e = np.where(u < peak, (u / peak) ** 2.2, ((1 - u) / (1 - peak)) ** 1.4)
    return ends(out * e, .01, .02) * .8


def swell(m, sec, top=3200):
    """A cymbal backwards, up to the blow."""
    u = np.linspace(0, 1, int(sec * SR))
    return ends(filt(m.noise(sec), "bandpass", (500, top)) * u ** 3.2, .01, .004) * .5


def crackle(m, sec, rate, f=(1400, 4200)):
    """Small sharp sounds without a beat: fire, ice, sparks."""
    out = np.zeros(int(sec * SR))
    for _ in range(int(rate * sec)):
        i, L = m.rng.integers(0, len(out) - 900), m.rng.integers(120, 700)
        c = m.rng.uniform(*f)
        out[i:i + L] += np.sin(2 * np.pi * c * np.arange(L) / SR) * np.exp(-np.arange(L) / L * 6) * m.rng.uniform(.15, 1) ** 2
    return out


def fire(m, sec):
    return filt(m.noise(sec), "bandpass", (120, 700)) * (.6 + .4 * filt(m.noise(sec), "lowpass", 9) * 14) * .5


def thunder(m):
    x, t = m.noise(2.4), tt(2.4)
    y = filt(x, "lowpass", 150) * np.exp(-t * 1.5) * 2.4 + filt(x, "bandpass", (300, 1600)) * np.exp(-t * 11) * .9 + filt(x, "bandpass", (1500, 4500)) * np.exp(-t * 30) * .5
    return ends(y, .001, .3)


def rumble(m, sec):
    return filt(m.noise(sec), "lowpass", 110) * 2.2


def people(m, sec):
    return sum(filt(m.noise(sec), "bandpass", (q, q * 1.45)) * (.55 + .45 * np.interp(tt(sec), np.linspace(0, sec, 11), m.rng.uniform(0, 1, 11))) for q in (420, 760, 1250))


# ---------------------------------------------------------------- voices with a pitch
def bell(f, sec=1.8, bright=1.):
    t = tt(sec)
    y = sum(g * np.sin(2 * np.pi * f * k * t) * np.exp(-t * d) for k, g, d in ((1, 1, 2.4), (2, .42 * bright, 3.6), (2.76, .26 * bright, 5.5), (5.4, .07 * bright, 11)))
    return ends(y * np.exp(-t * 1.0), .003, .1)


def pluck(f, sec=1.6, soft=1.55):
    """A string that is picked: harmonics that die sooner the higher they are."""
    t = tt(sec)
    y = sum(k ** -soft * np.sin(2 * np.pi * f * k * (1 + .0001 * k * k) * t) * np.exp(-t * (1.3 + 1.1 * k)) for k in range(1, 10) if f * k < 7000)
    return ends(y, .003, .08)


def bassnote(f, sec=.7):
    t = tt(sec)
    return ends(np.sin(2 * np.pi * f * t) * np.exp(-t * 3.2) + .4 * np.sin(4 * np.pi * f * t) * np.exp(-t * 6) + .12 * np.sin(6 * np.pi * f * t) * np.exp(-t * 11), .005, .05)


def shape(sec, a, r, sag=.8):
    """Rises, stays, falls."""
    n = int(sec * SR)
    e = np.ones(n) * sag
    k = min(n, int(a * SR))
    e[:k] = np.sin(np.linspace(0, np.pi / 2, k)) ** 1.5
    j = min(n - k, int(.25 * SR))
    e[k:k + j] = np.linspace(1, sag, j)
    q = min(n, int(r * SR))
    e[-q:] *= np.cos(np.linspace(0, np.pi / 2, q)) ** 1.5
    return e


def wave(f, sec, spectrum, vib=.0, rate=5.4, scoop=0., late=.18, cents=0.):
    """A held tone: spectrum(frequency, number of the harmonic) gives how strong each harmonic is."""
    t = tt(sec)
    bend = -scoop * np.exp(-t * 16) + vib * np.sin(2 * np.pi * rate * t) * np.clip((t - late) * 4, 0, 1) + cents / 100
    ph = 2 * np.pi * np.cumsum(f * 2 ** (bend / 12)) / SR
    y = np.zeros(len(t))
    for k in range(1, 40):
        if f * k > 7500:
            break
        y += spectrum(f * k, k) * np.sin(k * ph)
    return y


def bump(f, c, w):
    return np.exp(-((f - c) / w) ** 2)


def lead(f, sec):
    """An electric guitar on a warm amplifier. The clipping runs at eight times the sample rate and the speaker takes
    away everything above 3 kHz, so nothing buzzes."""
    x = wave(f, sec, lambda q, k: k ** -1.7, .16, 5.6, .5) + .5 * wave(f * 1.4983, sec, lambda q, k: k ** -1.9, .16, 5.6, .5) * (f < 200)
    y = resample_poly(np.tanh(2.1 * resample_poly(x, 8, 1) + .1), 1, 8)[:len(x)]
    y = filt(filt(y, "highpass", 90), "lowpass", 2600, 4)
    return y * shape(sec, .006, min(.2, sec / 3), .78) * .55


def reed(f, sec, m=None):
    """A saxophone, near enough: strong low harmonics, a hump around 600 and 1400 Hz, a scoop into the note, breath."""
    y = wave(f, sec, lambda q, k: k ** -1.15 * (.35 + .9 * bump(q, 620, 320) + .5 * bump(q, 1450, 420)) * (1 if q < 4200 else .3), .17, 5.1, .9, .16)
    e = shape(sec, .035, min(.14, sec / 3), .82)
    if m is not None:
        y = y + .05 * filt(m.noise(sec), "bandpass", (900, 3000))[:len(y)]
    return filt(y, "lowpass", 4200) * e * .55


def bowed(f, sec, a=.16):
    """A violin: all harmonics, the body of the instrument, slow start."""
    body = lambda q, k: k ** -1.1 * (.4 + .8 * bump(q, 480, 170) + .6 * bump(q, 1150, 420) + .35 * bump(q, 2700, 700))
    y = wave(f, sec, body, .20, 5.7, .15, .22) + .5 * wave(f, sec, body, .16, 5.2, .1, .3, 5)
    return filt(y, "lowpass", 4800) * shape(sec, a, min(.3, sec / 3), .9) * .36


def choir(f, sec, a=.25, m=None):
    """Four singers on "ah"."""
    ah = lambda q, k: k ** -.9 * (.16 + 1.1 * bump(q, 720, 190) + .7 * bump(q, 1130, 220) + .22 * bump(q, 2650, 420))
    y = sum(wave(f, sec, ah, .16, 4.7 + .35 * i, .1, .25, (-9, 4, -3, 10)[i]) for i in range(4))
    return filt(y, "lowpass", 4200) * shape(sec, a, min(.4, sec / 3), .9) * .15


def horns(f, sec, a=.05):
    """Low brass: opens as it gets louder."""
    e = shape(sec, a, min(.5, sec / 2.5), .72)
    dark = wave(f, sec, lambda q, k: k ** -1.5 * np.exp(-q / 900), .05, 4.8, .25, .3)
    light = wave(f, sec, lambda q, k: k ** -1.0 * np.exp(-q / 1500), .05, 4.8, .25, .3, 4)
    return (dark * e + .55 * light * e ** 2.4) * .5


def pad(f, sec, a=.6, r=.6):
    y = sum(wave(f, sec, lambda q, k: k ** -2. * (k < 6), 0, 5, 0, .2, c) for c in (-6, 5))
    return y * shape(sec, a, r, .95) * .3


def drone(m, f, f0, f1, gain=.1, late=False):
    sec = (f1 - f0) / FPS
    y = pad(f, sec, sec * .55, .25) + .6 * pad(up(f, 7), sec, sec * .7, .25)
    m.put(y, f0, gain, 0, .4, late)


# ---------------------------------------------------------------- the part all films share
def blow(m, f, gain=1., crash_=.12, deep=46.):
    """The large one: deep, body, and a little air on top."""
    m.put(boom(1.7, deep), f, .62 * gain, 0, .22)
    m.put(taiko(m, 70), f, .46 * gain, 0, .35)
    m.put(thud(m, .5, 700), f, .32 * gain, 0, .4)
    if crash_:
        m.put(crash(m, 2.4), f, crash_ * gain, 0, .5)


def ticks():
    """When the light on the lock changes sides: the same curve as cases.roulette."""
    out, ph, last = [], 0., 0
    for f in range(LOCK, DECIDE + 1):
        u = (f - LOCK) / (DECIDE - LOCK)
        ph += (1.1 + 3.1 * u * u) / FPS
        half = int(ph * 2 + .5)
        if half != last:
            out.append((f, half % 2))
            last = half
    return out


def lock(m, T, key):
    """Two notes take turns, then one of them wins."""
    a, b = hz(key + "5"), up(hz(key + "5"), -2)
    for i, (f, side) in enumerate(ticks()):
        m.put(bell(b if side else a, .5, .5), f, .10 + .012 * i, .35 if side else -.35, .3)
        m.put(clack(m, 1900 if side else 2300), f, .05, .35 if side else -.35, .2)
    m.put(whoosh(m, (DECIDE - LOCK) / FPS + .1, 180, 1500, .97), LOCK - 3, .22, 0, .3)
    k = .7 if T.mythic else 1.
    for i, s in enumerate((0, 4, 7, 12)):
        m.put(bell(up(a, s), 2.0, .7), DECIDE + .5 * i, .13 * k, (-.4, .3, -.1, .4)[i], .5)
    blow(m, DECIDE, .55 * k, .07)
    if T.mythic:  # it was not the end of it
        for j, f in enumerate((T.turn - 6, T.turn - 3)):
            m.put(clack(m, 900), f, .16, (-.4, .4)[j], .3)
        m.put(swell(m, .5), T.turn - 15, .34, 0, .3)
        blow(m, T.turn, 1.0, .15, 40)
        for i, s in enumerate((-12, -5, 0, 3, 7, 12)):
            m.put(choir(up(hz(key + "4"), s), 1.5, .05), T.turn, .15, (-.6, .6, -.3, .3, -.1, .1)[i], .6)
    m.put(swell(m, 14 / FPS), T.open - 14, .30, 0, .3)


CADENCE = {  # by grade: beat, semitones over the root, of every chord of the last part
    "legend": ((0, (0, 4, 7)), (2, (5, 9, 12)), (3, (7, 11, 14)), (4, (0, 4, 7, 12))),
    "mythic": ((0, (0, 3, 7)), (2, (-4, 0, 3)), (3, (-2, 2, 5)), (4, (0, 4, 7, 12))),
}


def last(m, T, key, voice, tune, quiet=False):
    """The player stands on the stage: four chords, drums, the people, and the voice of the instrument over it.
    tune: (beat, length in beats, semitones over the root)."""
    d, root = T.drop, hz(key + "2")
    blow(m, d, 1.0 if not quiet else .6, .20 if not quiet else .1)
    chords = CADENCE[T.grade]
    for i, (b, notes) in enumerate(chords):
        end = chords[i + 1][0] if i + 1 < len(chords) else 7.4
        sec, f = (end - b) * BEAT / FPS + .12, d + b * BEAT
        low = up(root, notes[0] if notes[0] <= 0 else notes[0] - 12)
        m.put(horns(low, sec), f, .30, 0, .35)
        m.put(horns(low * 1.4983, sec), f, .13, -.2, .35)
        for j, s in enumerate(notes):
            m.put(horns(up(root, 12 + s), sec, .06), f, .13, (-.5, .5, -.2, .2)[j], .4)
            m.put(choir(up(root, 24 + s), sec, .12), f, .17, (.6, -.6, .3, -.3)[j], .55)
        m.put(boom(1.2, low if low > 40 else low * 2, 8), f, .26, 0, .1)
        if i:
            m.put(taiko(m, 66), f, .36, 0, .35)
    for b, g in ((1, .16), (1.5, .16), (2.5, .2), (3.5, .2), (3.75, .24), (5, .18), (5.5, .16), (6, .18)):
        m.put(taiko(m, 92 if b % 1 else 78, .7), d + b * BEAT, g, (-.3, .3)[int(b * 2) % 2], .35)
    m.put(crash(m, 2.6), d + 4 * BEAT, .15, 0, .5)
    for b, n, s in tune:
        m.put(voice(up(hz(key + "4"), s), n * BEAT / FPS), d + b * BEAT, .30, .08, .42)
    sec = (T.end - T.wide + 24) / FPS  # the people
    x = people(m, sec)
    e = np.interp(tt(sec), (0, .7, sec - .5, sec), (0, 1, .7, 0))
    m.put(np.stack([x * e, np.roll(x, 900) * e], 1), T.wide - 12, .055, 0, .5)


# ---------------------------------------------------------------- six cases
def guitar(m, T):
    t = HITS["guitar"]
    f = t["land"]
    m.put(whoosh(m, .62, 1500, 220, .95), f - 18, .5, 0, .3)
    blow(m, f, 1.1, .10, 42)
    m.put(thud(m), f + 10, .4)
    m.put(taiko(m, 60), f + 10, .25)
    for i, (k, n) in enumerate(zip(t["latch"], ("E3", "G3", "A3", "B3"))):
        m.put(clack(m, 1300 + 150 * i), k, .34, .4, .25)
        m.put(pluck(hz(n), 1.0), k, .20, -.1, .3)
    k = t["belt"]
    m.put(whoosh(m, .22, 2400, 700, .5), k - 2, .5, .3, .2)
    m.put(clack(m, 900), k, .4)
    for n in ("E2", "B2", "E3"):
        m.put(lead(hz(n), 1.1), k, .20, 0, .3)
    m.put(taiko(m, 70), k, .3)
    for k, n in zip(t["stars"], ("E5", "G5", "B5")):
        m.put(bell(hz(n), 1.4), k, .13, .1, .5)
    drone(m, hz("E2"), 40, DECIDE, .13)


def keyboard(m, T):
    t = HITS["keyboard"]
    m.put(whoosh(m, 1.7, 1500, 320, .5), 4, .26, 0, .5)
    for i in range(9):
        m.put(bell(hz(("C6", "G5", "E5", "D5")[i % 4]), .9, .5), 8 + 5 * i, .035, (-.6, .6)[i % 2], .6)
    m.put(thud(m, .4, 300), 54, .15)
    for k, n in zip(t["keys"], ("C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5")):
        m.put(bell(hz(n), 1.3, .8), k, .20, (NAMES[n[:-1]] - 5) / 9, .35)
        m.put(pluck(hz(n), .8), k, .12, (NAMES[n[:-1]] - 5) / 9, .3)
    k = t["chord"]
    for i, n in enumerate(("C3", "G3", "C4", "E4", "G4", "D5", "G5")):
        m.put(bell(hz(n), 2.2, .7), k, .12, (i - 3) / 4, .5)
        m.put(pluck(hz(n), 1.8), k, .10, (3 - i) / 4, .4)
    m.put(taiko(m, 80), k, .25)
    for i, k in enumerate(t["straps"]):
        m.put(clack(m, 1500), k, .3, (-.5, .5)[i])
        m.put(whoosh(m, .3, 700, 2000, .4), k, .25, (-.5, .5)[i])
    drone(m, hz("C2"), 50, DECIDE, .13)


def drum(m, T):
    t = HITS["drum"]
    for i, k in enumerate(t["hits"]):
        m.put(taiko(m, 52, 1.5), k, .8 + .12 * i, 0, .5)
        m.put(boom(1.4, 40, 20), k, .4 + .08 * i, 0, .2)
        m.put(thud(m, .5, 260), k, .5, 0, .4)
    for i, k in enumerate(t["roll"]):
        m.put(taiko(m, 88 if i % 2 else 60, .8), k, .28 + .045 * i, (-.35, .35)[i % 2], .35)
    m.put(whoosh(m, 1.9, 140, 900, .96), 57, .22, 0, .3)
    k = t["rope"]
    m.put(whoosh(m, .24, 900, 2600, .3), k, .5, 0, .3)
    m.put(clack(m, 700), k, .5)
    blow(m, k, .7, .08)
    drone(m, hz("D2"), 20, DECIDE, .12)


def sax(m, T):
    t = HITS["sax"]
    brush = lambda s=.09: ends(filt(m.noise(s), "bandpass", (2600, 6500)) * np.sin(np.pi * tt(s)[:int(s * SR)] / s) ** 2, .005, .02)
    for i, (k, n) in enumerate(zip(t["hops"], ("F2", "A#2", "D3"))):
        m.put(whoosh(m, .42, 500, 900, .6), k - 12, .14, .5 - .25 * i)
        m.put(bassnote(hz(n), .8), k, .55, .5 - .25 * i, .25)
        m.put(thud(m, .3, 300), k, .5, .5 - .25 * i)
        m.put(brush(), k, .12, .3)
    walk = ("A#2", "D3", "F3", "G3")  # a walking bass, brushes in swing
    for b in range(4):
        k = 60 + 15 * b
        m.put(bassnote(hz(walk[b]), .55), k, .5, -.1, .15)
        m.put(brush(.12), k, .08, .3)
        m.put(brush(.07), k + 10, .10, .3)
    for i, (k, n) in enumerate(zip(t["latch"], (("D4", "F4"), ("F4", "G4"), ("G4", "A#4")))):
        m.put(clack(m, 1400 + 120 * i), k, .26, .4)
        for j, q in enumerate(n):
            m.put(reed(hz(q), .26 + .1 * j, m), k + 4 * j, .20, .2, .4)
    m.put(whoosh(m, .2, 1800, 3000, .4), t["tape"], .4, -.3)
    drone(m, hz("A#1"), 60, DECIDE, .13)


def violin(m, T):
    t = HITS["violin"]
    for i, (n, k, sec) in enumerate((("G3", 6, 2.4), ("D4", 14, 2.6), ("B4", 30, 2.4), ("D4", 74, 2.4), ("G4", 80, 2.4))):
        m.put(bowed(hz(n), sec, .7), k, .20, (-.4, .3, 0, -.3, .3)[i], .55)
    m.put(thud(m, .5, 260), t["land"], .22, 0, .5)
    m.put(whoosh(m, 1.6, 900, 300, .4), 8, .10, 0, .6)
    for i, (k, n) in enumerate(zip(t["straps"] + t["latch"], ("G4", "A4", "B4", "D5", "F#5"))):
        m.put(pluck(hz(n), 1.8, 1.8), k, .26, (-.3, .3)[i % 2], .55)
        m.put(bell(hz(n) * 2, 1.4, .3), k + 1, .035, (.3, -.3)[i % 2], .6)
        if k in t["latch"]:
            m.put(clack(m, 1700), k, .09, .3, .4)
    drone(m, hz("G2"), 40, DECIDE, .12)


def mic(m, T):
    t = HITS["mic"]
    roll = filt(m.noise(1.1), "lowpass", 260) * (.6 + .4 * np.sign(np.sin(2 * np.pi * np.cumsum(np.interp(tt(1.1), (0, .67, 1.1), (9, 17, 4))) / SR)))
    m.put(ends(roll * np.interp(tt(1.1), (0, .5, .66, .7, 1.1), (.2, 1, 1, 0, 0)), .02, .02), 0, 1.0, -.5, .3)
    m.put(whoosh(m, .4, 400, 1100, .5), 19, .25, -.3)
    m.put(clack(m, 620), 30, .4, -.2)
    m.put(taiko(m, 74), 30, .4, -.2)
    scrape = filt(m.noise(.36), "bandpass", (900, 2400)) * np.interp(tt(.36), (0, .05, .36), (0, 1, 0)) * (1 + .5 * np.sin(2 * np.pi * 47 * tt(.36)))
    m.put(ends(scrape), 30, .20, 0, .3)
    blow(m, t["back"], .8, .05)
    m.put(clack(m, 520), t["back"], .5)
    for k in t["taps"]:  # a finger on the microphone, through the hall
        m.put(boom(.5, 95, 60, 40), k, .5, 0, .8)
        m.put(filt(thud(m, .3, 1400), "highpass", 150), k, .6, 0, .9)
    for i, k in enumerate(t["latch"]):
        m.put(clack(m, 1200 + 200 * i), k, .42, (-.3, .3)[i])
        m.put(whoosh(m, .25, 900, 2200, .3), k, .3, (-.4, .4)[i])
    for i, n in enumerate(("A3", "E4", "A4")):  # and a voice that hums
        m.put(choir(hz(n), 1.5, 1.0), 78, .13, (-.3, .3, 0)[i], .6)
    for i, k in enumerate(t["rattle"]):
        m.put(clack(m, 560 + 60 * i), k + 3, .34 + .05 * i)
        m.put(taiko(m, 80, .6), k + 3, .22 + .06 * i)
        m.put(whoosh(m, .14, 500, 1700, .5), k - 1, .3)
    drone(m, hz("A1"), 60, DECIDE, .14)


# ---------------------------------------------------------------- twelve endings
def forgefire(m, T):
    f, h, d = T.open, T.hero, T.drop
    blow(m, f, 1.1)
    m.put(whoosh(m, 1.0, 200, 1400, .25), f, .55, 0, .3)
    m.put(ends(fire(m, 3.4) * np.interp(tt(3.4), (0, .3, 3.4), (0, 1, .7)), .05, .1), f, .35, 0, .2)
    m.put(crackle(m, 3.4, 26, (700, 2400)), f, .16, 0, .2)
    for i, (k, n) in enumerate(zip((h + 16, h + 25, h + 34), ("E3", "G3", "B3"))):  # the hammer
        t = tt(1.5)
        ring_ = sum(g * np.sin(2 * np.pi * q * t) * np.exp(-t * e) for q, g, e in ((hz(n) * 2, 1, 4), (hz(n) * 5.42, .4, 7), (hz(n) * 8.1, .14, 12)))
        m.put(ends(ring_, .001, .1), k, .22, (-.2, .2, 0)[i], .5)
        m.put(clack(m, 1100), k, .3)
        m.put(taiko(m, 70), k, .5)
        m.put(lead(hz(("E2", "G2", "A2")[i]), .32), k, .30, 0, .25)
    m.put(lead(hz("E2"), 1.0), h + 41, .30, 0, .25)
    m.put(lead(hz("E3"), 1.0), h + 41, .2, .2, .25)
    m.put(ends(fire(m, 4) * np.interp(tt(4), (0, .1, 4), (0, 1, .5)), .05, .3), d, .30, 0, .3)
    last(m, T, "E", lead, ((0, 1.5, 7), (1.5, .5, 9), (2, 1, 12), (3, 1, 11), (4, 2.6, 16)))


def stormsplit(m, T):
    f, h, d = T.open, T.hero, T.drop
    def strike(k, g):
        m.put(thunder(m), k, g, 0, .4)
        m.put(boom(1.6, 38, 26), k, g * .8)
    strike(f - 8, .4)
    strike(f, .75)
    m.put(whoosh(m, .9, 900, 250, .15), f, .35, -.5, .3)
    zap = lambda s: ends(np.sin(2 * np.pi * np.cumsum(np.interp(tt(s), (0, s), (1700, 420)) * (1 + .3 * np.sin(2 * np.pi * 61 * tt(s)))) / SR) * np.exp(-tt(s) * 14), .001, .02)
    for i, k in enumerate(list(range(f + 9, h, 5)) + list(range(h + 3, h + 30, 4))):
        m.put(zap(.16), k, .06 + .006 * i, (-.5, .5)[i % 2], .3)
    m.put(whoosh(m, 1.0, 160, 1600, .98), h, .34, 0, .3)
    strike(h + 30, .6)
    for n in ("E2", "B2", "E3", "G3"):
        m.put(lead(hz(n), 1.7), h + 30, .20, 0, .3)
    strike(d, .8)
    strike(d + 5, .35)
    for i, k in enumerate(range(d + 15, T.end - 12, 19)):
        strike(k, .16)
    last(m, T, "E", lead, ((0, 1, 12), (1, .5, 10), (1.5, .5, 7), (2, 1, 8), (3, 1, 10), (4, 2.6, 16)))


def frostkeys(m, T):
    f, h, d = T.open, T.hero, T.drop
    m.put(crackle(m, 1.0, 60, (1600, 4200)), DECIDE + 4, .16, 0, .5)
    m.put(whoosh(m, 2.2, 1600, 420, .35), f, .30, 0, .5)  # cold air
    m.put(taiko(m, 60), f, .4)
    for i, n in enumerate(("A3", "E4", "A4", "C5", "E5", "A5")):
        m.put(bell(hz(n), 2.4, .9), f + 8 + 5 * i, .11, (-.5, .5)[i % 2], .6)
    for i, k in enumerate(range(h + 1, h + 15, 2)):  # the spikes, up a scale
        m.put(bell(hz(("C5", "D5", "E5", "G5", "A5", "C6", "E6")[i]), 1.3, 1.1), k, .12, (i - 3) / 4, .5)
        m.put(crackle(m, .2, 50, (1500, 4500)), k, .15, (i - 3) / 4, .4)
        m.put(taiko(m, 90, .5), k, .16)
    for i, (k, n) in enumerate(((h + 22, "E5"), (h + 30, "C5"), (h + 37, "D5"), (h + 45, "A4"))):
        m.put(bell(hz(n), 2.2), k, .16, .1, .6)
        m.put(bell(hz(n) * 2, 1.6, .5), k, .05, -.2, .6)
    m.put(crackle(m, .5, 90, (900, 3600)), T.dark + 5, .4, 0, .4, late=True)
    blow(m, d, .7, .12)
    m.put(crackle(m, 1.6, 120, (1200, 5200)) * np.exp(-tt(1.6) * 2.4), d, .45, 0, .5)
    last(m, T, "A", lambda q, s: bell(q * 2, max(s, 1.6), .9) * .7 + bell(q, max(s, 1.6)) * .5, ((0, 1, 7), (1, 1, 4), (2, 1, 9), (3, 1, 11), (4, 2.6, 12), (4.5, 2, 16), (5, 2, 19)))


def prismatica(m, T):
    f, h, d = T.open, T.hero, T.drop
    scale = (0, 2, 4, 5, 7, 9, 11)  # seven colours, seven notes; the eighth one is the last chord
    t = tt(.7)
    m.put(ends(np.sin(2 * np.pi * np.cumsum(np.interp(t, (0, .12), (2100, 1047))) / SR) * np.exp(-t * 3), .002, .05), f - 9, .12, -.6, .5)
    m.put(pad(hz("C5"), 1.6, .05, .3), f - 6, .10, -.3, .5)
    m.put(whoosh(m, .3, 500, 2000, .4), f, .3)
    m.put(taiko(m, 70), f, .5)
    for i, s in enumerate(scale):
        k, q = f + 3 + 4 * i, up(hz("C4"), s)
        m.put(bell(q, 2.4, .9), k, .19, (i - 3) / 3.6, .45)
        m.put(pluck(q * 2, 1.6), k, .08, (i - 3) / 3.6, .4)
        m.put(pad(q, (h - k) / FPS + .1, .04, .1), k, .055, (i - 3) / 3.6, .4)
    m.put(whoosh(m, .9, 1400, 300, .3), h, .34, .5, .3)
    for i, s in enumerate((0, 4, 7, 11, 12, 7, 14, 12, 11, 7, 4, 2)):
        m.put(pluck(up(hz("C5"), s), .7), h + 14 + 3.75 * i, .14, (-.4, .4)[i % 2], .4)
    m.put(bassnote(hz("C2"), 1.2), h + 14, .5)
    m.put(bassnote(hz("F2"), 1.2), h + 37, .5)
    for i, s in enumerate(scale):
        m.put(pad(up(hz("C4"), s), (d - T.dark - 2 - 2 * i) / FPS + .05, .05, .04), T.dark + 2 + 2 * i, .13, (i - 3) / 3.6, .4, late=True)
        m.put(bell(up(hz("C5"), s), .9), T.dark + 2 + 2 * i, .13, (i - 3) / 3.6, .4, late=True)
    last(m, T, "C", lambda q, s: plus(pluck(q * 2, max(s, 1.)), bell(q, max(s, 1.2), .8)) * .6, ((0, 1, 12), (1, .5, 14), (1.5, .5, 15), (2, 1, 12), (3, 1, 14), (4, 2.6, 16), (4.5, .5, 19), (5, 2, 24)))


def stonequake(m, T):
    f, h, d = T.open, T.hero, T.drop
    for i, k in enumerate((f - 9, f - 4)):
        m.put(taiko(m, 52, 1.2), k, .7 + .2 * i, 0, .4)
    blow(m, f, 1.3, .12, 38)
    m.put(ends(rumble(m, 1.8) * np.exp(-tt(1.8) * 1.6), .01, .2), f, .8, 0, .2)
    m.put(crackle(m, 1.2, 60, (260, 1100)) * np.exp(-tt(1.2) * 2), f, .5, 0, .3)
    for i, (k, q) in enumerate(((h + 5, 50), (h + 12, 74), (h + 17, 96), (h + 23, 112), (h + 29, 0), (h + 33, 0))):
        if q:
            m.put(taiko(m, q, 1.2), k, .7, (0, .4, -.4, 0)[i % 4], .4)
        else:
            m.put(crash(m, 1.5, 1800, 6500), k, .16, (-.5, .5)[i % 2], .4)
            m.put(taiko(m, 80), k, .3)
        m.put(crackle(m, .35, 60, (240, 900)), k, .4, 0, .3)
    for k in (h + 38, h + 39.5):
        m.put(taiko(m, 100, .5), k, .3)
    blow(m, h + 41, .8, .12)
    m.put(horns(hz("D2"), 1.0), h + 41, .35, 0, .3)
    m.put(horns(hz("A2"), 1.0), h + 41, .2, 0, .3)
    t = tt((d - T.dark) / FPS)
    m.put(ends(np.sin(2 * np.pi * np.cumsum(np.interp(t, (0, t[-1]), (900, 260))) / SR) * (t / t[-1]) ** 2, .02, .01), T.dark, .12, 0, .4, late=True)  # it falls
    blow(m, d, 1.0, .1, 34)
    m.put(ends(rumble(m, 2.6) * np.exp(-tt(2.6) * 1.2), .01, .3), d, .8, 0, .2)
    hits = lambda q, s: taiko(m, q / 2.6, .9)
    last(m, T, "D", hits, ((.5, .5, 0), (.75, .5, 3), (1, .5, 7), (2.25, .5, 0), (2.5, .5, 7), (3.25, .5, 3), (4.5, .5, 0), (4.75, .5, 5), (5, .5, 7), (5.25, .5, 12), (6, .5, 0)))


def ringfall(m, T):
    f, h, d = T.open, T.hero, T.drop
    t = tt(1.4)
    m.put(ends(np.sin(2 * np.pi * np.cumsum(np.interp(t, (0, 1.4), (110, 440))) / SR) * np.sin(np.pi * t / 1.4), .02, .05), T.turn + 6, .13, 0, .6)
    for i, n in enumerate(("D3", "A3", "D4", "F4", "C5")):  # no weight: everything hangs
        m.put(pad(hz(n), 2.6, .9, .8), f - 4 + 3 * i, .16, (-.5, .5, -.2, .2, 0)[i], .7)
    m.put(boom(1.8, 34, 14), f, .5)
    for i in range(14):
        m.put(bell(hz(("D6", "A5", "F5", "C6", "E6")[i % 5]), 1.6, .4), f + 3 * i + m.rng.uniform(0, 2), .035, m.rng.uniform(-.8, .8), .7)
    for i in range(7):  # drums and moons fall into place
        k = h + 14 + 2.9 * i
        m.put(whoosh(m, .5, 300, 1300, .85), k - 13, .13, (-.7, .7)[i % 2], .4)
        m.put(taiko(m, (52, 70, 84, 96, 110, 90, 120)[i], .9), k, .32, (-.4, .4)[i % 2], .5)
        m.put(bell(hz(("D4", "F4", "A4", "C5", "D5", "F5", "A5")[i]), 1.8, .6), k, .13, (.4, -.4)[i % 2], .6)
    m.put(whoosh(m, 1.8, 240, 760, .6), h + 30, .16, 0, .6)
    last(m, T, "D", lambda q, s: plus(bell(q * 2, max(s, 2.2), .5), .8 * choir(q, max(s, .8), .15)) * .7, ((0, 2, 7), (2, 1, 8), (3, 1, 10), (4, 2.6, 16), (5, 1.6, 19)), quiet=True)


def goldenhour(m, T):
    f, h, d = T.open, T.hero, T.drop
    m.put(taiko(m, 64), f, .35)
    for i, n in enumerate(("A#2", "F3", "D4", "A4", "C5")):  # the sun comes up
        m.put(pad(hz(n), 1.9, 1.0, .4), f + 2 * i, .20, (-.4, .4, -.2, .2, 0)[i], .5)
    for i, (k, n) in enumerate(zip((f + 8, f + 15, f + 23, f + 30, f + 38), ("F5", "D5", "G5", "F5", "A#5"))):
        m.put(bell(hz(n), 1.5, .5), k, .12, (-.4, .4)[i % 2], .5)
        m.put(bassnote(hz(("A#2", "D3", "F3", "G3", "F3")[i]), .5), k, .34)
    phrase = ((h + 8, .5, "F4"), (h + 15, .22, "G4"), (h + 20, .22, "A#4"), (h + 25, .7, "D5"), (h + 40, .2, "C5"), (h + 45, .9, "A#4"))
    for k, sec, n in phrase:
        m.put(reed(hz(n), sec, m), k, .34, .05, .45)
    for i, k in enumerate((h + 15, h + 30, h + 45)):
        m.put(bassnote(hz(("A#2", "G2", "F2")[i]), .6), k - 15, .4)
        m.put(bassnote(hz(("F3", "D3", "A2")[i]), .6), k, .4)
        m.put(ends(filt(m.noise(.1), "bandpass", (2600, 6500)) * np.exp(-tt(.1) * 30)), k - 5, .10, .3)
    last(m, T, "A#", lambda q, s: reed(q, s, m), ((0, 1, 7), (1, .66, 9), (1.66, .34, 7), (2, 1, 12), (3, .66, 11), (3.66, .34, 9), (4, 2.7, 16)))


def jadeserpent(m, T):
    f, h, d = T.open, T.hero, T.drop
    for i, k in enumerate((T.turn + 4, T.turn + 9)):
        m.put(clack(m, 600), k, .4)
        m.put(taiko(m, 80, .6), k, .4)
    blow(m, f, 1.0, .1)
    def hiss(sec, a, b):  # its breath, low enough not to be sharp
        return whoosh(m, sec, a, b, .5)
    m.put(hiss(1.4, 700, 2300), f, .36, .5, .4)
    m.put(hiss(1.1, 1900, 600), f + 22, .28, -.5, .4)
    growl = lambda s: filt(wave(58, s, lambda q, k: k ** -1.1 * (.3 + bump(q, 300, 160)), .8, 7, 2.), "lowpass", 700) * shape(s, .12, .3)
    m.put(growl(1.2), f + 4, .28, 0, .4)
    flute = ("D4", "F4", "G4", "A4", "C5", "D5")  # a pentatonic way up, as it winds round the saxophone
    for i, n in enumerate(flute):
        m.put(reed(hz(n), .34 if i < 5 else 1.0, m), h + 8 * i, .24, (-.4, .4)[i % 2], .55)
    m.put(whoosh(m, 1.4, 300, 1100, .6), h, .28, 0, .4)
    m.put(taiko(m, 60), h + 14, .55)
    m.put(crash(m, 1.8, 1500, 5200), h + 14, .10, 0, .5)
    for k in range(h, T.dark - 4, 15):
        m.put(taiko(m, 66), k, .3)
        m.put(taiko(m, 98, .5), k + 7.5, .16, .3)
    m.put(growl(1.6), d + 30, .22, -.4, .5)
    last(m, T, "D", lambda q, s: reed(q, s, m), ((0, 1, 12), (1, .5, 10), (1.5, .5, 7), (2, 1, 8), (3, 1, 10), (4, 2.7, 16)))


def thornrose(m, T):
    f, h, d = T.open, T.hero, T.drop
    for i in range(7):  # the vines creep, the roses open
        m.put(pluck(hz(("G3", "A#3", "D4", "F4", "A4", "D5", "F5")[i]), 1.2, 1.8), DECIDE + 4 + 2.6 * i, .16, (-.5, .5)[i % 2], .5)
    m.put(whoosh(m, 1.3, 400, 1700, .3), f + 7, .36, 0, .5)
    m.put(taiko(m, 60), f + 9, .5)
    for i, n in enumerate(("D4", "G4", "B4", "D5", "G5", "B5")):
        m.put(bell(hz(n), 1.8, .5), f + 9 + 2 * i, .10, (-.5, .5)[i % 2], .6)
    line = ((h, .6, "D4"), (h + 14, .5, "G4"), (h + 29, .5, "B4"), (h + 44, .75, "A4"))
    for k, sec, n in line:
        m.put(bowed(hz(n), sec + .12), k, .42, -.05, .5)
        m.put(bowed(hz(n) / 2, sec + .12), k, .16, .3, .5)
    for i in range(4):
        m.put(pluck(hz(("B4", "D5", "G5", "B5")[i]), 1.4, 1.8), h + 14 + 6 * i, .15, (-.4, .4)[i % 2], .5)
    m.put(pad(hz("G2"), (d - T.dark) / FPS, .3, .03), T.dark, .22, 0, .4, late=True)
    m.put(whoosh(m, 1.4, 260, 1300, .3), d - 1, .4, 0, .4)
    last(m, T, "G", lambda q, s: bowed(q, s, .09) * 1.15 + bowed(q / 2, s, .1) * .5, ((0, 1.5, 7), (1.5, .5, 9), (2, 1, 12), (3, 1, 14), (4, 2.7, 16)))


def halcyon(m, T):
    f, h, d = T.open, T.hero, T.drop
    for i, n in enumerate(("G3", "D4", "G4", "B4", "D5")):  # it gets light
        m.put(choir(hz(n), 2.9, 1.1), T.turn + 6 + 2 * i, .14, (-.6, .6, -.3, .3, 0)[i], .7)
    m.put(whoosh(m, .8, 300, 900, .5), f - 4, .34, -.4, .5)  # wings
    m.put(whoosh(m, .8, 300, 900, .5), f, .34, .4, .5)
    m.put(boom(1.2, 44, 14), f, .35)
    for i, n in enumerate(("D5", "G5", "A5", "B5", "D6")):
        m.put(bell(hz(n), 2.0, .4), f + 6 + 6 * i, .08, (-.5, .5)[i % 2], .7)
    for k, sec, n in ((h, .9, "B4"), (h + 22, .5, "D5"), (h + 34, 1.0, "G5")):
        m.put(bowed(hz(n), sec + .15, .22), k, .34, 0, .6)
    m.put(whoosh(m, .6, 380, 1000, .5), h + 13, .3, 0, .5)
    for i, n in enumerate(("G4", "B4", "D5", "F#5", "A5")):
        m.put(pluck(hz(n), 1.8, 1.8), h + 16 + 3 * i, .14, (i - 2) / 3, .6)
    m.put(whoosh(m, 1.0, 260, 820, .4), d, .36, 0, .5)
    last(m, T, "G", lambda q, s: bowed(q * 2, s, .14) * .8 + choir(q, s, .12) * .8, ((0, 2, 7), (2, 1, 8), (3, 1, 10), (4, 2.7, 16)), quiet=True)


def sirencall(m, T):
    f, h, d = T.open, T.hero, T.drop
    def water(sec):
        x = np.zeros(int(sec * SR))
        for _ in range(int(sec * 26)):  # bubbles: short notes that slide up
            i, L = m.rng.integers(0, max(1, len(x) - 5200)), m.rng.integers(1800, 5000)
            q = m.rng.uniform(260, 900)
            t = np.arange(L) / SR
            x[i:i + L] += np.sin(2 * np.pi * (q * t + q * 2.2 * t * t)) * np.sin(np.pi * np.arange(L) / L) ** 2 * m.rng.uniform(.2, 1)
        return x
    blow(m, f, .8, .06)
    m.put(whoosh(m, 1.6, 240, 1100, .35), f, .42, 0, .5)
    m.put(water(1.6), f, .16, 0, .5)
    for i, n in enumerate(("A3", "C#4", "E4", "A4")):
        m.put(choir(hz(n), 1.7, .5), f + 4, .13, (-.5, .5, -.2, .2)[i], .6)
    m.put(water(2.0), h, .10, 0, .5)
    for i in range(6):
        m.put(bell(hz(("A4", "B4", "C#5", "E5", "F#5", "A5")[i]), 1.5, .5), h + 14 + 2.4 * i, .11, (i - 2.5) / 3, .5)
    for k, sec, n in ((h + 29, .55, "A4"), (h + 43, .3, "C#5"), (h + 50, .6, "E5")):  # the pearl sings
        m.put(choir(hz(n), sec + .2, .05), k, .42, 0, .6)
        m.put(choir(hz(n) / 2, sec + .2, .05), k, .2, .3, .6)
    m.put(taiko(m, 66), h + 29, .4)
    m.put(whoosh(m, 1.0, 260, 1300, .4), d - 2, .45, 0, .5)
    m.put(water(3.2), d, .10, 0, .5)
    last(m, T, "A", lambda q, s: plus(choir(q, s, .06) * 2.0, .3 * bell(q * 2, max(s, 1.), .4)), ((0, 1.5, 7), (1.5, .5, 9), (2, 1, 12), (3, .5, 11), (3.5, .5, 14), (4, 2.7, 16)))


def eclipse(m, T):
    f, h, d = T.open, T.hero, T.drop
    x = whoosh(m, 1.3, 1500, 120, .85)  # everything is pulled in
    m.put(x, T.turn + 1, .55, 0, .3)
    t = tt(1.1)
    m.put(ends(np.sin(2 * np.pi * np.cumsum(np.interp(t, (0, 1.1), (392, 49))) / SR) * (t / 1.1) ** 1.2, .02, .03), T.turn + 2, .20, 0, .4)
    for i in range(6):
        m.put(clack(m, 1500 - 170 * i), T.turn + 2 + 2.4 * i, .12, (-.7, .7)[i % 2], .3)  # the lamps go out
    m.put(ends(np.sin(2 * np.pi * 41 * tt(1.0)) * np.sin(np.pi * tt(1.0)) ** 2, .02, .05), f + 4, .4)
    blow(m, f + 24, 1.1, .12, 36)
    for i, n in enumerate(("A2", "E3", "A3", "C4")):
        m.put(choir(hz(n), 1.0, .04), f + 24, .2, (-.4, .4, -.2, .2)[i], .5)
    t0 = h + 26
    for i, n in enumerate(("A3", "C4", "E4", "G#4")):  # the light gets less and less
        m.put(pad(hz(n), 26 / FPS + .3, .3, .25), h, .24, (-.5, .5, -.2, .2)[i], .5)
    for i in range(5):
        m.put(taiko(m, 48, .7), h + 1 + 5.2 * i, .3 + .05 * i, 0, .4)
    m.put(swell(m, .8), t0 - 24, .4, 0, .3)
    blow(m, t0, 1.1, .16, 36)
    for i, n in enumerate(("A2", "E3", "A3", "C4", "E4")):
        m.put(choir(hz(n), 1.3, .04), t0, .2, (-.5, .5, -.2, .2, 0)[i], .6)
        m.put(horns(hz(n) / 2, 1.3), t0, .12, (.4, -.4, .2, -.2, 0)[i], .4)
    m.put(boom(.5, 44, 10), T.dark + 2, .4, 0, .3, late=True)  # a heart
    m.put(boom(.5, 44, 10), T.dark + 7, .3, 0, .3, late=True)
    last(m, T, "A", lambda q, s: choir(q, s, .05) * 1.7 + horns(q / 2, s, .04) * .4, ((0, 1.5, 12), (1.5, .5, 10), (2, 1, 8), (3, 1, 10), (4, 2.7, 16)))


KEYS = {"guitar": "E", "keyboard": "C", "drum": "D", "sax": "A#", "violin": "G", "mic": "A"}


# ---------------------------------------------------------------- the room, and the last touch
def room(seed, sec=2.0):
    r = np.random.default_rng(seed)
    t = tt(sec)
    x = filt(filt(r.standard_normal(len(t)), "lowpass", 3800), "highpass", 160) * np.exp(-t * 3.3) * np.clip(t / .012, 0, 1)
    return x / np.sqrt((x ** 2).sum())


def film(item):
    T = Marks(item)
    m = Mix(T.end, sum(map(ord, T.case)))  # the same noise in the part both films share
    m.put(boom(.5, 70, 40), LIGHTS, .3)
    m.put(clack(m, 800), LIGHTS, .22, 0, .5)
    globals()[T.case](m, T)
    lock(m, T, KEYS[T.case])
    globals()[item](m, T)
    rooms = room(1), room(2)

    def out(dry, wet):
        return dry + .62 * np.stack([fftconvolve(wet[:, i], rooms[i])[:len(dry)] for i in range(2)], 1)
    # everything up to T.dark, then a breath, then the rest: the first part must not sound into the second
    cut = int(T.drop / FPS * SR)
    a_dry, a_wet, b_dry, b_wet = m.dry.copy(), m.wet.copy(), m.dry.copy(), m.wet.copy()
    a_dry[cut - 960:] = a_wet[cut - 960:] = 0
    b_dry[:cut - 960] = b_wet[:cut - 960] = 0
    a = out(a_dry, a_wet)
    k = int(T.dark / FPS * SR)
    fade = np.ones(len(a))
    fade[k:cut] = np.exp(-np.arange(cut - k) / (.055 * SR))
    fade[cut:] = 0
    y = a * fade[:, None] + out(b_dry, b_wet)
    l_dry, l_wet = np.zeros_like(m.dry), np.zeros_like(m.wet)
    for x, f, gain, pan, send in m.after:
        m._put(l_dry, l_wet, x, f, gain, pan, send)
    y = (y + out(l_dry, l_wet))[:m.n]
    y = np.stack([filt(y[:, i], "highpass", 28) for i in range(2)], 1)
    # more of what a phone can play, a little less of what only a cinema can, and no edge
    y = np.stack([y[:, i] - .30 * filt(y[:, i], "lowpass", 65) + .75 * filt(y[:, i], "bandpass", (700, 4200), 1) - .3 * filt(y[:, i], "highpass", 7000) for i in range(2)], 1)
    y = np.tanh(y * 1.05)
    n = int(.35 * SR)
    y[-n:] *= np.cos(np.linspace(0, np.pi / 2, n))[:, None] ** 1.5
    return y * .84 / np.abs(y).max()


def share(x, f):
    """How much of the energy lies above f."""
    s = np.abs(np.fft.rfft(x)) ** 2
    return s[np.fft.rfftfreq(len(x), 1 / SR) > f].sum() / s.sum()


def main():
    test = sys.argv[1:2] == ["--test"]
    if sys.argv[1:2] == ["--real"]:
        import real

        real.install(globals(), sys.argv[2])
        del sys.argv[1:3]
    out = (sys.argv[2 if test else 1:] or ["-"])[0]
    if out.startswith("-"):
        sys.exit(__doc__)
    os.makedirs(out, exist_ok=True)
    if test:
        m = Mix(30, 1)
        for name, v, notes in (("lead", lead, ("E2", "E4", "G#5")), ("reed", lambda f, s: reed(f, s, m), ("D4", "F4", "D6")), ("bowed", bowed, ("G3", "B4", "B6")), ("choir", choir, ("A2", "C#5", "C#6")), ("horns", horns, ("G1", "E3")),
                               ("bell", bell, ("A3", "E7")), ("pluck", pluck, ("E3", "C7")), ("pad", pad, ("C2", "B4"))):
            for n in notes:
                x = v(hz(n), 1.2)
                e = [np.sqrt((x[int(a * SR):int(b * SR)] ** 2).mean()) for a, b in ((.0, .2), (.4, .6), (.9, 1.1))]
                s = np.abs(np.fft.rfft(x * np.hanning(len(x))))
                q = np.fft.rfftfreq(len(x), 1 / SR)
                f0 = hz(n)
                on = np.abs(q / f0 - np.round(q / f0)) * f0 < 14 + .02 * q
                print(f"{name:6s} {n:3s} above 3 kHz {100 * share(x, 3000):5.1f}%  above 6 kHz {100 * share(x, 6000):4.1f}%  off its harmonics {100 * (s[~on] ** 2).sum() / (s ** 2).sum():4.1f}%  loud at start, middle, end {e[0]:.2f} {e[1]:.2f} {e[2]:.2f}")
        return
    for item in sys.argv[2:] or [i for _, i in FILMS]:
        T, y = Marks(item), film(item)
        path = os.path.join(out, item + ".wav")
        wavfile.write(path, SR, (y * 32767).astype(np.int16))
        x = y.mean(1)
        rms = lambda a, b: 20 * np.log10(np.sqrt((x[int(a / FPS * SR):int(b / FPS * SR)] ** 2).mean()) + 1e-9)
        parts = " ".join(f"{n} {rms(a, b):.0f}" for n, a, b in (("case", 0, LOCK), ("lock", LOCK, T.open), ("open", T.open, T.hero), ("hero", T.hero, T.dark), ("breath", T.dark + 5, T.drop - 1), ("drop", T.drop, T.end)))
        print(f"{item:12s} {len(y) / SR:.2f} s, dB {parts} | above 3 kHz {100 * share(x, 3000):.1f}%, above 6 kHz {100 * share(x, 6000):.1f}% | left/right {np.corrcoef(y.T)[0, 1]:.2f}", flush=True)


if __name__ == "__main__":
    main()
