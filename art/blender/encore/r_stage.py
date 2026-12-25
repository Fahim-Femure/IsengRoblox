import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from lib import *
import items, auras, figures, boxes
import r_stat
args = sys.argv[sys.argv.index("--") + 1:]
out, res, smp, which = args[0], int(args[1]), int(args[2]), args[3]
keys = args[4].split(",")
REF = os.path.join(os.path.dirname(HERE), "ref3d")
AMBER, WINE = "#E07A1F", "#A3195B"

LET = {
    "E": [[(1, 1), (0, 1), (0, 0), (1, 0)], [(0, .5), (.8, .5)]],
    "N": [[(0, 0), (0, 1), (1, 0), (1, 1)]],
    "C": [[(1, .82), (.75, 1), (.25, 1), (0, .75), (0, .25), (.25, 0), (.75, 0), (1, .18)]],
    "O": [[(.25, 1), (.75, 1), (1, .75), (1, .25), (.75, 0), (.25, 0), (0, .25), (0, .75), (.25, 1)]],
    "R": [[(0, 0), (0, 1), (.75, 1), (1, .82), (1, .66), (.75, .5), (0, .5)], [(.5, .5), (1, 0)]],
}


def word(txt, loc, h, mat, back, gap=.34, r=.055):
    w = h * .72
    tot = len(txt) * w + (len(txt) - 1) * h * gap
    x = loc[0] - tot / 2
    for ch in txt:
        for pl in LET[ch]:
            P = [(x + a * w, loc[1], loc[2] + b * h) for a, b in pl]
            tube("neon", P, r, mat, 8, curve=False)
            tube("neonb", [(p[0], p[1] + .1, p[2]) for p in P], r * 2.1, back, 8, curve=False)
        x += w + h * gap


