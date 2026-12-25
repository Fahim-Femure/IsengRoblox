"""Are both films of a case the same up to SPLIT? A mythic film borrows those pictures from the legendary one, so whatever
differs would show as a jump, and could give the result away. Compares the scenes, not the pictures. Inside Blender:

blender -b --python-exit-code 1 --python same.py -- <folder with .blend> [case ..]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy

from timeline import CASES, SPLIT

FRAMES = (3, 20, 35, 47, 63, 75, 90, 100, 110, 118, 125, 140, SPLIT - 1)


def flat(v):
    return [round(float(x), 4) for x in v] if hasattr(v, "__len__") else [round(float(v), 4)]


def state(path):
    bpy.ops.wm.open_mainfile(filepath=path)
    s = bpy.context.scene
    out = {}
    for f in FRAMES:
        s.frame_set(f)
        for o in s.objects:
            if o.hide_render or o.type == "EMPTY":
                continue
            if o.type == "MESH" and o.color[0] == 0 and any(n.type == "OBJECT_INFO" for s_ in o.material_slots if s_.material and s_.material.use_nodes for n in s_.material.node_tree.nodes):
                continue  # pure light that is switched off
            m = o.matrix_world
            if o.type in ("MESH", "CURVE") and max(abs(x) for x in o.dimensions) * max(m.to_scale()) < 1e-3:
                continue
            key = (f, o.type, o.name if o.type != "MESH" else "|".join([o.data.materials[0].name if o.data.materials and o.data.materials[0] else "", str(len(o.data.vertices))]))
            val = flat([x for r in m for x in r])
            if o.type == "LIGHT":
                if o.data.energy <= 0:
                    continue
                val += flat(o.data.energy) + flat(o.data.color) + flat(o.data.specular_factor)
            elif o.type == "CAMERA":
                if not any(q.camera == o and q.frame <= f for q in s.timeline_markers) or o.name > "CAM_04":
                    continue
                val += flat(o.data.lens) + flat(o.data.dof.focus_distance)
            else:
                val += flat(o.color[0])
                for sl in o.material_slots:
                    if sl.material and sl.material.use_nodes:
                        for n in sl.material.node_tree.nodes:
                            for i in n.inputs:
                                if hasattr(i, "default_value") and not i.is_linked and i.type in ("VALUE", "RGBA"):
                                    val += flat(i.default_value)
            out.setdefault(key, []).append(val)
        for n in s.node_tree.nodes:
            for i in n.inputs:
                if hasattr(i, "default_value") and not i.is_linked and i.type == "VALUE":
                    out[(f, "PICTURE", n.name + "/" + i.name)] = [flat(i.default_value)]
    return out


def near(a, b):
    return len(a) == len(b) and all(abs(x - y) <= 2e-3 * max(1, abs(x)) for x, y in zip(a, b))


def main():
    folder, *cases = sys.argv[sys.argv.index("--") + 1:]
    bad = 0
    for case in cases or CASES:
        a, b = (state(os.path.abspath(os.path.join(folder, f"{case}_{item}.blend"))) for item in CASES[case])
        found = {}
        for key in sorted(set(a) | set(b), key=str):
            x, y = sorted(a.get(key, [])), sorted(b.get(key, []))
            if len(x) != len(y) or not all(near(p, q) for p, q in zip(x, y)):
                found.setdefault(key[1:], []).append((key[0], f"{len(x)}/{len(y)}"))
        bad += len(found)
        print(f"SAME {case}: {'yes' if not found else str(len(found)) + ' things differ'}", flush=True)
        for k, v in list(found.items())[:14]:
            print("    ", *k, "at", ", ".join(f"{f} ({n})" for f, n in v[:6]))
    if bad:
        raise SystemExit(1)


main()
