import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
import items, auras, figures
auras.STATUE = True
args = sys.argv[sys.argv.index("--") + 1:]
out, res, smp, which = args[0], int(args[1]), int(args[2]), args[3]
keys = args[4].split(",") if len(args) > 4 else list(items.ITEMS)


def statue(key, with_aura=True):
    """Plinth + player + instrument + aura, standing on z=0 of the current parent."""
    lab, fam, grade, c1, c2 = items.ITEMS[key]
    with incoll("BODY"):
        top = figures.plinth(grade, c1, c2)
        fg = group("FIG_" + key, (0, 0, top))
        with under(fg):
            figures.build(key)
    if with_aura:
        with incoll("AURA"):
            HH = 2.75
            s = HH / 1.875
            ag = group("AURAG", (0, .1, top + HH + .05), scale=s)
            with under(ag):
                auras.build(key, 1.34, 1.875)
    return top


if __name__ == "__main__":
    for k in keys:
        reset()
        setup((res, int(res * 1.25)), smp)
        statue(k)
        c1 = items.ITEMS[k][3]
        camera((-2.2, -25, 6.4), (0, 0, 3.75), 78)
        area((-6, -9, 10), (0, 0, 3.4), 5, 1500, "#FFF2E2")
        area((7, -8, 4), (0, 0, 3.4), 6, 480, "#FFFFFF")
        area((6, 6, 7), (0, 0, 3.6), 4, 1000, c1)
        area((-6, 6, 4), (0, 0, 3.6), 4, 800, c1)
        body = [o for o in bpy.data.collections["BODY"].all_objects if o.type == "MESH"]
        aur = [o for o in bpy.data.collections["AURA"].all_objects if o.type == "MESH"]
        passes(out, body, aur, k, which)
        print("DONE", k)
