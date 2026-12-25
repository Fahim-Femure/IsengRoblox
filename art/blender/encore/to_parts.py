"""Turns the Encore models (items.py, figures.py, auras.py, boxes.py) into plain Roblox parts.

    blender -b --factory-startup --python art/blender/encore/to_parts.py -- src/shared/cases/art

How a shape becomes parts is in parts.py. Writes one Luau file for each instrument, and one for the cases;
shared/cases/Art builds the parts from that. Nothing has to be uploaded to Roblox.
"""
import math, os, re, sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib
import parts
from parts import SOFT, TOL, M, everything, fresh, parts_of, petal, rad, still, text

OUT = sys.argv[sys.argv.index("--") + 1]
os.makedirs(OUT, exist_ok=True)


def write(name, fields):
    parts.write(os.path.join(OUT, name), fields)


import items, auras, boxes, figures  # noqa: E402  (they take the shapes above)

def rose(loc, r, mat, mat2, rot=(0, 0, 0)):
    g = lib.group("rose", loc, rot)
    with lib.under(g):
        lib.ico("c", (0, 0, .02), r * .42, mat2, sub=2)
        for ringi, (k, rr, tilt, sz) in enumerate(((4, .36, 28, .72), (5, .62, 56, .85)) if r > .28 else ((4, .5, 40, .85),)):
            for i in range(k):
                with lib.under(lib.group("p", (0, 0, 0), (0, 0, 360 / k * i + ringi * 25))):
                    lib.ico("pt", (0, -r * rr, r * (.26 - .16 * ringi)), r * sz * .58, mat, (1.1, .24, .9), 2, (tilt, 0, 0))


def flake(loc, s, mat, rot):
    with lib.under(lib.group("flake", loc, rot)):
        for k in range(3):
            with lib.under(lib.group("arm", (0, 0, 0), (0, 60 * k, 0))):
                lib.box("a", (0, 0, 0), (s * .11, .04, 2 * s), mat)
                for q in (-1, 1):
                    lib.box("b", (0, 0, q * s * .68), (s * .5, .035, s * .1), mat)


items.rose = rose
auras.flake = flake
auras.petal = petal
auras.STATUE = True


# ------------------------------------------------------------------ the covered drums
# In Blender the cover is a cloth simulation. Here it is a sheet over the kit, in folds.
def covered_drums(op):
    m = boxes.common("drum")
    vel, deep = M("b_vel", "#C8402F"), M("b_vel2", "#A53325")
    if op:
        gold = M("b_gold", "#F2B53A", e=1.)
        for k, loc, r, h, rot in boxes.KIT:
            lib.cyl("kit", loc, r, h, m["sil"], rot)
            if k == "c":
                lib.link("post", (loc[0], loc[1], -1.5), loc, .05, gold)
            else:
                with lib.under(lib.group("g", loc, rot)):
                    lib.ring("top", (0, 0, h / 2), r, .05, gold)
        lib.link("post", (-1.45, -.15, -1.5), (-1.45, -.15, -.5), .06, gold)
        # the sheet flies off to the back
        for i in range(9):
            x = -2.4 + i * .6
            z = 2.5 + .25 * math.sin(i * 1.4)
            lib.box("sheet", (x, 1.5, z), (.64, .16, 2.1), vel if i % 2 else deep, (26 + 6 * math.sin(i), 0, 0))
            lib.box("hem", (x, 1.02, z - .98), (.64, .12, .1), m["br"], (26 + 6 * math.sin(i), 0, 0))
        boxes.lock(m, (1.75, -1.55, -1.12), .36, (-12, 12, 0))
    else:
        front = [(-1.95, -1.5), (-1.72, .35), (-1.5, 1.28), (-1.1, 1.42), (-.62, .98), (0, .9), (.62, 1.05), (1.15, 1.6), (1.5, 1.45), (1.74, .4), (1.98, -1.5)]
        for k, (wide, high, thick) in enumerate(((1, .9, 1.3), (.93, 1, 2.0), (.8, .9, 2.6), (.62, .72, 3.0))):
            lib.prism("sheet", [(x * wide, z * high if z > 0 else z) for x, z in front], thick, vel if k != 2 else deep, (0, .1, 0))
        for i in range(13):  # folds, front and back
            x = -1.8 + .3 * i
            top = .55 + .35 * math.cos(x * 2.4) ** 2
            for side in (-1, 1):
                y = .1 + side * (1.42 if abs(x) < 1.45 else 1.02)
                lib.link("fold", (x * .93, y, top), (x * 1.06, y + side * .16, -1.48), .13, vel if i % 2 else deep)
        lib.ring("rope", (0, .1, -.32), 1.0, .06, m["br"]).scale = (1.98, 1.62, 1)
        lib.ring("hem", (0, .1, -1.44), 1.0, .05, m["br"]).scale = (2.12, 1.78, 1)
        boxes.lock(m, (0, -1.66, -.42), .4)
        for s in (-1, 1):
            lib.tube("tail", [(0, -1.58, -.05), (s * .16, -1.64, -.6), (s * .3, -1.6, -1.05)], .045, m["br"], 7)
            lib.cyl("tas", (s * .3, -1.6, -1.18), .1, .3, m["br"])
    radius = 2.5 if op else 2.6
    lib.cyl("dais", (0, .1, -1.62), radius, .2, m["dark"])
    lib.ring("daisr", (0, .1, -1.55), radius, .05, m["br"] if op else m["seam"])


