"""Turns the instruments that are sold for Cash (D57, and D71 for those of one city), and the decor (D72), into plain Roblox parts.

    blender -b --factory-startup --python art/blender/instruments/to_parts.py -- src/shared/ui/instruments [kind ...]

Design: Figma, page "Alat Musik Cash". One Luau file for each kind (shared/ui/Instruments builds the parts from it), with
the size of each model, which config/instruments has to know. How a shape becomes parts: ../encore/parts.py.
"""
import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..", "encore")]
import lib
import parts  # before the models: it replaces the shapes of lib

import cities
import decor
import keys
import rest
import strings

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT, ONLY = ARGS[0], ARGS[1:]
os.makedirs(OUT, exist_ok=True)
LEVELS = ("club", "stage", "hall", "arena", "headliner", "city")
KINDS = {"guitar": strings, "acoustic": strings, "bass": strings, "violin": strings, "synth": keys, "beat": keys, "keys": keys,
         "piano": keys, "drums": rest, "mic": rest, "sax": rest, "organ": cities, "vibes": cities, "theremin": cities, "keytar": cities, "decor": decor}


def size_of(root):
    """How far the parts reach: x, up, and front to back."""
    lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
    for o in parts.everything(root):
        for shape, size, local in parts.REC[o["rec"]][1]:
            w = o.matrix_world @ local
            h = [s / 2 for s in size]
            if shape == "C":  # along its x axis
                ring = [(math.cos(a) * h[1], math.sin(a) * h[2]) for a in (math.pi * k / 8 for k in range(16))]
                points = [(x, y, z) for x in (-h[0], h[0]) for y, z in ring]
            elif shape == "W":  # its right angle is at -y, +z
                points = [(x, y, z) for x in (-h[0], h[0]) for y, z in ((-h[1], -h[2]), (-h[1], h[2]), (h[1], h[2]))]
            else:
                points = [(x, y, z) for x in (-h[0], h[0]) for y in (-h[1], h[1]) for z in (-h[2], h[2])]
            for p in points:
                q = w @ Vector(p)
                for i in range(3):
                    lo[i], hi[i] = min(lo[i], q[i]), max(hi[i], q[i])
    return lo, hi


total = 0
for kind, module in KINDS.items():
    if ONLY and kind not in ONLY:
        continue
    palette, fields = [], []
    parts.TOL[0], parts.SOFT[0] = .02, .42
    for level in decor.NAMES if kind == "decor" else LEVELS:
        make = getattr(module, f"{kind}_{level}", None)
        if not make:
            continue
        parts.fresh()
        root = lib.group("ROOT")
        with lib.under(root):
            make()
        model = parts.still(root, palette)
        lo, hi = size_of(root)
        fields.append((level, parts.text(model)))
        total += len(model)
        print("PARTS %-18s %4d   %.2f x %.2f x %.2f   floor %.2f  x %.2f..%.2f  y %.2f..%.2f" % (
            f"{kind}_{level}", len(model), hi.x - lo.x, hi.z, hi.y - lo.y, lo.z, lo.x, hi.x, lo.y, hi.y))
    parts.write(os.path.join(OUT, kind + ".luau"), [("palette", '"' + " ".join(palette) + '"')] + fields,
                "art/blender/instruments/to_parts.py", "shared/ui/Instruments")
print("PARTS", total)
