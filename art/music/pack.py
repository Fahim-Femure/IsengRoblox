"""Cuts the raw songs of generate.py, makes a page to choose from, and lays the chosen ones into files for Roblox.

python pack.py cut <raw> <cut>                  the best 20.5 seconds of every try, all equally loud
python pack.py page <cut> <page folder>         a page to listen and choose (picks.json keeps what was chosen)
python pack.py build <cut> <folder>             one ogg for every 6.5 minutes, and config/songs.luau
python pack.py id <file name> <asset number>    puts the number of an uploaded file into config/songs.luau

Needs numpy, scipy and imageio_ffmpeg. Nobody hears anything here: the numbers find songs that are silent or fall apart.
"""
import base64
import glob
import json
import os
import re
import subprocess
import sys

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, resample_poly, sosfilt

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.append(os.path.join(HERE, "..", "sound"))

from songs import ALL, BANDS, CLIENTS, KEEP

CONFIG = os.path.join(HERE, "..", "..", "src", "shared", "config", "songs.luau")
SR = 48000
GAP = 1.0  # seconds of silence between two songs
MOST = 6.5 * 60  # seconds in one file: Roblox takes 7 minutes
LOUD = -17.0  # dB over the whole song, weighted like an ear hears
TOP = 10 ** (-1 / 20)
# One file per song: 50 MB at once is too much for a page, and for one file of a page.
LOADER = """(async()=>{
  say.textContent='Siap, silakan ketuk';show();
  for(const cue of new Set(pads.map(b=>b.dataset.cue)))await load(cue).catch(()=>{});
})();
"""
LOAD = """const files={};
const load=cue=>files[cue]??=fetch(cue+'.json').then(r=>{if(!r.ok)throw r.status;return r.json()}).then(x=>Object.assign(sounds,x)).catch(e=>{delete files[cue];throw e});
let asked=0;
const play=async(cue,src)=>{
  const mine=++asked;
  if(!sounds[src]){say.textContent='Memuat lagu';try{await load(cue)}catch{say.textContent='Lagu gagal dimuat, ketuk sekali lagi';return}show()}
  if(mine!==asked)return;
  now=player(src);now.play().catch(()=>{});
};
"""


def db(x):
    return 20 * np.log10(np.maximum(x, 1e-9))


def heard(x):
    """Less of the low end, as an ear hears it, and as the speaker of a phone plays it."""
    return sosfilt(butter(1, 120, "high", fs=SR, output="sos"), x, axis=0)


def limit(x):
    """Holds back only the moments that are over the top."""
    n = int(.004 * SR)
    over = np.maximum(1, np.abs(x).max(1) / TOP)
    wide = np.max(np.lib.stride_tricks.sliding_window_view(np.pad(over, n, mode="edge"), 2 * n + 1), axis=1)
    shape = np.hanning(2 * n + 1)
    smooth = np.convolve(np.pad(wide, n, mode="edge"), shape / shape.sum(), "valid")
    return np.clip(x / np.maximum(smooth, 1)[:, None], -TOP, TOP)