boxes.b_drum = covered_drums


def group_of(o, root):
    """The piece of an aura something belongs to: what moves as one."""
    while o.parent and o.parent != root:
        o = o.parent
    return o


# Which auras are made of too many pieces for a game: every so many of these is kept.
LESS = {"shock": 3, "br": 2}  # and one of so many is left out
THIN = {"petal": 2, "sc": 2, "co": 2, "em": 2, "dot": 2, "d": 2, "bub": 2, "s": 2}
total = {}
for key in items.ITEMS:
    palette, fields = [], []
    TOL[0], SOFT[0] = .022, .42
    fresh()
    turn = lib.group("SPIN")
    with lib.under(turn):
        items.build(key, rot=items.CARD[key][0])
    tool = still(turn, palette)
    fresh()
    root = lib.group("FIG")
    with lib.under(root):
        figures.build(key)
    player = still(root, palette)
    fresh()
    HH = 2.75
    s = HH / 1.875
    root = lib.group("AURA", (0, .1, HH + .05), scale=s)
    SOFT[0] = .9
    with lib.under(root):
        auras.build(key, 1.34, 1.875)
    SOFT[0] = .42
    bpy.context.view_layer.update()
    pieces, order, seen = {}, [], {}
    for o in everything(root):
        g = group_of(o, root)
        if g.name not in pieces:
            pieces[g.name] = []
            order.append(g.name)
        pieces[g.name] += parts_of(o, palette)
    aura = []
    for name in order:
        kind = re.sub(r"\.\d+$", "", name)
        seen[kind] = seen.get(kind, 0) + 1
        if pieces[name] and seen[kind] % THIN.get(kind, 1) == 0 and (kind not in LESS or seen[kind] % LESS[kind]):
            aura.append(kind + "|" + ";".join(pieces[name]))
    write(key + ".luau", [
        ("palette", '"' + " ".join(palette) + '"'),
        ("tool", text(tool)),
        ("player", text(player)),
        ("aura", text(aura)),
    ])
    n = sum(a.count(";") + 1 for a in aura)
    total[key] = (len(tool), len(player), n, len(aura))
    print("PARTS", key, "tool", len(tool), "player", len(player), "aura", n, "in", len(aura))

for key in boxes.BOXES:
    palette, fields = [], []
    TOL[0], SOFT[0] = .03, .6
    for op in (False, True):
        fresh()
        root = lib.group("SPIN")
        with lib.under(root):
            boxes.build(key, op)
        model = still(root, palette)
        fields.append(("open" if op else "closed", text(model)))
        print("PARTS", key, "open" if op else "closed", len(model))
    write("case_" + key + ".luau", [("palette", '"' + " ".join(palette) + '"')] + fields)


# ------------------------------------------------------------------ the Encore Stage (after r_stage.py)
LETTERS = {
    "E": [[(1, 1), (0, 1), (0, 0), (1, 0)], [(0, .5), (.8, .5)]],
    "N": [[(0, 0), (0, 1), (1, 0), (1, 1)]],
    "C": [[(1, .82), (.75, 1), (.25, 1), (0, .75), (0, .25), (.25, 0), (.75, 0), (1, .18)]],
    "O": [[(.25, 1), (.75, 1), (1, .75), (1, .25), (.75, 0), (.25, 0), (0, .25), (0, .75), (.25, 1)]],
    "R": [[(0, 0), (0, 1), (.75, 1), (1, .82), (1, .66), (.75, .5), (0, .5)], [(.5, .5), (1, 0)]],
}


