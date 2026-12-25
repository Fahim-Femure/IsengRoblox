"""Puts pictures and sound together.

python film.py <pictures> <sound> <out> [instrument ..]     one MP4 for each opening
python film.py --reel <pictures> <sound> out.mp4            all twelve in one file, each at a multiple of 14 seconds

The reel is for Roblox: an upload costs 2,000 Robux whatever its length (up to five minutes), so twelve films are cheaper
as one, and the game jumps to the one it needs (VideoFrame.TimePosition). A key picture every second makes that exact.
Needs numpy, scipy, pillow, imageio-ffmpeg.
"""
import os
import subprocess
import sys

import imageio_ffmpeg
import numpy as np
from PIL import Image
from scipy.io import wavfile

from timeline import CASE_OF, CASES, FILMS, FPS, GRADE, SPLIT, Marks

SLOT = 14  # seconds for each film in the reel
BLACK = 9  # the last frames of a slot. Until then the last picture stays, so that a game that stops late shows no gap


def picture(root, item, f):
    """The part before SPLIT exists once for both films of a case."""
    first = CASES[CASE_OF[item]][0]
    return os.path.join(root, first if f < SPLIT else item, f"{f:04d}.png")


def encode(out, size, sound, frames):
    cmd = [imageio_ffmpeg.get_ffmpeg_exe(), "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{size[0]}x{size[1]}", "-r", str(FPS), "-i", "-", "-i", sound,
           "-vf", "scale=out_color_matrix=bt709:out_range=tv", "-c:v", "libx264", "-preset", "slow", "-crf", "17", "-profile:v", "high", "-pix_fmt", "yuv420p",
           "-g", str(FPS), "-x264-params", "aq-mode=3:colorprim=bt709:transfer=bt709:colormatrix=bt709", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
           "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", out]
    p = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    n = 0
    for im in frames:
        p.stdin.write(im)
        n += 1
    p.stdin.close()
    assert p.wait() == 0, "ffmpeg failed: " + out
    return n


def load(path, size):
    im = Image.open(path).convert("RGB")  # a missing picture stops the film here
    assert im.size == size, (path, im.size, size)
    return im.tobytes()


def main():
    reel = sys.argv[1] == "--reel"
    pics, sounds, out, *items = sys.argv[2 if reel else 1:]
    size = Image.open(picture(pics, "forgefire" if reel or not items else items[0], 200)).size
    if not reel:
        os.makedirs(out, exist_ok=True)
        for item in items or [i for _, i in FILMS]:
            end = Marks(item).end
            path = os.path.join(out, f"{CASE_OF[item]}_{GRADE[item]}_{item}.mp4")
            n = encode(path, size, os.path.join(sounds, item + ".wav"), (load(picture(pics, item, f), size) for f in range(end)))
            print(f"{path}: {n} frames, {n / FPS:.1f} s, {os.path.getsize(path) / 1e6:.1f} MB", flush=True)
        return
    black, track = bytes(size[0] * size[1] * 3), []
    for _, item in FILMS:
        sr, y = wavfile.read(os.path.join(sounds, item + ".wav"))
        track.append(np.pad(y, ((0, SLOT * sr - len(y)), (0, 0))))
    wav = out + ".wav"
    wavfile.write(wav, sr, np.concatenate(track))

    def frames():
        for _, item in FILMS:
            end = Marks(item).end
            for f in range(SLOT * FPS):
                yield load(picture(pics, item, min(f, end - 1)), size) if f < SLOT * FPS - BLACK else black
    n = encode(out, size, wav, frames())
    os.remove(wav)
    print(f"{out}: {n} frames, {n / FPS:.1f} s, {os.path.getsize(out) / 1e6:.1f} MB")
    for i, (case, item) in enumerate(FILMS):
        print(f"  {i * SLOT:4d} s  {case:9s} {GRADE[item]:7s} {item:12s} {Marks(item).end / FPS:.1f} s long")


if __name__ == "__main__":
    main()
