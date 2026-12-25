import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
import items, auras
args = sys.argv[sys.argv.index("--") + 1:]
out, res, smp, which = args[0], int(args[1]), int(args[2]), args[3]
keys = args[4].split(",") if len(args) > 4 else list(items.ITEMS)
FIT = 3.75
for k in keys:
    reset()
    setup(res, smp)
    lab, fam, grade, c1, c2 = items.ITEMS[k]
    rot, loc = items.CARD[k]
    with incoll("BODY"):
        spin = group("SPIN")
        with under(spin):
            items.build(k, rot=rot)
    bpy.context.view_layer.update()
    lo, hi = bbox(all_objs(spin))
    sz = max(hi.x - lo.x, hi.z - lo.z)
    s = FIT / sz
    spin.scale = (s, s, s)
    ctr = (lo + hi) / 2
    spin.location = -ctr * s
    bpy.context.view_layer.update()
    lo, hi = bbox(all_objs(spin))
    with incoll("AURA"):
        ag = group("AURAG")
        with under(ag):
            auras.build(k, (hi.x - lo.x) / 2, (hi.z - lo.z) / 2)
    camera((0, -15.5, 2.6), (0, 0, 0), 82)
    area((-4, -7, 6), (0, 0, 0), 4, 620, "#FFF2E2")
    area((5, -6, 1), (0, 0, 0), 5, 160, "#FFFFFF")
    area((4.5, 4, 3), (0, 0, 0), 3, 520, c1)
    area((-4.5, 4, 0), (0, 0, 0), 3, 420, c1)
    area((0, -3, -5), (0, 0, 0), 4, 90, c1)
    body = [o for o in bpy.data.collections["BODY"].all_objects if o.type == "MESH"]
    aur = [o for o in bpy.data.collections["AURA"].all_objects if o.type == "MESH"]
    passes(out, body, aur, k, which)
    tri = sum(len(p.vertices) - 2 for o in body for p in o.data.polygons)
    print("DONE", k, "tris", tri, "size", [round(v, 2) for v in (hi - lo)])