def sign():
    """A plate like a pick, with neon letters."""
    dark, gold = M("sg_ch", "#2B2A2E"), M("sg_br", "#E0A94A", m=1.)
    bulb, neon = M("sg_bulb", "#FFE3B0", e=1.), M("sg_neon", "#FFB35C", e=1.)
    plate = [(-4.7, 1.0), (-4.2, 1.85), (0, 2.15), (4.2, 1.85), (4.7, 1.0), (3.6, -.35), (0, -1.05), (-3.6, -.35)]
    round_ = [(v.x, v.y) for v in lib.cr(plate, 3, True)]
    lib.prism("rimmed", [(x * 1.04, .55 + (z - .55) * 1.08) for x, z in round_], .3, gold, (0, .06, 0))
    lib.prism("plate", round_, .4, dark)
    high = 1.15
    wide, gap = high * .72, high * .34
    x = -(6 * wide + 5 * gap) / 2
    for letter in "ENCORE":
        for stroke in LETTERS[letter]:
            P = [(x + a * wide, -.3, .12 + b * high) for a, b in stroke]
            lib.tube("neon", P, .075, neon, curve=False)
        x += wide + gap
    for i in range(0, len(round_), 2):
        a, b = round_[i]
        lib.ball("bulb", (a * .95, -.24, .55 + (b - .55) * .9), .1, bulb)
    lib.star("star", (0, -.28, -.45), .34, M("sg_l2", "#FF4F93", e=1.), 5, .45, .1)


def stage():
    dark, dark2 = M("sg_ch", "#2B2A2E"), M("sg_ch2", "#45434B")
    gold, alu = M("sg_br", "#E0A94A", m=1.), M("sg_al", "#B9BBC2", m=.9)
    bulb, neon = M("sg_bulb", "#FFE3B0", e=1.), M("sg_neon", "#FFB35C", e=1.)
    velvet, velvet2, wood = M("sg_vel", "#A8322A"), M("sg_vel2", "#8A2620"), M("sg_wood", "#6F4429")
    W, D, H, BOW = 19.6, 7.6, 1.0, 1.5
    edge = lambda u: D / 2 + BOW * (1 - u * u)
    n = 10
    for i in range(n):  # the deck in slices, bowed at the front
        u = (i + .5) / n * 2 - 1
        deep = edge(u) + D / 2
        lib.box("deck", (u * W / 2, D / 2 - deep / 2, H / 2), (W / n + .01, deep, H), dark)
        lib.box("boards", (u * W / 2 * .985, D / 2 - deep / 2, H + .04), (W / n * .985, deep - .3, .08), wood)
    front = [(W / 2 * (2 * i / 12 - 1), -edge(2 * i / 12 - 1)) for i in range(13)]
    line = lambda name, k, z, r, mat, part: lib.tube(name, [(x * k, y * k - .14, z) for x, y in part], r, mat, curve=False)
    line("edge", 1, H + .02, .09, gold, front)
    line("edge", 1, .12, .08, gold, front)
    line("strip", 1.004, H * .62, .07, M("sg_l1", "#FF9A3D", e=1.), front[:7])
    line("strip", 1.004, H * .62, .07, M("sg_l2", "#FF4F93", e=1.), front[6:])
    for x, y in front:
        lib.ball("bulb", (x * .985, y * .985, H + .2), .15, bulb)
    boxes.lock(boxes.common("mic"), (0, -(D / 2 + BOW) - .08, .5), .42)
    for s in (-1, 1):
        for k in range(3):
            high = H - .28 * (k + 1)
            lib.box("step", (s * (W / 2 + .35 + .45 * k), -1.2, high / 2), (.55, 2.2, high), dark2)
    folds = 26
    for i in range(folds):  # the curtain
        t = (i + .5) / folds * 2 - 1
        lib.cyl("fold", (t * 9.3, 3.0 - 1.26 * t * t + .12 * (-1) ** i, 5.35), .42, 8.6, velvet if i % 2 else velvet2)
    for s in (-1, 1):  # drapes at the sides, tied back
        for k in range(3):
            x = s * (9.4 - k * .55)
            lib.tube("drape", [(x, 1.2 - .15 * k, 9.7), (x + s * .15, 1.15 - .15 * k, 6.6), (s * (9.7 - .16 * k), 1.1 - .1 * k, 4.4), (s * (9.75 - .36 * k), 1.1 - .15 * k, H + .1)],
                     [.34, .32, .17, .36], velvet2 if k % 2 else velvet, curve=False)
        lib.cyl("tie", (s * 9.55, .98, 4.4), .46, .2, gold)
        for dx, dy in ((-.3, -.3), (.3, -.3), (-.3, .3), (.3, .3)):
            lib.link("mast", (s * 10 + dx, 1.3 + dy, 0), (s * 10 + dx, 1.3 + dy, 10.4), .08, alu)
        for k in range(8):
            a = (-1) ** k * .3
            lib.link("brace", (s * 10 + a, 1.0, k * 1.3), (s * 10 - a, 1.0, (k + 1) * 1.3), .05, alu)
        lib.box("foot", (s * 10, 1.3, .1), (1.1, 1.1, .2), dark)
        lib.box("cap", (s * 10, 1.3, 10.5), (1, 1, .3), gold)
    top = lambda t, dz, dy: (t * 10, 1.3 + dy, 10.2 + 1.5 * (1 - t * t) + dz)
    for dz, dy in ((-.3, -.3), (.3, -.3), (.3, .3)):
        lib.tube("arch", [top(-1 + 2 * i / 10, dz, dy) for i in range(11)], .08, alu, curve=False)
    for i in range(16):
        a = -.3 if i % 2 else .3
        lib.link("brace", top(-1 + 2 * i / 16, a, -.3), top(-1 + 2 * (i + 1) / 16, -a, -.3), .05, alu)
    with lib.under(lib.group("sign", (0, .72, 11.3))):
        sign()
    for x, tx in ((-7.4, -6.4), (0, 0), (7.4, 6.4)):  # the spotlights; lib/EncoreStage puts the light in
        t = x / 10
        p, q = Vector((x, .9, 9.75 + 1.5 * (1 - t * t))), Vector((tx, -.9, H + .1))
        d = (q - p).normalized()
        lib.link("lamp", p - d * .3, p + d * .3, .34, dark)
        lib.link("lens", p + d * .3, p + d * .36, .28, bulb)


