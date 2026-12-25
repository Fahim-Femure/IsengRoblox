"""Turns the colour icons (pics.py) into plain Roblox parts, seen by one camera, each with a paper edge like a sticker.

    blender -b --factory-startup --python art/blender/icons/to_parts.py -- src/shared/ui/stickers [key ...]

Every icon is moved and scaled so that it fills the picture of the camera in shared/ui/Stickers. The paper edge is its
outline as that camera sees it, wider and with round corners, cut into wedges and put behind it; the dark line round the
paper is a wider one behind that. How a shape becomes parts: ../encore/parts.py.
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.geometry import tessellate_polygon

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..", "encore")]
import lib
import parts  # before the models: it replaces the shapes of lib

import pics

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT, ONLY = ARGS[0], ARGS[1:]
os.makedirs(OUT, exist_ok=True)

TILT, FAR = .3, 95 / 18  # the camera: how far it looks down (radians), and how far it is when the picture is 2 units high
PAPER, LINE = .085, .03  # of half the picture: how wide the paper edge and the dark line round it are
FULL = 1 - PAPER - LINE - .015
BACK = Vector((0, math.cos(TILT), -math.sin(TILT)))  # away from the camera
RIGHT, UP = Vector((1, 0, 0)), Vector((0, math.sin(TILT), math.cos(TILT)))
EYE = -BACK * FAR
BEHIND = {"paper": 2.6, "line": 3.4}  # how far behind the middle the two layers are
N = 256  # pixels of the outline


def corners(shape, size):
    h = [s / 2 for s in size]
    if shape == "C":
        return [(x, math.cos(a) * h[1], math.sin(a) * h[2]) for x in (-h[0], h[0]) for a in (math.pi * k / 8 for k in range(16))]
    if shape == "W":
        return [(x, y, z) for x in (-h[0], h[0]) for y, z in ((-h[1], -h[2]), (-h[1], h[2]), (h[1], h[2]))]
    if shape in "SE":
        return [(math.cos(a) * math.cos(b) * h[0], math.sin(a) * math.cos(b) * h[1], math.sin(b) * h[2])
                for a in (math.pi * k / 6 for k in range(12)) for b in (-1.2, -.7, 0, .7, 1.2)]
    return [(x, y, z) for x in (-h[0], h[0]) for y in (-h[1], h[1]) for z in (-h[2], h[2])]


def solids(root):
    """The outline of every part in the picture, in the order in which they are written."""
    out = []
    for o in parts.everything(root):
        for shape, size, local in parts.REC[o["rec"]][1]:
            w = o.matrix_world @ local
            scale = [w.col[i].to_3d().length for i in range(3)]
            if max(s * k for s, k in zip(size, scale)) < parts.SMALL:
                continue
            flat = []
            for p in corners(shape, size):
                q = w @ Vector(p) - EYE
                deep = q.dot(BACK)
                flat.append((q.dot(RIGHT) / deep * FAR, q.dot(UP) / deep * FAR))
            out.append(flat)
    return out


def hull(points):
    P = sorted(set((round(x, 5), round(y, 5)) for x, y in points))
    def half(seq):
        h = []
        for p in seq:
            while len(h) > 1 and (h[-1][0] - h[-2][0]) * (p[1] - h[-2][1]) - (h[-1][1] - h[-2][1]) * (p[0] - h[-2][0]) <= 0:
                h.pop()
            h.append(p)
        return h[:-1]
    return half(P) + half(reversed(P))


AXIS = (np.arange(N) + .5) / N * 2 - 1
GX, GY = np.meshgrid(AXIS, AXIS)


def fill(points):
    h = hull(points)
    mask = np.ones((N, N), bool)
    if len(h) < 3:
        return ~mask
    for (x0, y0), (x1, y1) in zip(h, h[1:] + h[:1]):
        mask &= (x1 - x0) * (GY - y0) - (y1 - y0) * (GX - x0) >= 0
    return mask


def spread(mask, kernel):
    """Convolution with something round its middle."""
    big = np.zeros((2 * N, 2 * N))
    big[:N, :N] = mask
    k = np.zeros((2 * N, 2 * N))
    n = kernel.shape[0]
    k[:n, :n] = kernel
    out = np.fft.irfft2(np.fft.rfft2(big) * np.fft.rfft2(k), (2 * N, 2 * N))
    return out[n // 2:n // 2 + N, n // 2:n // 2 + N]


def disc(r):
    n = int(math.ceil(r)) * 2 + 1
    y, x = np.mgrid[:n, :n] - n // 2
    return (x * x + y * y <= r * r).astype(float)


def without_holes(mask):
    """Everything that cannot be reached from the edge of the picture."""
    out = np.zeros_like(mask)
    out[0], out[-1], out[:, 0], out[:, -1] = True, True, True, True
    out &= ~mask
    while True:
        more = out.copy()
        more[1:] |= out[:-1]
        more[:-1] |= out[1:]
        more[:, 1:] |= out[:, :-1]
        more[:, :-1] |= out[:, 1:]
        more &= ~mask
        if (more == out).all():
            return ~out
        out = more


def outline(mask):
    """The border of the largest piece, as points in the picture."""
    ys, xs = np.nonzero(mask)
    start = (ys[0], xs[0])
    steps = [(0, 1), (1, 1), (1, 0), (1, -1), (0, -1), (-1, -1), (-1, 0), (-1, 1)]
    at, came, path = start, 6, [start]
    inside = lambda y, x: 0 <= y < N and 0 <= x < N and mask[y, x]
    while True:
        for k in range(8):
            d = (came + 5 + k) % 8 if len(path) > 1 else (came + k) % 8
            q = (at[0] + steps[d][0], at[1] + steps[d][1])
            if inside(*q):
                at, came = q, d
                break
        if at == start or len(path) > 6000:
            break
        path.append(at)
    P = np.array(path, float)
    P = sum(np.roll(P, k, 0) for k in range(-3, 4)) / 7  # rounder than pixels
    return [Vector(((x + .5) / N * 2 - 1, (y + .5) / N * 2 - 1, 0)) for y, x in P]


def layer(name, mask, color, palette):
    """An outline filled with wedges, on a plane that looks at the camera."""
    P = outline(mask)
    P = [P[i] for i in parts.simpler(P, .016, True)]
    far = FAR + BEHIND[name]
    place = lambda p: EYE + BACK * far + (RIGHT * p.x + UP * p.y) * far / FAR
    solids_ = []
    for tri in tessellate_polygon([P]):
        solids_ += parts.triangle(*[place(P[i]) for i in tri], .04, None)
    root = lib.group("LAYER")
    with lib.under(root):
        parts.keep(name, (0, 0, 0), (0, 0, 0), lib.M("layer_" + name, color, e=1.), solids_)
    return parts.still(root, palette)


total = 0
for key, turn in pics.ALL.items():
    if ONLY and key not in ONLY:
        continue
    parts.fresh()
    # The many small picks in the jar, and the case, need less than what stands alone.
    parts.TOL[0], parts.SOFT[0] = {"jar": .13, "cases": .05}.get(key, .03), .5
    paint = pics.mm()
    fit = lib.group("FIT")
    with lib.under(fit):
        spin = lib.group("SPIN", rot=turn)
        with lib.under(spin):
            getattr(pics, key)(paint)
    for _ in range(4):  # until it fills the picture
        bpy.context.view_layer.update()
        flat = [p for one in solids(fit) for p in one]
        x0, x1 = min(p[0] for p in flat), max(p[0] for p in flat)
        y0, y1 = min(p[1] for p in flat), max(p[1] for p in flat)
        k = 2 * FULL / max(x1 - x0, y1 - y0)
        fit.location = (fit.location - RIGHT * (x0 + x1) / 2 - UP * (y0 + y1) / 2) * k
        fit.scale = fit.scale * k
    bpy.context.view_layer.update()
    palette = []
    model = parts.still(fit, palette)
    art = np.logical_or.reduce([fill(p) for p in solids(fit)])
    paper = without_holes(spread(art, disc(PAPER * N / 2)) > .5)
    soft = disc(5)
    paper = spread(paper, soft / soft.sum()) > .5
    line = spread(paper, disc(LINE * N / 2)) > .5
    layers = {"paper": layer("paper", paper, "#FFF8EA", palette), "line": layer("line", line, "#1F1E21", palette)}
    parts.write(os.path.join(OUT, key + ".luau"), [
        ("palette", '"' + " ".join(palette) + '"'),
        ("art", parts.text(model)),
        ("paper", parts.text(layers["paper"])),
        ("line", parts.text(layers["line"])),
    ], "art/blender/icons/to_parts.py", "shared/ui/Stickers")
    total += len(model) + sum(map(len, layers.values()))
    print("PARTS %-17s %4d  edge %3d %3d" % (key, len(model), len(layers["paper"]), len(layers["line"])))
print("PARTS", total)