def envelope(x, step=.05):
    n = int(step * SR)
    y = heard(x)[:len(x) // n * n].reshape(-1, n, 2)
    return np.sqrt((y ** 2).mean((1, 2)))


def cut(path):
    rate, raw = wavfile.read(path)
    x = raw.astype(np.float64) / 32768
    x = x if x.ndim == 2 else np.stack([x, x], 1)
    x = resample_poly(x, 160, 147, axis=0) if rate == 44100 else x
    x = sosfilt(butter(2, 28, "high", fs=SR, output="sos"), x, axis=0)
    env, step = envelope(x), .05
    if db(env.max()) < -45:
        return None, {"bad": 99, "why": "silent"}
    need = int(KEEP / step)
    if len(env) <= need:
        return None, {"bad": 99, "why": "too short"}
    # The stretch that is fullest and has the fewest holes, and begins on a stroke.
    power = np.convolve(env ** 2, np.ones(need) / need, "valid")
    holes = np.convolve(db(env) < db(np.median(env)) - 20, np.ones(need) / need, "valid")
    rise = np.concatenate([[0], np.maximum(0, np.diff(db(env)))])[:len(power)]
    score = db(np.sqrt(power)) - 30 * holes + .25 * np.minimum(rise, 12)
    at = int(np.argmax(score))
    start = max(0, int((at * step - .03) * SR))
    y = x[start:start + int(KEEP * SR)].copy()
    a, b = int(.02 * SR), int(1.2 * SR)
    y[:a] *= np.linspace(0, 1, a)[:, None]
    y[-b:] *= (np.cos(np.linspace(0, np.pi, b)) / 2 + .5)[:, None]
    y *= 10 ** ((LOUD - db(np.sqrt((heard(y) ** 2).mean()))) / 20)
    pushed = float(db(np.abs(y).max() / TOP))
    return limit(y), {"bad": round(float(10 * holes[at]) + max(0, pushed - 6) * .3, 2), "from": round(at * step, 2),
                      "holes": round(float(holes[at]), 3), "pushed": round(pushed, 1)}


def cut_all(raw, out):
    os.makedirs(out, exist_ok=True)
    table = {}
    for name in ALL:
        for path in sorted(glob.glob(f"{raw}/{name}_[0-9][0-9].wav")):
            key = os.path.basename(path)[:-4]
            y, table[key] = cut(path)
            if y is not None:
                wavfile.write(f"{out}/{key}.wav", SR, (y * 32767).astype(np.int16))
            print(key, table[key])
    with open(f"{out}/table.json", "w") as f:
        json.dump(table, f, indent=1)


def tries(folder, name):
    """What was picked first, then the others from good to bad."""
    table = json.load(open(f"{folder}/table.json"))
    mine = sorted((k for k in table if k.rsplit("_", 1)[0] == name and table[k]["bad"] < 90), key=lambda k: table[k]["bad"])
    path = os.path.join(HERE, "picks.json")
    chosen = json.load(open(path)).get(name) if os.path.exists(path) else None
    return sorted(mine, key=lambda k: k != f"{name}_{chosen}")


def ffmpeg(*args):
    import imageio_ffmpeg

    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-y", "-v", "error", *args], check=True, stdin=subprocess.DEVNULL)


def page(folder, out):
    from audition import PAGE

    os.makedirs(out, exist_ok=True)
    sections, made, size, count = "", 0, 0, 0
    for title, list_ in (("Klien", CLIENTS), ("Band istimewa", BANDS)):
        cards = ""
        for name, (label, _) in list_.items():
            keys = tries(folder, name)[:3]
            if not keys:
                continue
            count += 1
            pads, packed = "", {}
            for i, key in enumerate(keys, 1):
                mp3 = f"{out}/{key}.mp3"
                ffmpeg("-i", f"{folder}/{key}.wav", "-map_metadata", "-1", "-b:a", "128k", mp3)
                packed[key] = base64.b64encode(open(mp3, "rb").read()).decode()
                os.remove(mp3)
                pads += f'<button data-cue="{name}" data-take="{key[-2:]}" data-src="{key}" aria-pressed="false" aria-label="{label}, pilihan {i}">{i}</button>'
            pads += f'<button data-cue="{name}" data-take="lagi" data-src="" aria-pressed="false" style="grid-column:1/-1;min-height:44px;font-size:15px">Buat lagi</button>'
            with open(f"{out}/{name}.json", "w") as f:
                json.dump(packed, f, indent=0)
            made, size = made + len(packed), size + os.path.getsize(f"{out}/{name}.json")
            cards += f"<div><h3>{label}</h3><div class=pads>{pads}</div></div>"
        if cards:
            sections += f"<section><h2>{title}</h2><div class=grid>{cards}</div></section>"
    text = PAGE.replace("Contoh suara game", "Contoh lagu klien").replace("contoh efek suara", "contoh lagu")
    text = text.replace("Pilihan suara: ", "Pilihan lagu: ").replace("localStorage.getItem('picks'", "localStorage.getItem('songs'")
    text = text.replace("localStorage.setItem('picks'", "localStorage.setItem('songs'")
    a, b = text.index("(async()=>{"), text.index("const player=")
    text = text[:a] + text[b:]
    for old, new in (
        ("sounds=null;", "sounds={};"),
        ("  if(src&&!sounds)return;\n", ""),
        ("  if(src){now=player(src);now.play().catch(()=>{})}\n", "  asked++;\n"),
        ("const show=", LOAD + "const show="),
        ("  show();\n});", "  show();\n  if(src)play(cue,src);\n});\n" + LOADER.rstrip()),
    ):
        assert text.count(old) == 1, old
        text = text.replace(old, new)
    with open(f"{out}/index.html", "w", encoding="utf-8") as f:
        f.write(text.replace("__SECTIONS__", sections).replace("__COUNT__", str(count)))
    print(count, "songs,", made, "tries,", round(size / 1e6, 1), "MB")


def write(songs):
    """`songs`: (name, file, id, at, length)."""
    with open(CONFIG, encoding="utf-8") as f:
        head = f.read().split("local songs:")[0]
    body = "".join(f"\t{n} = {{ id = {i}, at = {a:.2f}, length = {s:.2f} }}, -- {f}\n" for n, f, i, a, s in songs)
    with open(CONFIG, "w", encoding="utf-8", newline="\n") as f:
        f.write(head + "local songs: { [string]: Song } = {\n" + body + "}\n\nreturn songs\n")


def build(folder, out):
    os.makedirs(out, exist_ok=True)
    files, songs = [], []
    for name in ALL:
        keys = tries(folder, name)
        if not keys:
            print("no song for", name)
            continue
        y = wavfile.read(f"{folder}/{keys[0]}.wav")[1]
        if not files or sum(map(len, files[-1])) / SR + len(y) / SR + GAP > MOST:
            files.append([np.zeros((int(GAP * SR), 2), np.int16)])
        songs.append((name, f"encore_songs_{len(files)}", 0, sum(map(len, files[-1])) / SR, len(y) / SR))
        files[-1] += [y, np.zeros((int(GAP * SR), 2), np.int16)]
    for i, parts in enumerate(files, 1):
        path = f"{out}/encore_songs_{i}"
        whole = np.concatenate(parts)
        wavfile.write(path + ".wav", SR, whole)
        ffmpeg("-i", path + ".wav", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "5", path + ".ogg")
        os.remove(path + ".wav")
        print(f"{path}.ogg: {len(whole) / SR:.0f} s, {os.path.getsize(path + '.ogg') / 1e6:.1f} MB")
    write(songs)


def number(file, asset):
    with open(CONFIG, encoding="utf-8") as f:
        text = f.read()
    text, n = re.subn(r"id = \d+(,[^\n]*-- " + re.escape(file) + r"\n)", lambda m: f"id = {int(asset)}{m[1]}", text)
    with open(CONFIG, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print(n, "songs are in", file)


if __name__ == "__main__":
    {"cut": cut_all, "page": page, "build": build, "id": number}[sys.argv[1]](*sys.argv[2:])