def spot():
    """The broken ring of light that marks an empty place."""
    lamp = M("mark", "#FFE3B0", e=1.)
    for i in range(12):
        a = rad(30 * i)
        lib.box("dash", (math.cos(a) * 1.35, math.sin(a) * 1.35, .03), (.09, .42, .05), lamp, (0, 0, 30 * i))


palette, fields = [], []
TOL[0], SOFT[0] = .02, .42
for name, make in (("still", stage), ("sign", sign), ("legend", lambda: figures.plinth("legend", "#00FF00", "#00FF00")),
                   ("mythic", lambda: figures.plinth("mythic", "#00FF00", "#00FF00")), ("empty", spot)):
    fresh()
    root = lib.group("SPIN")
    with lib.under(root):
        make()
    model = still(root, palette)
    fields.append((name, text(model)))
    print("PARTS stage", name, len(model))
write("stage.luau", [("palette", '"' + " ".join(palette) + '"')] + fields)

if os.environ.get("STATS"):
    # Which pieces take the most parts.
    def tally(root):
        bpy.context.view_layer.update()
        n = {}
        for o in everything(root):
            kind = re.sub("[.][0-9]+$", "", o.name)
            n[kind] = n.get(kind, 0) + len(parts_of(o, []))
        return " ".join(f"{k}:{v}" for k, v in sorted(n.items(), key=lambda e: -e[1])[:16])
    for key in items.ITEMS:
        fresh()
        root = lib.group("SPIN")
        with lib.under(root):
            items.build(key)
        print("STAT tool", key, tally(root))
        fresh()
        root = lib.group("FIG")
        with lib.under(root):
            figures.build(key)
        print("STAT player", key, tally(root))
    for key in boxes.BOXES:
        for op in (False, True):
            fresh()
            root = lib.group("SPIN")
            with lib.under(root):
                boxes.build(key, op)
            print("STAT case", key, op, tally(root))
