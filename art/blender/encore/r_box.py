import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
import boxes
args = sys.argv[sys.argv.index("--") + 1:]
out, res, smp, which = args[0], int(args[1]), int(args[2]), args[3]
keys = args[4].split(",") if len(args) > 4 else [k + s for k in boxes.BOXES for s in ("0", "1")]
TURN = {"guitar": (0, 0, 24), "keyboard": (0, 0, 24), "drum": (0, 0, 0), "sax": (0, 0, 24), "violin": (0, 0, 24), "mic": (0, 0, 28)}
for kk in keys:
    k, op = kk[:-1], kk[-1] == "1"
    reset()
    setup(res, smp)
    with incoll("BODY"):
        # simulated cloth lives in world space, so the drum is not turned
        g = group("SPIN", rot=(0, 0, TURN[k][2] * (.55 if op and k != "keyboard" and k != "mic" else 1)))
        with under(g):
            boxes.build(k, op)
    bpy.context.view_layer.update()
    lo, hi = bbox([o for o in bpy.data.collections["BODY"].all_objects])
    c = (lo + hi) / 2
    W, H = (hi.x - lo.x) / 2, (hi.z - lo.z) / 2
    with incoll("AURA"):
        if op:
            boxes.burst(max(W, 1.7), max(H, 1.7), (c.x, c.z - (hi.y + .3 - c.y) * math.tan(.42 if k in ('keyboard', 'mic') else .2)), hi.y + .3)
        else:
            ag = group("A", (c.x, 0, c.z))
            with under(ag):
                boxes.glints(W, H)
    R = max(W, H) * (1.62 if op else 1.28)
    elev = .42 if k in ("keyboard", "mic") else .2
    dist = R / math.tan(math.atan(18 / 82))
    camera((c.x, c.y - dist * math.cos(elev), c.z + dist * math.sin(elev)), (c.x, c.y, c.z), 82)
    f = R / 2.6
    area((c.x - 4 * f, -7 * f, c.z + 6 * f), c, 4 * f, 640 * f * f, "#FFF2E2")
    area((c.x + 5 * f, -6 * f, c.z + 1 * f), c, 5 * f, 190 * f * f, "#FFFFFF")
    area((c.x + 4 * f, 4 * f, c.z + 4 * f), c, 3 * f, 420 * f * f, "#FF9A3D")
    area((c.x - 4 * f, 4 * f, c.z + 2 * f), c, 3 * f, 420 * f * f, "#FF5C9A")
    body = [o for o in bpy.data.collections["BODY"].all_objects if o.type == "MESH"]
    aur = [o for o in bpy.data.collections["AURA"].all_objects if o.type == "MESH"]
    passes(out, body, aur, "box_" + kk, which)
    print("DONE", kk, [round(v, 2) for v in hi - lo])
