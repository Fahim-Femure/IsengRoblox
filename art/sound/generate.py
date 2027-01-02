"""Makes the raw sounds with Stable Audio 3 Small SFX, on this computer (PLAN_SUARA.md).

D:/stable-audio/app/.venv/Scripts/python generate.py <out> [name ..] [--tries N]

Writes <out>/<name>_<seed>.wav, N for each one that is kept in the end, two N at least; sheet.py picks and cuts. What is there already is
left alone. The model and the program lie in D:/stable-audio (not in git); the model asks for a licence to be accepted.
"""
import ctypes
import json
import os
import sys
import time

os.environ["HF_HUB_OFFLINE"] = "1"  # everything is here already

import soundfile
import torch
from safetensors import safe_open
from stable_audio_3.factory import create_diffusion_cond_from_config
from stable_audio_3.loading_utils import remap_state_dict_keys
from stable_audio_3.model import StableAudioModel

from prompts import CASES, GAME

MODEL = "D:/stable-audio/model"
THREADS, AT_ONCE = 6, 2  # so that the computer can be used meanwhile
ALL = GAME | CASES


def load(folder=MODEL):
    with open(f"{folder}/model_config.json") as f:
        config = json.load(f)
    for c in config["model"]["conditioning"]["configs"]:
        if c["type"] == "t5gemma":
            c["config"].pop("repo_id"), c["config"].pop("subfolder")
            c["config"]["model_path"] = f"{MODEL}/t5gemma-b-b-ul2"
    model = create_diffusion_cond_from_config(config)
    # One tensor after the other: their own loader holds all of it twice, which is too much for this computer.
    own, left = model.state_dict(), set()
    with safe_open(f"{folder}/model.safetensors", framework="numpy") as f, torch.no_grad():
        for key in f.keys():
            name = next(iter(remap_state_dict_keys({key: None}, own)))
            if name in own and tuple(own[name].shape) == tuple(f.get_slice(key).get_shape()):
                own[name].copy_(torch.from_numpy(f.get_tensor(key)))
            else:
                left.add(key)
    assert not left, f"not in the model: {sorted(left)[:5]}"
    model.eval().requires_grad_(False)
    model.use_lora, model.lora_names = False, []
    return StableAudioModel(model, config, "cpu", False)


def be_polite():
    """Everything else on this computer goes first."""
    torch.set_num_threads(THREADS)
    if os.name == "nt":  # below normal
        kernel = ctypes.windll.kernel32
        kernel.GetCurrentProcess.restype = ctypes.c_void_p
        kernel.SetPriorityClass(ctypes.c_void_p(kernel.GetCurrentProcess()), 0x4000)


def main():
    args = sys.argv[1:]
    tries = 2
    if "--tries" in args:
        i = args.index("--tries")
        tries = int(args[i + 1])
        del args[i:i + 2]
    out, names = args[0], args[1:] or list(ALL)
    os.makedirs(out, exist_ok=True)
    be_polite()
    began = time.time()
    model = load()
    print(f"loaded in {time.time() - began:.0f} s", flush=True)
    for name in names:
        seconds, kept, _, _, ways = ALL[name]
        missing = [s for s in range(1, max(2 * tries, kept * tries) + 1) if not os.path.exists(f"{out}/{name}_{s:02d}.wav")]
        for i in range(0, len(missing), AT_ONCE):
            seeds = missing[i:i + AT_ONCE]
            t = time.time()
            prompt = ["TrackType: SFX, " + ways[s % 2] for s in seeds]
            audio = model.generate(prompt=prompt, duration=seconds, batch_size=len(seeds), seed=1000 + seeds[0])
            for seed, one in zip(seeds, audio):
                soundfile.write(f"{out}/{name}_{seed:02d}.wav", one.T.numpy(), 44100, subtype="PCM_16")
            print(f"{name}: {len(seeds)} in {time.time() - t:.1f} s", flush=True)


if __name__ == "__main__":
    with torch.inference_mode():
        main()
