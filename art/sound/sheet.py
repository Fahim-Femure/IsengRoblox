"""Cuts the raw sounds of generate.py, picks the best tries and lays all of them into one file for Roblox.

python sheet.py cut <raw> <cut>            every try, cut and brought to the same loudness, and a table of how good they are
python sheet.py build <cut> <out.ogg>      the best ones (or those in picks.json) in one file, and config/soundSheet.luau

Needs numpy, scipy and imageio_ffmpeg. Nobody hears anything here: the numbers find tries that begin late, hiss, or are
almost silent. Which one sounds right is for a person to say; picks.json keeps that.
"""
import glob
import json
import os
import re
import subprocess
import sys

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, resample_poly, sosfilt

from prompts import CASES, GAME

HERE = os.path.dirname(os.path.abspath(__file__))
CONFIG = os.path.join(HERE, "..", "..", "src", "shared", "config", "soundSheet.luau")
ALL = GAME | CASES
SR = 48000
GAP = 0.5  # seconds of silence between two sounds, so that a player that stops late stays silent
LOUD = -15.0  # dB of the loudest tenth of a second, weighted like an ear hears
PEAK = 10 ** (-1 / 20)


def db(x):
    return 20 * np.log10(max(float(x), 1e-9))


def level(x, seconds):
    """RMS over a window that moves over the sound, both channels together."""
    n = max(1, int(seconds * SR))
    power = np.cumsum(np.concatenate([[0], (x ** 2).mean(1)]))
    if len(x) <= n:
        return np.array([np.sqrt(power[-1] / max(1, len(x)))])
    return np.sqrt(np.maximum(0, power[n:] - power[:-n]) / n)


def heard(x):
    """Less of the low end, as an ear hears it, and as the speaker of a phone plays it."""
    return sosfilt(butter(1, 120, "high", fs=SR, output="sos"), x, axis=0)


def limit(x, top=PEAK):
    """Holds back only the moments that are over the top."""
    over = np.maximum(1, np.abs(x).max(1) / top)
    n = int(.004 * SR)
    if over.max() <= 1:
        return x
    wide = np.max(np.lib.stride_tricks.sliding_window_view(np.pad(over, n, mode="edge"), 2 * n + 1), axis=1)
    smooth = np.convolve(np.pad(wide, n, mode="edge"), np.hanning(2 * n + 1) / np.hanning(2 * n + 1).sum(), "valid")
    return np.clip(x / np.maximum(smooth, 1)[:, None], -top, top)


def strongest(env, top):
    """From where to where the loudest sound goes; a pause of more than 0.09 s ends it."""
    loud = np.nonzero(env > top * 10 ** (-34 / 20))[0]
    parts = np.split(loud, np.nonzero(np.diff(loud) > int(.09 * SR))[0] + 1)
    best = max(parts, key=lambda p: env[p].max())
    return int(best[0]), int(best[-1])


