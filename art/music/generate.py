"""Makes the raw songs with Stable Audio 3 Small Music, on this computer (PLAN_MUSIK.md).

D:/stable-audio/app/.venv/Scripts/python generate.py <out> [name ..] [--tries N]

Writes <out>/<name>_<try>.wav, three of each if nothing else is said. What is there already is left alone, so it can be
stopped and started again. The model lies in D:/stable-audio/model-music (not in git): model.safetensors and
model_config.json of huggingface.co/stabilityai/stable-audio-3-small-music, whose licence the owner has to accept. The part
that reads the words is the same as that of the sounds, in D:/stable-audio/model.
"""
import importlib.util
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "sound"))  # for the prompts that the other generate.py asks for
spec = importlib.util.spec_from_file_location("sound_generate", os.path.join(HERE, "..", "sound", "generate.py"))
sounds = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sounds)

import soundfile
import torch

from songs import ALL, SECONDS, TAGS

MODEL = os.environ.get("MUSIC_MODEL", "D:/stable-audio/model-music")


def main():
    args, tries = sys.argv[1:], 3
    if "--tries" in args:
        i = args.index("--tries")
        tries = int(args[i + 1])
        del args[i:i + 2]
    out, names = args[0], args[1:] or list(ALL)
    os.makedirs(out, exist_ok=True)
    sounds.be_polite()
    began = time.time()
    model = sounds.load(MODEL)
    print(f"loaded in {time.time() - began:.0f} s", flush=True)
    for name in names:
        for n in range(1, tries + 1):
            path = f"{out}/{name}_{n:02d}.wav"
            if os.path.exists(path):
                continue
            t = time.time()
            audio = model.generate(prompt=[TAGS + ALL[name][1]], duration=SECONDS, batch_size=1, seed=3000 + n)
            soundfile.write(path, audio[0].T.numpy(), 44100, subtype="PCM_16")
            print(f"{name} {n}: {time.time() - t:.0f} s", flush=True)


if __name__ == "__main__":
    with torch.inference_mode():
        main()
