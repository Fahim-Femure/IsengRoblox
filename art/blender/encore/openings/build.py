"""Builds the opening films as Blender files, one for each instrument. Runs inside Blender 4.2:

blender -b --factory-startup --python-exit-code 1 --python build.py -- <folder> [instrument ..]

Without names: all twelve. A file holds the whole film as keyframes, with a camera for every shot: open it and press play.
"""
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy

import cases
import kit
import prizes
import prizes_b  # noqa: F401  (these two add their endings to prizes.ENDINGS)
import prizes_c  # noqa: F401
import stage
from timeline import CASE_OF, DECIDE, FILMS


def film(item):
    kit.fresh()
    kit.look()
    S = stage.Stage()
    C = cases.Case(CASE_OF[item])
    P = prizes.Prize(S, C, item)
    cases.shared(S, C)
    kit.pin(DECIDE)
    P.lock()
    prizes.ENDINGS[item](P)
    kit.ready()
    kit.finish_picture(P.T.end)
    return P


def leftovers(P):
    """Once the instrument has the stage to itself, the case and every lamp that hangs on it have to be gone."""
    s, T, found = bpy.context.scene, P.T, []
    for f in (T.hero, T.dark, T.drop + 5, T.wide + 20, T.end - 1):
        s.frame_set(f)
        found += [f"{o.name} at {f}" for o in kit.all_objs(P.C.pos) if o.type != "EMPTY" and not o.hide_render]
        found += [f"{o.name} at {f}" for o in s.objects if o.name.startswith(("LGT_Lock", "LGT_Inside", "LGT_Leak")) and not o.hide_render and o.data.energy > .5]
    return found


def ready_to_watch():
    """Whoever opens the file looks through the camera with the lights on, so that only the space bar is left to press."""
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                view = area.spaces.active
                view.region_3d.view_perspective = "CAMERA"
                look = view.shading
                look.type, look.use_compositor = "MATERIAL", "CAMERA"  # Blender opens no file in RENDERED; with these two it is the same
                look.use_scene_lights = look.use_scene_world = True
                view.overlay.show_overlays = view.show_gizmo = False


def main():
    out, *names = sys.argv[sys.argv.index("--") + 1:]
    os.makedirs(out, exist_ok=True)
    for item in names or [i for _, i in FILMS if i in prizes.ENDINGS]:
        t = time.time()
        P = film(item)
        left = leftovers(P)
        assert not left, f"{item}: still there after the case has gone: {', '.join(left[:9])}"
        path = os.path.abspath(os.path.join(out, f"{CASE_OF[item]}_{item}.blend"))
        bpy.context.scene.frame_set(0)
        ready_to_watch()
        bpy.ops.wm.save_as_mainfile(filepath=path, compress=True, check_existing=False)
        n = sum(len(a.fcurves) for a in bpy.data.actions)
        print(f"BUILT {item}: {P.T.end} frames, {len(bpy.data.objects)} objects, {n} curves, {os.path.getsize(path) / 1e6:.1f} MB, {time.time() - t:.0f}s", flush=True)


main()