def stage(full=("forgefire", "stormsplit", "goldenhour")):
    """Encore Stage: an open show stage, the opposite of the closed glass cabinets for Cash gear."""
    ch = M("sg_ch", "#2B2A2E", .45, .1, noise=.1, nscale=2)
    ch2 = M("sg_ch2", "#45434B", .5, .1)
    br = M("sg_br", "#E0A94A", .22, 1.)
    am = M("sg_am", AMBER, .3, coat=.8)
    wi = M("sg_wi", WINE, .3, coat=.8)
    bulb = M("sg_bulb", "#FFE3B0", e=1., boost=7)
    neon = M("sg_neon", "#FFB35C", e=1., boost=8)
    vel = M("sg_vel", "#A8322A", .8, noise=.05)
    vel.node_tree.nodes["Principled BSDF"].inputs["Sheen Weight"].default_value = .5
    wood = M("sg_wood", "#6F4429", .45, noise=.22, nscale=3, coat=.3)
    al = M("sg_al", "#B9BBC2", .3, .9)
    W, D, H = 19.6, 7.6, 1.0

    def deck(w, d, bow):
        n = 24
        f = [(-w / 2 + w * i / n, -(d / 2 + bow * (1 - (2 * i / n - 1) ** 2))) for i in range(n + 1)]
        return [(w / 2, d / 2), (-w / 2, d / 2)] + f
    P = deck(W, D, 1.5)
    prism("deck", P, H, ch, (0, 0, H / 2), (-90, 0, 0), bev=.06)
    for o in bpy.data.objects:
        if o.name == "deck":
            o.rotation_euler = (rad(90), 0, 0)
            o.scale = (1, 1, -1) if False else (1, 1, 1)
    # floor boards on top, trim and footlights along the bowed front
    prism("floor", [(x * .975, y * .965) for x, y in P], .08, wood, (0, 0, H + .03), (90, 0, 0), bev=.02)
    front = [(x, y) for x, y in P[2:]]
    F = lambda k, z: [(x * k, -abs(y) * k if y < 0 else y, z) for x, y in front]
    # prism rotated +90 about X maps local z to -y, so mirror the outline to keep the bow at the front
    tube("trim", [(x, y, H + .02) for x, y in front], .09, br, 8, curve=False)
    tube("strip1", [(x * 1.004, y * 1.012, H * .62) for x, y in front[:13]], .06, M("sg_l1", "#FF9A3D", e=1., boost=5), 8, curve=False)
    tube("strip2", [(x * 1.004, y * 1.012, H * .62) for x, y in front[12:]], .06, M("sg_l2", "#FF4F93", e=1., boost=5), 8, curve=False)
    tube("trimb", [(x * 1.004, y * 1.01, .12) for x, y in front], .08, br, 8, curve=False)
    for i in range(0, len(front), 1):
        x, y = front[i]
        ball("bulb", (x * .985, y * .985, H + .2), .13, bulb, seg=12)
    boxes_m = boxes.common("mic")
    boxes.lock(boxes_m, (0, -(D / 2 + 1.5) - .08, .5), .42)
    for s in (-1, 1):                           # steps at both ends
        for k in range(3):
            box("step", (s * (W / 2 + .35 + .45 * k), -1.2, (H - .28 * (k + 1)) / 2 + .02), (.55, 2.2, H - .28 * (k + 1)), ch2, bev=.04)
    # curved velvet curtain with folds
    n = 150
    bm = bmesh.new()
    rows = []
    for z, amp in ((H + .05, .3), (5.5, .24), (9.6, .16)):
        r_ = []
        for i in range(n + 1):
            t = i / n * 2 - 1
            r_.append(bm.verts.new((t * 9.3, 3.0 - .9 * t * t * 1.4 + amp * math.sin(i * 1.05), z)))
        rows.append(r_)
    for a, b in zip(rows, rows[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    c = from_bm(bm, "curtain", vel, smooth=80)
    c.modifiers.new("s", "SOLIDIFY").thickness = .08
    for s in (-1, 1):                           # side drapes, tied back
        for k in range(5):
            x = s * (9.5 - k * .34)
            tube("drape", [(x, 1.3 - .1 * k, 9.7), (x + s * .2, 1.25 - .1 * k, 6.6), (s * (9.75 - .1 * k), 1.2 - .06 * k, 4.4), (s * (9.75 - .22 * k), 1.2 - .1 * k, H + .1)], [.26, .24, .13, .27], vel, 8)
        ring("tie", (s * 9.55, 1.05, 4.4), .42, .1, br, (0, 0, 0), 20)
    # truss: two towers and a bowed top with the sign
    for s in (-1, 1):
        for dx, dy in ((-.3, -.3), (.3, -.3), (-.3, .3), (.3, .3)):
            link("tw", (s * 10.0 + dx, 1.3 + dy, 0), (s * 10.0 + dx, 1.3 + dy, 10.4), .07, al)
        for k in range(10):
            a = (-1) ** k * .3
            link("tz", (s * 10.0 + a, 1.0, k * 1.04), (s * 10.0 - a, 1.0, (k + 1) * 1.04), .045, al)
        box("foot", (s * 10.0, 1.3, .1), (1.1, 1.1, .2), ch, bev=.04)
        box("cap", (s * 10.0, 1.3, 10.5), (1.0, 1.0, .3), br, bev=.06)
    top = lambda t, dz, dy: (t * 10.0, 1.3 + dy, 10.2 + 1.5 * (1 - t * t) + dz)
    for dz, dy in ((-.3, -.3), (.3, -.3), (-.3, .3), (.3, .3)):
        tube("tt", [top(-1 + 2 * i / 24, dz, dy) for i in range(25)], .07, al, 8, curve=False)
    for i in range(24):
        a = -.3 if i % 2 else .3
        link("tz", top(-1 + 2 * i / 24, a, -.3), top(-1 + 2 * (i + 1) / 24, -a, -.3), .045, al)
    # sign: a pick-shaped plate carrying neon letters
    SP = [(-4.7, 1.0), (-4.2, 1.85), (0, 2.15), (4.2, 1.85), (4.7, 1.0), (3.6, -.35), (0, -1.05), (-3.6, -.35)]
    SO = [(v.x, v.y) for v in cr(SP, 5, True)]
    g = group("sign", (0, .72, 11.3))
    with under(g):
        prism("sp", [(x * 1.04, .55 + (z - .55) * 1.07) for x, z in SO], .3, br, (0, .06, 0), bev=.05)
        prism("sp2", SO, .36, ch, (0, 0, 0), bev=.05)
        word("ENCORE", (0, -.3, .12), 1.15, neon, ch2)
        for i in range(0, len(SO), 2):
            x, z = SO[i]
            ball("sb", (x * .95, -.24, .55 + (z - .55) * .9), .085, bulb, seg=10)
        star("ss", (0, -.28, -.45), .3, M("sg_l2", "#FF4F93", e=1.), 5, .45, .1)
    # spotlights
    cone = M("sg_cone", "#FFE9C4", e=1., alpha=.2, fade=(.5, 9.5), boost=0)
    for x, tx in ((-7.4, -6.4), (-3.6, -5.8), (0, 0), (3.6, 5.8), (7.4, 6.4)):
        t = x / 10
        p = V3(x, .9, 9.75 + 1.5 * (1 - t * t))
        q = V3(tx, -.9, H + .1)
        d = (q - p).normalized()
        e = [math.degrees(a) for a in d.to_track_quat("Z", "Y").to_euler()]
        gg = group("sp", p, e)
        with under(gg):
            lathe("can", [(.16, -.35), (.3, -.3), (.36, .3), (.33, .32), (.28, .1), (0, .1)], ch, seg=16)
            cyl("len", (0, 0, .24), .27, .03, bulb, seg=16, bev=0)
            with incoll("AURA"):
                lathe("beam", [(.26, .3), (1.9, (q - p).length)], cone, seg=28, smooth=60)
        spot(p, q, 1500 if full else 900, "#FFF0D8", 34, .6, .3)
    # three marks: Mythic in the middle and higher, Legend left and right
    slots = ((-6.35, -.55, "legend"), (0, -1.0, "mythic"), (6.35, -.55, "legend"))
    for (x, y, gr), key in zip(slots, full or (None,) * 3):
        z = H + .07 + (.5 if gr == "mythic" else 0)
        if gr == "mythic":
            cyl("riser", (x, y, H + .32), 3.2, .5, ch2, seg=48, bev=.05)
            ring("riserr", (x, y, H + .56), 3.2, .06, br, seg=64)
        gg = group("slot", (x, y, z))
        with under(gg):
            if key:
                r_stat.statue(key)
            else:
                figures.plinth(gr, "#FFE3B0", "#FFFFFF")
                ico_ring(gr)


def ico_ring(gr):
    m = M("sg_ph", "#FFE3B0", e=1., alpha=.55)
    z = .96 if gr == "legend" else 1.36
    for i in range(12):
        ring("ph", (0, 0, z), 1.5, .035, m, (0, 0, 30 * i), 8, 6, arc=(0, 18))


V3 = lambda x, y, z: Vector((x, y, z))


def cabinet(name, obj, loc, turn=0):
    """The approved glass cabinet from the 3D asset set, with its own instrument."""
    path = os.path.join(REF, name + ".blend")
    with bpy.data.libraries.load(path) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith("SM_Display")]
    g = group("CAB", loc, (0, 0, turn))
    for o in dst.objects:
        STATE["coll"].objects.link(o)
        if not o.parent:
            o.location = (0, 0, 0)
            o.parent = g
    return dst.objects


def cash_row(y=0):
    con = M("cs_con", "#B9B1A3", .9, noise=.08, nscale=3)
    con2 = M("cs_con2", "#8F887C", .9, noise=.08, nscale=3)
    box("pad", (0, y, .12), (12.4, 4.0, .24), con, bev=.05)
    box("pad2", (0, y, .05), (12.9, 4.5, .1), con2, bev=.03)
    bpy.context.view_layer.update()
    for i, (f, x) in enumerate((("SM_Mic_Legend_LanternQuarter", -4.0), ("SM_Guitar_Legend_CopperHowl", 0), ("SM_Synth_Legend_NeonAbacus", 4.0))):
        cabinet(f, None, (x, y, .24))
    gl = M("cs_glass", "#DDEBEE", .05, 0, alpha=.09)
    for x in (-4.0, 0, 4.0):
        cyl("glass", (x, y, .24 + 2.75), 1.16, 3.2, gl, (0, 0, 22.5), 8, bev=0)


def mark_foreign_glow():
    for mt in bpy.data.materials:
        if mt.name.startswith("MAT_Glow"):
            mt["glow"] = 1


def avatar(loc, rot=0, shirt="#2E8C86"):
    g = group("AV", loc, (0, 0, rot))
    sk = M("av_sk", "#C98F5E", .6)
    tee = M("av_t" + shirt, shirt, .7)
    pa = M("av_p", "#2B2A2E", .7)
    sh = M("av_s", "#F3E7D1", .6)
    hair = M("av_h", "#3A241B", .7)
    with under(g):
        for s in (-1, 1):
            box("l", (s * .5, 0, 1.12), (.94, .95, 1.8), pa, bev=.06)
            box("b", (s * .5, -.04, .16), (.98, 1.05, .32), sh, bev=.05)
            box("a", (s * 1.48, 0, 3.05), (.92, .92, 1.9), tee, bev=.06)
            box("h", (s * 1.48, 0, 1.98), (.86, .86, .34), sk, bev=.05)
        box("t", (0, 0, 3.02), (2, 1, 2), tee, bev=.06)
        box("hd", (0, 0, 4.6), (1.2, 1.15, 1.15), sk, bev=.18, seg=3)
        box("hr", (0, .12, 5.0), (1.32, 1.2, .55), hair, bev=.16, seg=3)
        for s in (-1, 1):
            box("e", (s * .25, -.58, 4.66), (.12, .03, .2), pa, bev=0)


def diorama():
    grass = M("dg_g", "#6F8A4A", .95, noise=.12, nscale=1.2)
    soil = M("dg_s", "#5B4032", .95, noise=.15, nscale=2)
    walk = M("dg_w", "#CFC6B5", .9, noise=.06, nscale=2)
    walk2 = M("dg_w2", "#A9A092", .9, noise=.06, nscale=2)
    brick = M("dg_b", "#A54B36", .85, noise=.1, nscale=6)
    cream = M("dg_c", "#EADBBE", .8)
    ch = M("sg_ch", "#2B2A2E", .45, .1, noise=.1, nscale=2)
    win = M("dg_win", "#FFD79A", e=1., boost=3)
    W, D = 47, 21
    box("soil", (0, 0, -1.0), (W, D, 1.6), soil, bev=.12)
    box("grass", (0, 0, -.12), (W + .1, D + .1, .3), grass, bev=.1)
    box("walk", (0, -7.6, .06), (W + .1, 4.4, .14), walk, bev=.03)
    for i in range(15):
        box("sl", (-W / 2 + 1.7 + i * 3.12, -7.6, .135), (.06, 4.3, .02), walk2, bev=0)
    # studio front behind both areas
    box("wall", (0, 8.4, 4.4), (W - 4, .8, 8.8), brick, bev=.05)
    box("coping", (0, 8.4, 8.95), (W - 3.4, 1.2, .4), cream, bev=.06)
    box("plint", (0, 7.95, .5), (W - 4, .3, 1.0), ch, bev=.03)
    for x in (-18.5, -13.6, -8.7):
        box("wf", (x, 7.95, 4.7), (3.9, .24, 3.9), cream, bev=.05)
        box("wg", (x, 7.85, 4.7), (3.3, .16, 3.3), win, bev=0)
        box("wm", (x, 7.78, 4.7), (.16, .12, 3.3), cream, bev=.02)
        box("wm", (x, 7.78, 5.3), (3.3, .12, .16), cream, bev=.02)
    box("path", (-13.6, -3.0, .05), (12.9, 5.2, .1), walk, bev=.03)
    g = group("CASH", (-13.6, 1.8, .03), scale=1.06)
    with under(g):
        cash_row()
    g = group("STG", (9.0, 1.0, .03))
    with under(g):
        stage()
    # a hedge line keeps the two areas apart
    hedge = M("dg_h", "#4E6B38", .95, noise=.2, nscale=5)
    for i in range(6):
        ico("hd", (-3.4, -3.2 + i * 1.7, .75), 1.0, hedge, (.8, .95, .85), 2, jitter=.09, seed=i)
    avatar((-20.6, -6.6, .13), 150)
    avatar((-4.6, -6.8, .13), 140, "#F2A33A")


for k in keys:
    reset()
    wide = k in ("stage0", "stage1", "diorama", "cash")
    setup((res, int(res * {"stage0": .68, "stage1": .68, "diorama": .46, "cash": .6}.get(k, 1))), smp, world=.34)
    with incoll("BODY"):
        if k == "stage0":
            stage(None)
        elif k == "stage1":
            stage()
        elif k == "cash":
            cash_row()
        elif k == "diorama":
            diorama()
        elif k.startswith("plinth"):
            figures.plinth(k[6:], "#FFE3B0", "#FFF")
    if k.startswith("stage"):
        camera((-3.2, -46, 11.5), (0, 0, 6.2), 62)
        area((-14, -20, 16), (0, 0, 4), 10, 3600, "#FFF2E2")
        area((16, -18, 7), (0, 0, 4), 10, 1500)
        area((0, -24, 5), (0, 0, 5), 8, 2600, "#FFF4E6")
    elif k == "cash":
        camera((-3, -26, 7.2), (0, 0, 2.6), 62)
        area((-9, -12, 11), (0, 0, 2), 7, 1900, "#FFF2E2")
        area((10, -10, 5), (0, 0, 2), 7, 700)
    elif k == "diorama":
        camera((-7, -72, 25), (0, 0, 4.2), 47)
        area((-26, -30, 30), (0, 0, 0), 16, 15000, "#FFEAD2")
        area((30, -26, 14), (0, 0, 2), 16, 5000, "#DCE6F0")
        area((9, -26, 6), (9, 0, 5), 8, 2600, "#FFF4E6")
    else:
        camera((-1.6, -18, 5.2), (0, 0, .62), 74)
        area((-6, -8, 9), (0, 0, 0), 5, 900, "#FFF2E2")
        area((7, -7, 3), (0, 0, 0), 5, 320)
    mark_foreign_glow()
    body = [o for o in bpy.data.collections["BODY"].all_objects if o.type == "MESH"]
    aur = [o for o in bpy.data.collections["AURA"].all_objects if o.type == "MESH"] if bpy.data.collections.get("AURA") else []
    passes(out, body, aur, "sc_" + k, which)
    print("DONE", k)
