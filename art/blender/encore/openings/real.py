"""Recorded-sounding blows, air, glass, fire and people for the openings, in place of those that sound.py makes from noise.

sound.py --real <folder of cut sounds> <out> [instrument ..]

The sounds come from Stable Audio 3 (art/sound). Every one takes the place of a voice of sound.py and gets its loudness, so
the balance of the scenes stays as it was; the melodies stay as they are. A little of the old voice is left below it.
"""
import json
import os
import re
import sys

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, resample, sosfilt

SR = 48000
SOUND = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "sound")
PICKS = os.path.join(SOUND, "picks.json")
LOUDER, AIR = 10 ** (2 / 20), .45  # the whole track, and how much more there is above 2.5 kHz

sys.path.insert(0, SOUND)
from sheet import limit  # noqa: E402


def loudest(x):
    """RMS of the loudest twentieth of a second."""
    x = x if x.ndim == 1 else x.mean(1)
    n = min(len(x), int(.05 * SR))
    c = np.cumsum(np.concatenate([[0], x ** 2]))
    return float(np.sqrt((c[n:] - c[:-n]).max() / n)) + 1e-9


class Shelf:
    """The cut sounds by name. Those of one name take turns, from the start again in every film, because the first part of
    the two films of a case has to be the same."""

    def __init__(s, folder):
        table = json.load(open(f"{folder}/table.json"))
        picks = json.load(open(PICKS)) if os.path.exists(PICKS) else {}
        s.all, s.turn = {}, {}
        for name in sorted({k.rsplit("_", 1)[0] for k in table if k.startswith("case_")}):
            keys = [f"{name}_{n:02d}" for n in picks.get(name, [])]
            keys = keys or sorted((k for k in table if re.fullmatch(name + r"_\d\d", k) and table[k]["bad"] < 90), key=lambda k: table[k]["bad"])[:3]
            s.all[name] = [wavfile.read(f"{folder}/{k}.wav")[1] / 32767 for k in keys]

    def take(s, name):
        i = s.turn.get(name, 0)
        s.turn[name] = i + 1
        return s.all[name][i % len(s.all[name])]


def fit(x, n):
    """Exactly n samples of it, without a click at the end."""
    y = x[:n].copy()
    k = min(len(y) // 3, int(.12 * SR))
    if len(x) > n and k:
        ramp = np.linspace(1, 0, k)
        y[-k:] *= ramp if y.ndim == 1 else ramp[:, None]
    return np.concatenate([y, np.zeros((n - len(y),) + y.shape[1:])]) if len(y) < n else y


def like(x, old, k=1.):
    return x * (k * loudest(old) / loudest(x))


def mono(x):
    return x.mean(1)


def install(g, folder):
    """Puts them into the names of sound.py (`g`: its globals)."""
    shelf = Shelf(folder)
    old = {name: g[name] for name in ("thud", "clack", "crash", "whoosh", "swell", "crackle", "blow", "fire", "thunder", "rumble", "people", "film")}

    def mix(name, x, keep, k=1.):
        """The old voice, mostly replaced."""
        y = mono(shelf.take(name))
        n = max(len(x), min(len(y), int(1.5 * SR)))
        return keep * np.concatenate([x, np.zeros(n - len(x))]) + like(fit(y, n), x, k)

    def exact(name, x, keep, k=1.):
        """As long as the old one: some scores multiply it with a curve."""
        y = mono(shelf.take(name))
        while len(y) < len(x):  # goes on with itself, one end over the other
            o = min(len(y) // 3, int(.4 * SR))
            u = np.linspace(0, 1, o)
            y = np.concatenate([y[:-o], y[-o:] * (1 - u) + y[:o] * u, y[o:]])
        return keep * x + like(fit(y, len(x)), x, k)

    def thud(m, sec=.5, low=420):
        return mix("case_thud", old["thud"](m, sec, low), .5)

    def clack(m, f=1500.):
        x = old["clack"](m, f)
        return mix("case_tick" if f >= 1700 else "case_lock", x, .3, 1.2)

    def crash(m, sec=2.2, low=2600, high=9000):
        return exact("case_crash", old["crash"](m, sec, low, high), .15, 1.3)

    def ending(name, n):
        """The last n samples up to where it is loudest."""
        y = mono(shelf.take(name))
        w = int(.05 * SR)
        top = int(np.argmax(np.convolve(y ** 2, np.ones(w), "same"))) + w // 2
        y = y[max(0, top - n):top]
        y = np.concatenate([np.zeros(n - len(y)), y])
        k = min(n // 2, int(.25 * SR))
        y[:k] *= np.linspace(0, 1, k)
        y[-int(.012 * SR):] *= np.linspace(1, 0, int(.012 * SR))
        return y

    def whoosh(m, sec, f0, f1, peak=.7):
        x = old["whoosh"](m, sec, f0, f1, peak)
        if peak > .9:  # it goes up to a blow
            return .4 * x + like(ending("case_riser", len(x)), x, .9)
        y = mono(shelf.take("case_whoosh"))
        y = resample(y, int(np.clip(len(x), .65 * len(y), 1.5 * len(y))))  # slower or faster, like a larger or smaller thing
        at = int(np.argmax(np.convolve(y ** 2, np.ones(2400), "same"))) - int(peak * len(x))
        y = y[at:] if at > 0 else np.concatenate([np.zeros(-at), y])
        return .35 * x + like(fit(y, len(x)), x, 1.1)

    def swell(m, sec, top=3200):
        x = old["swell"](m, sec, top)
        return .6 * x + like(ending("case_riser", len(x)), x, .8)

    def crackle(m, sec, rate, f=(1400, 4200)):
        x = old["crackle"](m, sec, rate, f)
        name = "case_rumble" if f[1] < 1500 else "case_shatter" if rate >= 80 or sec < .3 else "case_shine" if f[0] >= 1500 else "case_crackle"
        return exact(name, x, .4, 1.1)

    def blow(m, f, gain=1., crash_=.12, deep=46.):
        old["blow"](m, f, gain * .72, 0, deep)
        y = shelf.take("case_boom")
        m.put(y / np.abs(y).max(), f, .95 * gain, 0, .12)
        if crash_:
            m.put(crash(m, 2.4), f, crash_ * gain, 0, .5)

    def film(item):
        shelf.turn.clear()
        y = old["film"](item)
        y = y + AIR * sosfilt(butter(1, 2500, "high", fs=SR, output="sos"), y, axis=0)
        return limit(y * LOUDER, 10 ** (-2 / 20))

    g.update(
        thud=thud, clack=clack, crash=crash, whoosh=whoosh, swell=swell, crackle=crackle, blow=blow, film=film,
        fire=lambda m, sec: exact("case_fire", old["fire"](m, sec), .2, 1.2),
        thunder=lambda m: mix("case_thunder", old["thunder"](m), .4, 1.2),
        rumble=lambda m, sec: exact("case_rumble", old["rumble"](m, sec), .5, 1.),
        people=lambda m, sec: exact("case_crowd", old["people"](m, sec), .15, 1.8),
    )
