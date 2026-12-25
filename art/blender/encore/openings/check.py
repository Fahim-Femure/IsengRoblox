"""Measures every frame of a film, for what a contact sheet cannot show. Small pictures are enough (480x270).

python check.py <folder with a folder of frames per instrument> [instrument ..]

  flashes   The limit against photosensitive seizures that broadcasters use (ITU-R BT.1702): no more than three in any
            second. A flash is a rise and a fall in brightness by a tenth or more, at the same time in more than a quarter
            of the picture. Also for red alone, which is worse. "places": the same for each place by itself, whether or
            not the rest of the picture does it too; things that move count there as well.
  blinks    Pixels that change for one frame and go back: surfaces in the same place, or something that drops out.
  white     How many frames in a row are burnt out.
  still     Frames that are the same as the one before, although something should move.
Exits with an error if a film breaks the first rule. A mythic film borrows the shared frames from the legendary one.
"""
import os
import sys

import cv2
import numpy as np
from PIL import Image

from timeline import CASE_OF, CASES, DETAIL, LOCK, SPLIT, Marks

W, H = 160, 90
STEP, DARK, SHARE = .10, .80, .25


def frames(root, item):
    m = Marks(item)
    out = []
    for f in range(m.end):
        first = CASES[CASE_OF[item]][0]
        path = os.path.join(root, first if f < SPLIT else item, f"{f:04d}.png")
        im = np.array(Image.open(path).convert("RGB"))[..., ::-1]  # a missing frame stops here
        out.append(cv2.resize(im, (W, H), interpolation=cv2.INTER_AREA))
    return m, np.stack(out)


def swings(v, step, dark):
    """For each frame and place: +1 where a rise of at least `step` is complete, -1 for a fall. Follows the extremes, so
    a slow change counts once."""
    n = len(v)
    low, high, way = v[0].copy(), v[0].copy(), np.zeros(v[0].shape, np.int8)
    marks = np.zeros(v.shape, np.int8)
    for i in range(1, n):
        x = v[i]
        up = (x - low >= step) & (low < dark) & (way <= 0)
        down = (high - x >= step) & (x < dark) & (way >= 0)
        down &= ~up
        marks[i][up], marks[i][down] = 1, -1
        way[up], way[down] = 1, -1
        high = np.where(up, x, np.maximum(high, x))
        low = np.where(down, x, np.minimum(low, x))
        high[down], low[up] = x[down], x[up]
    return marks


def together(marks, fps=30, wide=3):
    """The most flashes in one second in which more than a quarter of the picture goes the same way within `wide` frames,
    and when. Places that go the other way at the same time are taken off: that is something that moves. After it went
    one way only the other way counts."""
    way, when = np.zeros(marks.shape[1:], np.int8), np.full(marks.shape[1:], -99)
    state, turns = 0, []
    for i, m in enumerate(marks):
        way[m != 0], when[m != 0] = m[m != 0], i
        lean = (way * (i - when < wide)).mean()
        if abs(lean) > SHARE and state != np.sign(lean):
            state = np.sign(lean)
            turns.append(i)
    best, at = 0, 0
    for f in turns:
        c = sum(1 for g in turns if f <= g < f + fps) / 2
        if c > best:
            best, at = c, f
    return best, at


def worst(marks, fps=30):
    """The most flashes in one second that a quarter of all places see, each by itself, and when."""
    n = (marks != 0).astype(np.int16).cumsum(0)
    best, at = 0, 0
    for i in range(len(n)):
        c = n[min(i + fps - 1, len(n) - 1)] - (n[i - 1] if i else 0)
        k = np.sort(c.ravel())[::-1][int(c.size * SHARE)] / 2
        if k > best:
            best, at = k, i
    return best, at


def main():
    root, *items = sys.argv[1:]
    bad = []
    for item in items or CASE_OF:
        m, fr = frames(root, item)
        lin = (fr.astype(np.float32) / 255) ** 2.2
        b, g, r = lin[..., 0], lin[..., 1], lin[..., 2]
        lum = .2126 * r + .7152 * g + .0722 * b
        light_ = swings(lum, STEP, DARK)
        flash, when = together(light_)
        place, pwhen = worst(light_)
        red = np.where(r / (r + g + b + 1e-6) >= .8, np.clip(r - g - b, 0, 1), 0)
        rflash, rwhen = together(swings(red, .2, 9))
        cuts = {0, DETAIL, LOCK, m.open - 1, m.hero, m.dark, m.wide}
        a = fr.astype(np.int16)
        there = np.minimum(np.abs(a[1:-1] - a[:-2]).max(3), np.abs(a[1:-1] - a[2:]).max(3))
        blink = ((there > 26) & (np.abs(a[2:] - a[:-2]).max(3) < 10)).mean((1, 2)) * 100
        for c in cuts:
            blink[max(0, c - 3):c + 1] = 0
        white = (lum > .85).mean((1, 2))
        run = long = 0
        for x in white > .5:
            run = run + 1 if x else 0
            long = max(long, run)
        same = [i + 1 for i in range(len(a) - 1) if np.abs(a[i + 1] - a[i]).max() <= 1 and i > 12]
        ok = flash <= 3 and rflash <= 3
        bad += [] if ok else [item]
        top = blink.argsort()[::-1][:3]
        print(f"{item:12s} {'ok ' if ok else 'BAD'} flashes {flash:.1f} (at {when}), red {rflash:.1f} (at {rwhen}), places {place:.1f} (at {pwhen}) | blink most {', '.join(f'{blink[i]:.1f}% at {i + 1}' for i in top)} | white {long} in a row | still {len(same)} {same[:4]}", flush=True)
    if bad:
        sys.exit("too many flashes: " + ", ".join(bad))


if __name__ == "__main__":
    main()