def cut(path, longest, what):
    """The sound from where it begins to where it is over, and what is wrong with it (0 = nothing)."""
    rate, raw = wavfile.read(path)
    x = raw.astype(np.float64) / 32768
    if x.ndim == 1:
        x = np.stack([x, x], 1)
    x = resample_poly(x, 160, 147, axis=0) if rate == 44100 else x
    x = sosfilt(butter(2, 28, "high", fs=SR, output="sos"), x, axis=0)
    env = level(x, .01)
    top = env.max()
    if db(top) < -45:
        return None, {"bad": 99, "why": "silent"}
    first = int(np.argmax(env > top * 10 ** (-24 / 20)))
    start = max(0, first - int(.004 * SR))
    after = np.nonzero(env > top * 10 ** (-42 / 20))[0]
    last = int(after[-1])
    if what == "one":
        begin, last = strongest(env, top)
        first = begin + int(np.argmax(env[begin:last + 1] > top * 10 ** (-24 / 20)))
        start = max(0, first - int(.004 * SR))
    end = min(len(x), last + int(.02 * SR), start + int(longest * SR))
    y = x[start:end].copy()
    fade_in, fade_out = int(.002 * SR), min(len(y) // 2, int(max(.03, .25 * longest) * SR))
    y[:fade_in] *= np.linspace(0, 1, fade_in)[:, None]
    if start + int(longest * SR) <= last:  # cut off before it was over
        y[-fade_out:] *= (np.cos(np.linspace(0, np.pi, fade_out)) / 2 + .5)[:, None]
    else:
        n = min(len(y) // 2, int(.03 * SR))
        y[-n:] *= np.linspace(1, 0, n)[:, None]
    y *= 10 ** ((LOUD - db(level(heard(y), .1).max())) / 20)
    pushed = db(np.abs(y).max() / PEAK)
    y = limit(y)
    late = first / SR
    rise = float(np.argmax(level(y, .01) > level(y, .01).max() * .7)) / SR
    noise = db(np.percentile(env, 5)) - db(top)
    # How much of it falls away at the end; for "one" other sounds in the try do no harm.
    left = max(0, 1 - (x[start:end] ** 2).sum() / max(1e-9, (x[start:max(end, last)] ** 2).sum()))
    late = 0 if what == "one" else late
    bad = 4 * min(1, late) + max(0, (noise + 50) / 10) + 2 * left + max(0, pushed - 4) * .25
    return y, {"bad": round(float(bad), 2), "late": round(late, 2), "rise": round(rise, 2), "noise": round(noise), "left": round(float(left), 2),
               "pushed": round(float(pushed), 1), "length": round(len(y) / SR, 2)}


def tries(folder, name):
    return sorted(glob.glob(f"{folder}/{name}_[0-9][0-9].wav"))


def cut_all(raw, out):
    os.makedirs(out, exist_ok=True)
    table = {}
    for name, (_, _, longest, what, _) in ALL.items():
        for path in tries(raw, name):
            key = os.path.basename(path)[:-4]
            y, about = cut(path, longest, what)
            table[key] = about
            if y is not None:
                wavfile.write(f"{out}/{key}.wav", SR, (y * 32767).astype(np.int16))
            print(key, about)
    with open(f"{out}/table.json", "w") as f:
        json.dump(table, f, indent=1)


def picked(folder, name, kept):
    path = os.path.join(HERE, "picks.json")
    chosen = json.load(open(path)).get(name) if os.path.exists(path) else None
    if chosen:
        return [f"{name}_{n:02d}" for n in chosen]
    table = json.load(open(f"{folder}/table.json"))
    mine = [k for k in table if re.fullmatch(name + r"_\d\d", k) and table[k]["bad"] < 90]
    return sorted(mine, key=lambda k: table[k]["bad"])[:kept]


def build(folder, out):
    import imageio_ffmpeg

    parts, places, at = [np.zeros((int(GAP * SR), 2))], {}, GAP
    for name, (_, kept, _, _, _) in GAME.items():
        places[name] = []
        for key in picked(folder, name, kept):
            y = wavfile.read(f"{folder}/{key}.wav")[1] / 32767
            places[name].append((at, len(y) / SR))
            rest = int(np.ceil((len(y) / SR + GAP) * 100) / 100 * SR) - len(y)
            parts += [y, np.zeros((rest, 2))]
            at += (len(y) + rest) / SR
    whole = np.concatenate(parts)
    wav = out[:-4] + ".wav"
    wavfile.write(wav, SR, (whole * 32767).astype(np.int16))
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-y", "-v", "error", "-i", wav, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "6", out],
                   check=True, stdin=subprocess.DEVNULL)
    os.remove(wav)
    with open(CONFIG, encoding="utf-8") as f:
        text = f.read()
    lines = "".join(
        f"\t\t{name} = {{ " + ", ".join(f"{{ at = {a:.2f}, length = {n:.2f} }}" for a, n in list_) + " },\n" for name, list_ in places.items())
    text = re.sub(r"\tcues = \{.*?\n?\t?\},\n\}\n", lambda _: "\tcues = {\n" + lines + "\t},\n}\n", text, flags=re.S)
    with open(CONFIG, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print(f"{out}: {len(whole) / SR:.1f} s, {sum(map(len, places.values()))} sounds, {os.path.getsize(out) / 1e6:.2f} MB")


if __name__ == "__main__":
    {"cut": cut_all, "build": build}[sys.argv[1]](*sys.argv[2:])
