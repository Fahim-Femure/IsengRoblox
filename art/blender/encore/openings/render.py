"""Renders the films build.py made, one picture for each frame. Runs inside Blender 4.2:

blender -b --python-exit-code 1 --python render.py -- <folder with .blend> <folder for pictures> <instrument ..> [options]

--size 1920x1080, --samples n
--every n         only every n-th frame, for a quick look; --from a --to b: only the frames a .. b-1
--only 40,95      just these frames
--part k/n        n processes side by side, this one is k (0 .. n-1)
--alone           also the part both films of a case share. Without it a mythic film starts where it differs (SPLIT)
--force           again; without it pictures that exist are kept, so a stopped run goes on where it was
"""
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy

from timeline import CASE_OF, GRADE, SPLIT


def options(argv):
    o, names, i = {}, [], 0
    while i < len(argv):
        a = argv[i]
        if a in ("--force", "--alone"):
            o[a[2:]] = True
        elif a.startswith("--"):
            i += 1
            o[a[2:]] = argv[i]
        else:
            names.append(a)
        i += 1
    return o, names


def main():
    o, (src, out, *names) = options(sys.argv[sys.argv.index("--") + 1:])
    k, n = (int(x) for x in o.get("part", "0/1").split("/"))
    every = int(o.get("every", 1))
    for item in names:
        bpy.ops.wm.open_mainfile(filepath=os.path.abspath(os.path.join(src, f"{CASE_OF[item]}_{item}.blend")))
        s = bpy.context.scene
        if "size" in o:
            s.render.resolution_x, s.render.resolution_y = (int(v) for v in o["size"].split("x"))
        if "samples" in o:
            s.eevee.taa_render_samples = int(o["samples"])
        cams = sorted(((m.frame, m.camera) for m in s.timeline_markers if m.camera), key=lambda c: c[0])
        folder = os.path.abspath(os.path.join(out, item))
        os.makedirs(folder, exist_ok=True)
        first = int(o.get("from", 0 if GRADE[item] == "legend" or "alone" in o else SPLIT))
        t0, done = time.time(), 0
        wanted = [int(v) for v in o["only"].split(",")] if "only" in o else range(first, min(s.frame_end + 1, int(o.get("to", 99999))), every)
        for i, f in enumerate(wanted):
            path = os.path.join(folder, f"{f:04d}.png")
            if i % n != k or os.path.exists(path) and "force" not in o:
                continue
            s.frame_set(f)
            s.camera = [c for a, c in cams if a <= f][-1]
            tmp = os.path.join(folder, f"_{f:04d}.png")
            s.render.filepath = tmp
            bpy.ops.render.render(write_still=True)
            assert os.path.getsize(tmp) > 500, tmp
            os.replace(tmp, path)
            done += 1
        print(f"RENDERED {item}: {done} frames in {time.time() - t0:.0f}s", flush=True)


main()
