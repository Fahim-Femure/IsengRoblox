from lib import *
import items

V = Vector


def orient(z, fwd=(0, -1, 0)):
    """Rotation whose local Z = z and local -Y is as close as possible to fwd."""
    z = V(z).normalized()
    f = V(fwd)
    y = -(f - z * f.dot(z))
    if y.length < 1e-4:
        y = V((1, 0, 0)).cross(z)
    y.normalize()
    x = y.cross(z).normalized()
    return Matrix((x, y, z)).transposed()


def limb(n, p0, p1, size, mat, fwd=(0, -1, 0), grow=.08, bev=.07):
    p0, p1 = V(p0), V(p1)
    d = p1 - p0
    o = box(n, (0, 0, 0), (size[0], size[1], d.length + grow * 2), mat, bev=bev)
    o.matrix_local = Matrix.Translation((p0 + p1) / 2) @ orient(d, fwd).to_4x4()
    return o


def ik(p0, p1, l1, l2, pole):
    p0, p1 = V(p0), V(p1)
    d = p1 - p0
    L = min(d.length, (l1 + l2) * .999)
    u = d.normalized()
    p1 = p0 + u * L
    a = (l1 * l1 - l2 * l2 + L * L) / (2 * L)
    h = math.sqrt(max(0, l1 * l1 - a * a))
    q = V(pole) - u * V(pole).dot(u)
    q.normalize()
    return p0 + u * a + q * h, p1


class Fig:
    """Blocky R15 statue, 5.1 studs, faces -Y."""

    def __init__(s, m, pelvis=(0, 0, 2), tr=(0, 0, 0), hr=(0, 0, 0), skirt=False, arm=.7):
        s.m = m
        s.P = V(pelvis)
        s.arm = arm
        s.T = group("torso", pelvis, tr)
        s.TM = Matrix.Translation(pelvis) @ Euler([rad(a) for a in tr]).to_matrix().to_4x4()
        with under(s.T):
            box("hips", (0, 0, .12), (1.86, .98, .5), m["dark"], bev=.08)
            box("chest", (0, 0, 1.12), (2.0, 1.02, 1.72), m["cloth"], bev=.1)
            cyl("neck", (0, 0, 2.05), .3, .3, m["skin"], seg=12)
            s.H = group("head", (0, -.02, 2.12), hr)
        s.HM = s.TM @ Matrix.Translation((0, -.02, 2.12)) @ Euler([rad(a) for a in hr]).to_matrix().to_4x4()
        with under(s.H):
            box("headb", (0, 0, .58), (1.2, 1.12, 1.16), m["skin"], bev=.2, seg=3)
            for q in (-1, 1):
                box("eye", (q * .25, -.565, .64), (.13, .04, .2), m["eye"], bev=.0)
            tube("smile", [(-.2, -.57, .34), (0, -.585, .28), (.2, -.57, .34)], .028, m["line"], 6)

    def shoulder(s, q): return s.TM @ V((q * 1.38, 0, 1.68))
    def w(s, p): return s.TM @ V(p)
    def h(s, p): return s.HM @ V(p)

    def armto(s, q, hand, pole=(0, .6, -1), sleeve=None, glove=None):
        a = s.shoulder(q)
        e, hnd = ik(a, hand, 1.05, 1.1, V(pole) + V((q * .8, 0, 0)))
        k = s.arm
        limb("uarm", a, e, (k, k, 1), sleeve or s.m["cloth"], grow=.2)
        limb("larm", e, hnd, (k * .94, k * .94, 1), sleeve or s.m["cloth"], grow=.06)
        d = (hnd - e).normalized()
        limb("hand", hnd - d * .04, hnd + d * .3, (k * .84, k * .84, 1), glove or s.m["skin"], grow=.05)
        s.elbow = e
        return hnd, d

    def leg(s, q, foot, pole=(0, -1, .1), boot=None, pants=None):
        a = s.P + V((q * .5, 0, .05))
        k, f = ik(a, V(foot) + V((0, 0, .3)), .98, .98, pole)
        limb("uleg", a, k, (.92, .94, 1), pants or s.m["dark"], grow=.1)
        limb("lleg", k, f, (.88, .9, 1), pants or s.m["dark"], grow=.05)
        box("boot", (f.x, f.y - .08, f.z - .13), (.96, 1.14, .36), boot or s.m["trim"], bev=.07)


BRONZE = {  # patina tint per legend statue
    "forgefire": ("#A8623A", "#6B3B26", "#D99A5B"), "frostkeys": ("#7E8E96", "#4E5F6B", "#C9DCE4"),
    "stonequake": ("#8C7A4A", "#5B5636", "#C4B074"), "goldenhour": ("#C08A35", "#7A4F20", "#F0C566"),
    "thornrose": ("#A5645C", "#6A3238", "#DB9C8B"), "sirencall": ("#4F9189", "#2B5B5C", "#9BD0C4"),
}
PRECIOUS = {  # material per mythic statue
    "stormsplit": ("#5C78A8", "#22355E", "#DDE7F2"), "prismatica": ("#4A4852", "#1E1D22", "#E4E4EA"),
    "ringfall": ("#565A9C", "#262C58", "#E8B65A"), "jadeserpent": ("#5DBB95", "#1D6B55", "#E2AE4B"),
    "halcyon": ("#DCD2C0", "#B79F78", "#E0A63C"), "eclipse": ("#4B4248", "#1C181C", "#C9C3C6"),
}


def mats(key):
    lab, fam, grade, c1, c2 = items.ITEMS[key]
    if grade == "legend":
        a, b, c = BRONZE[key]
        k = dict(r=.42, m=.72, noise=.16, nscale=2.2)
        return dict(skin=M(f"f_skin_{key}", c, **k), cloth=M(f"f_cloth_{key}", a, **k), dark=M(f"f_dark_{key}", b, **k), trim=M(f"f_trim_{key}", b, **k), hi=M(f"f_hi_{key}", c, r=.3, m=.8),
                    eye=M(f"f_line_{key}", "#2A211C", .7), line=M(f"f_line_{key}", "#2A211C", .7), glow=M(f"f_glow_{key}", c1, e=1., boost=4))
    a, b, c = PRECIOUS[key]
    k = dict(r=.2, m=.1, coat=1., noise=.08, nscale=2)
    g = M(f"f_glow_{key}", c1, e=1., boost=5)
    e = M(f"f_line_{key}", "#7A5320", .5) if key == "halcyon" else g   # glowing eyes vanish on pale stone
    return dict(skin=M(f"f_skin_{key}", a, **k), cloth=M(f"f_cloth_{key}", b if key != "halcyon" else a, **k), dark=M(f"f_dark_{key}", b, **k), trim=M(f"f_trim_{key}", c, r=.2, m=.9 if key in ("ringfall", "jadeserpent", "halcyon", "eclipse") else .3),
                hi=M(f"f_trim_{key}", c), eye=e, line=e, glow=g)


def put(key, matrix, bow=None):
    """Instrument at a matrix; the violin bow can go to its own matrix."""
    g = items.build(key)
    g.matrix_local = matrix
    if bow is not None:
        for o in g.children:
            if o.name.startswith("bow"):
                o.parent = g.parent
                o.matrix_local = bow
    return g


def mat4(loc, z, fwd, s):
    return Matrix.Translation(loc) @ orient(z, fwd).to_4x4() @ Matrix.Diagonal((*((s,) * 3 if not hasattr(s, "__len__") else s), 1))


def skirt(m, prof, seg=10, loc=(0, 0, 0), rot=(0, 0, 0), smooth=0):
    return lathe("skirt", prof, m, loc, rot, seg, smooth)


def locks(pts_list, r, mat):
    for pts in pts_list:
        tube("lock", pts, [r * .7, r, r * .9, r * .6, .01], mat, 7, 5, smooth=30)


# ---------------------------------------------------------------- twelve players
def s_forgefire(m):
    f = Fig(m, (0, .1, 2.05), (-6, 0, 6), (12, 0, 8))
    f.leg(-1, (-.95, .1, 0), (-.3, -1, 0))
    f.leg(1, (.95, -.45, .62), (.3, -1, .3))
    G = mat4((-.42, -1.08, 2.5), (math.sin(rad(60)), -.1, math.cos(rad(60))), (0, -1, .08), 1.0)
    put("forgefire", G)
    f.armto(-1, G @ V((-.42, -.42, -.42)), (-1, .6, -.2), glove=m["dark"])
    f.armto(1, G @ V((.16, -.02, 1.75)), (.8, .3, -1), glove=m["dark"])
    with under(f.T):
        prism("apron", [(-.7, 1.75), (.7, 1.75), (.92, .3), (.86, -1.0), (0, -1.2), (-.86, -1.0), (-.92, .3)], .12, m["dark"], (0, -.56, 0), bev=.03)
        for q in (-1, 1):
            ico("pad", (q * 1.36, 0, 1.98), .62, m["dark"], (1, .95, .5), 1, jitter=.14, seed=q + 3)
            link("strap", (q * .55, -.55, 1.7), (q * .62, .5, 1.9), .06, m["hi"])
    with under(f.H):
        box("band", (0, 0, .92), (1.28, 1.2, .2), m["dark"], bev=.05)
        for q in (-1, 1):
            cyl("goggle", (q * .3, -.66, .96), .24, .2, m["hi"], axis="y", seg=10)
            cyl("lens", (q * .3, -.77, .96), .16, .04, m["glow"], axis="y", seg=10)
        for k in range(7):
            crystal("spike", (-.42 + .14 * k, .05 - .1 * (k % 2), 1.06), .2, .5 + .2 * math.sin(k * 1.3), m["cloth"], (18, (k - 3) * 9, 0), 5, .7)
        prism("beard", [(-.5, .3), (.5, .3), (.42, -.05), (0, -.42), (-.42, -.05)], .2, m["cloth"], (0, -.52, 0), bev=.05)
    box("anvilb", (.95, -.45, .1), (1.1, .9, .2), m["trim"], bev=.05)
    box("anviln", (.95, -.45, .27), (.6, .55, .24), m["trim"], bev=.05)
    box("anvilt", (1.05, -.45, .5), (1.5, .8, .26), m["trim"], bev=.06)


def s_stormsplit(m):
    f = Fig(m, (0, .1, 2.0), (-10, 4, -8), (-14, 6, 0))
    f.leg(-1, (-1.05, .15, 0), (-.4, -1, 0))
    f.leg(1, (.85, -.3, 0), (.3, -1, 0))
    G = mat4((-.3, -1.05, 2.45), (math.sin(rad(56)), -.1, math.cos(rad(56))), (0, -1, .08), .98)
    put("stormsplit", G)
    hand, d = f.armto(-1, (-2.0, -.25, 5.45), (-1, .2, .2))
    f.armto(1, G @ V((.16, -.02, 1.7)), (.8, .3, -1))
    prism("pick", [(-.2, .22), (.2, .22), (.12, -.1), (0, -.26), (-.12, -.1)], .07, m["glow"], hand + V((-.05, 0, .55)), (0, 20, 0), bev=.02)
    with under(f.T):
        for i, (x, L, a) in enumerate(((-.95, 2.5, -22), (-.45, 2.9, -9), (.1, 3.0, 4), (.65, 2.8, 17), (1.05, 2.3, 30))):
            prism("tail", [(-.36, 0), (.36, 0), (.44, -L * .7), (.05, -L), (-.3, -L * .78)], .1, m["cloth"], (x, .52 + .06 * (i % 2), .5), (26, -a, 0), bev=.03)
            prism("tailg", [(-.03, -.2), (.03, -.2), (.05, -L * .7), (.0, -L * .9)], .13, m["glow"], (x, .52 + .06 * (i % 2), .5), (26, -a, 0), bev=0)
        for q in (-1, 1):
            prism("collar", [(0, 0), (q * .55, .1), (q * .75, .85), (q * .1, .5)], .12, m["trim"], (q * .22, -.42, 1.75), (-12, 0, 0), bev=.03)
            prism("lapel", [(0, 0), (q * .5, .75), (q * .16, .95)], .08, m["trim"], (q * .06, -.55, .9), bev=.02)
        prism("chestbolt", [(.05, .5), (-.2, -.02), (0, .0), (-.1, -.45), (.22, .12), (.02, .1), (.16, .5)], .05, m["glow"], (.0, -.56, 1.25), bev=0)
    with under(f.H):
        for k, (x, y, z, L, a, b) in enumerate(((-.5, -.1, .95, .8, -46, 0), (-.25, -.25, 1.08, .95, -24, -14), (.05, -.3, 1.12, 1.1, -4, -18), (.32, -.2, 1.08, .95, 18, -10), (.52, 0, .95, .85, 42, 0),
                                              (-.35, .3, 1.0, .9, -30, 30), (.0, .35, 1.08, 1.1, 0, 34), (.35, .3, 1.0, .9, 30, 30), (-.55, .3, .7, .7, -80, 20), (.55, .3, .7, .7, 80, 20))):
            crystal("hair", (x, y, z), .27, L, m["trim"], (-b, a, 0), 5, .8)


def s_frostkeys(m):
    tg = group("turn", (-1.0, .2, 0), (0, 0, 64))
    with under(tg):
        f = Fig(m, (0, .1, 2.0), (8, 0, 0), (14, 0, -6))
        f.leg(-1, (-.55, .1, 0))
        f.leg(1, (.55, .1, 0))
        K = Matrix.Translation((0, -1.62, 2.72)) @ Euler((rad(-8), 0, rad(180))).to_matrix().to_4x4() @ Matrix.Diagonal((.9, .9, .9, 1))
        put("frostkeys", K)
        ice = MATS["fk_ice2"]
        for q in (-1, 1):
            for k, (dx, a, h) in enumerate(((0, 0, 2.5), (.22, 16, 1.7), (-.2, -14, 1.5), (.05, 6, 1.1))):
                crystal("stand", (q * 1.25 + dx, -1.6 + .1 * (k % 2), 0), .26 - .03 * k, h, ice if k % 2 else MATS["fk_ice"], (0, a, k * 20), 6, .25)
        for q, t in ((-1, -.95), (1, .8)):
            f.armto(q, (t, -1.32, 3.18 if q < 0 else 3.3), (0, .7, -1))
        r = random.Random(3)
        with under(f.T):
            skirt(m["cloth"], [(1.02, .5), (1.16, -.1), (1.3, -.62), (1.05, -.62)], 8, (0, 0, 0), (0, 0, 22.5))
            for i in range(15):
                a = 2 * math.pi * i / 15
                ico("fur", (math.cos(a) * .82, math.sin(a) * .62, 1.95 + .05 * (i % 2)), .3, m["hi"], (1, 1, .85), 1, jitter=.18, seed=i)
            for i in range(13):
                a = 2 * math.pi * i / 13
                ico("fur2", (math.cos(a) * 1.2, math.sin(a) * 1.05, -.62), .2, m["hi"], (1, 1, .8), 1, jitter=.18, seed=i + 40)
            tube("scarf", [(.5, .5, 1.95), (1.0, .95, 1.9), (1.5, 1.2, 1.55), (1.95, 1.5, 1.7), (2.4, 1.6, 1.35)], [.2, .24, .26, .24, .18], m["dark"], 8, flat=.35)
        with under(f.H):
            lathe("beanie", [(.74, .72), (.78, .95), (.72, 1.2), (.5, 1.44), (.2, 1.54), (0, 1.55)], m["dark"], seg=14)
            ring("cuff", (0, 0, .82), .74, .14, m["hi"], seg=18, rseg=8)
            ico("pom", (0, 0, 1.68), .27, m["hi"], sub=1, jitter=.15)
            locks([[(q * .5, .1, .8), (q * .72, -.1, .4), (q * .66, -.2, 0), (q * .74, -.1, -.35)] for q in (-1, 1)], .16, m["cloth"])


def s_prismatica(m):
    f = Fig(m, (0, .1, 2.0), (-4, -5, 10), (4, 8, 4))
    f.leg(-1, (-.8, -.3, 0), (-.2, -1, 0))
    f.leg(1, (.9, .3, 0), (.4, -1, 0))
    G = Matrix.Translation((-.05, -1.08, 2.5)) @ Euler((rad(8), rad(-24), 0)).to_matrix().to_4x4() @ Matrix.Diagonal((-1.02, 1.02, 1.02, 1))
    put("prismatica", G)
    f.armto(-1, G @ V((.95, -.42, .42)), (-1, .6, -.1))
    f.armto(1, G @ V((-1.35, -.12, -.16)), (.7, .3, -1))
    sp = [MATS[f"pr_s{i}"] for i in range(7)]
    with under(f.T):
        for q in (-1, 1):
            prism("wedge", [(-.55, -.12), (.62, -.12), (.95, .5), (-.45, .32)], 1.0, m["trim"], (q * 1.42, 0, 1.92), (0, 0, 0 if q > 0 else 180), bev=.05)
            prism("jack", [(0, 0), (q * .7, .0), (q * 1.1, -2.0), (q * .5, -1.5)], .12, m["cloth"], (q * .3, .5, .55), (16, 0, 0), bev=.03)
        for i in range(7):
            box("stripe", (0, -.525, .55 + i * .18), (1.5 - .12 * abs(i - 3), .03, .09), sp[i], bev=0)
    with under(f.H):
        prism("visor", [(-.68, .82), (.68, .82), (.6, .5), (.12, .42), (0, .5), (-.12, .42), (-.6, .5)], .3, m["dark"], (0, -.5, 0), bev=.04)
        for i in range(7):
            box("vl", (-.51 + i * .17, -.665, .67), (.14, .03, .1), sp[i], bev=0)
        for i in range(7):
            a = -34 + i * 24
            prism("mohawk", [(-.24, 0), (.24, 0), (.04, .95 - .05 * abs(i - 2))], .2, sp[i] if i % 2 else m["trim"], (0, math.sin(rad(a)) * .5, .66 + math.cos(rad(a)) * .5), (-a, 0, 90), bev=.02)


def drummer_arms(f, stick, up=(5.0, 4.4)):
    for q, z in ((-1, up[0]), (1, up[1])):
        hand, d = f.armto(q, (q * 1.75, -.75, z), (q * 1, .3, -.6))
        tip = hand + V((-q * .5, -1.0, .95))
        tube("stick", [hand + V((q * .12, .2, -.2)), hand + V((0, -.05, .05)), tip], [.055, .05, .035], stick, 8, curve=False)
        ico("sticktip", tip, .085, stick, sub=1)


def s_stonequake(m):
    f = Fig(m, (0, 1.2, 2.35), (4, 0, 0), (8, -6, 6), arm=.76)
    f.leg(-1, (-1.1, .3, .4), (-.6, -1, .4))
    f.leg(1, (1.1, .3, .4), (.6, -1, .4))
    put("stonequake", Matrix.Translation((0, -.75, 1.28)) @ Matrix.Diagonal((.95, .95, .95, 1)))
    drummer_arms(f, m["hi"], (5.5, 4.9))
    for i in range(6):
        ico("throne", (-.7 + .28 * i, 1.35 + .2 * (i % 2), .9 + .35 * (i % 3)), .85, MATS["sq_st2"], sub=1, jitter=.18, seed=i)
    with under(f.T):
        for i in range(11):
            a = math.pi * 2 * i / 11
            ico("fur", (math.cos(a) * 1.25, math.sin(a) * .62, 1.86 + .08 * (i % 2)), .42, m["dark"], (1, 1, .8), 1, jitter=.2, seed=i)
        box("belt", (0, 0, .3), (2.08, 1.1, .3), m["dark"], bev=.06)
        cyl("buckle", (0, -.58, .3), .24, .1, m["glow"], axis="y", seg=6)
    with under(f.H):
        lathe("helm", [(.76, .74), (.78, .96), (.66, 1.22), (.36, 1.42), (0, 1.5)], m["dark"], seg=9, smooth=0)
        ring("rim", (0, 0, .8), .78, .09, m["hi"], seg=18, rseg=6)
        box("nose", (0, -.72, .72), (.16, .12, .5), m["hi"], bev=.03)
        for q in (-1, 1):
            tube("horn", [(q * .66, 0, 1.0), (q * 1.12, -.05, 1.06), (q * 1.42, -.1, 1.42), (q * 1.36, -.12, 1.9)], [.24, .2, .14, .01], m["hi"], 8)
        for x, L in ((-.36, .75), (-.12, 1.0), (.12, 1.0), (.36, .75)):
            tube("braid", [(x, -.5, .3), (x * 1.1, -.66, -.1), (x * 1.0, -.62, .2 - L)], [.17, .18, .06], m["cloth"], 6)
            ring("tie", (x * 1.02, -.63, .32 - L), .11, .04, m["hi"], seg=10, rseg=5)


def s_ringfall(m):
    f = Fig(m, (0, .95, 2.55), (2, 0, 0), (6, 6, -6), arm=.76)
    f.leg(-1, (-1.35, .1, 1.25), (-1, -1, .3))
    f.leg(1, (1.35, .1, 1.25), (1, -1, .3))
    put("ringfall", Matrix.Translation((0, -.85, 1.72)) @ Matrix.Diagonal((.88, .88, .88, 1)))
    drummer_arms(f, m["glow"], (5.6, 5.0))
    with under(f.T):
        ring("collar", (0, 0, 2.02), .72, .15, m["trim"], seg=24)
        box("pack", (0, .78, 1.2), (1.5, .6, 1.5), m["trim"], bev=.12)
        box("panel", (0, -.54, 1.2), (.9, .1, .55), m["trim"], bev=.04)
        for i in range(3):
            cyl("btn", (-.25 + .25 * i, -.62, 1.28), .08, .06, m["glow"], axis="y", seg=10)
        box("bl", (0, -.6, 1.06), (.6, .03, .07), m["glow"], bev=0)
        for q in (-1, 1):
            ring("sh", (q * 1.05, 0, 1.68), .5, .1, m["trim"], (0, 90, 0), 20)
    with under(f.H):
        gl = M("visorglass", "#C8BEFF", .05, 0, alpha=.2, coat=1.)
        ball("glass", (0, 0, .66), 1.02, gl)
        ring("hel", (0, 0, .66), 1.03, .07, m["trim"], (90, 0, 0), 40)
        ring("hel2", (0, 0, .02), .8, .1, m["trim"], seg=30)
        link("ant", (.5, .1, 1.56), (.62, .1, 2.05), .03, m["trim"])
        ico("antb", (.63, .1, 2.12), .12, m["glow"], sub=2)
        for i in range(7):
            a = i * 51
            ico("curl", (math.cos(rad(a)) * .38, math.sin(rad(a)) * .34, 1.12), .27, m["cloth"], sub=1, jitter=.1, seed=i)


def sax_pose(f, key, s=.74, tilt=0):
    mouth = f.h((0, -.6, .3))
    B = Euler((rad(-14 + tilt), 0, 0)).to_matrix() @ Euler((0, 0, rad(-90))).to_matrix()
    loc = mouth - (B @ V((-1.62, 0, 2.02))) * s
    G = Matrix.Translation(loc) @ B.to_4x4() @ Matrix.Diagonal((s, s, s, 1))
    put(key, G)
    f.armto(1, G @ V((-.4, .28, .85)), (1, .4, -.7))
    f.armto(-1, G @ V((-.4, -.28, -.35)), (-1, .4, -.7))
    return G


def s_goldenhour(m):
    tg = group("turn", (-.35, .1, 0), (0, 0, 52))
    with under(tg):
        f = Fig(m, (0, .1, 2.0), (-14, 0, 0), (12, 0, 0))
        f.leg(-1, (-.6, -.5, 0))
        f.leg(1, (.62, .45, 0))
        sax_pose(f, "goldenhour")
        with under(f.T):
            skirt(m["cloth"], [(1.0, .62), (1.12, 0), (1.2, -.42), (1.0, -.42)], 8, (0, 0, 0), (0, 0, 22.5))
            for q in (-1, 1):
                prism("lapel", [(0, 0), (q * .52, .8), (q * .3, .98), (q * .1, .98)], .08, m["dark"], (q * .03, -.55, .85), bev=.02)
            prism("tie", [(-.1, .9), (.1, .9), (.16, .1), (0, -.1), (-.16, .1)], .07, m["hi"], (0, -.56, .92), bev=.02)
        with under(f.H):
            lathe("brim", [(0, .9), (1.02, .84), (1.08, .9), (1.0, .96), (0, 1.0)], m["dark"], rot=(-4, 5, 0), seg=26)
            lathe("crown", [(.66, .95), (.64, 1.35), (.5, 1.52), (.2, 1.44), (0, 1.42)], m["dark"], rot=(-4, 5, 0), seg=18)
            ring("hband", (0, 0, 1.04), .665, .075, m["hi"], (-4, 5, 0), 26, 6)
            box("shade", (0, -.6, .66), (1.02, .08, .24), m["line"], bev=.04)


def s_jadeserpent(m):
    tg = group("turn", (-.35, .1, 0), (0, 0, 48))
    with under(tg):
        f = Fig(m, (0, .1, 2.0), (-8, 0, 0), (10, 0, 0))
        sax_pose(f, "jadeserpent", .78)
        with under(f.T):
            skirt(m["cloth"], [(1.0, .5), (1.12, 0), (1.3, -.9), (1.62, -1.86), (1.3, -1.9)], 10)
            skirt(m["skin"], [(1.03, .5), (1.2, 0), (1.36, -.6), (1.15, -.6)], 10)
            ring("obi", (0, 0, .42), 1.05, .2, m["trim"], seg=10, rseg=6, flat=1.)
            for q in (-1, 1):
                prism("sash", [(0, 0), (q * .3, 0), (q * .42, -1.5), (q * .12, -1.4)], .07, m["trim"], (q * .06, -1.25, .3), (-10, 0, 0), bev=.02)
                prism("col", [(0, 0), (q * .62, .85), (q * .4, 1.12), (q * .05, .5)], .1, m["trim"], (-q * .06, -.55, .75), bev=.02)
        with under(f.H):
            lathe("hair", [(.7, .55), (.74, .9), (.62, 1.18), (.3, 1.32), (0, 1.34)], m["dark"], (0, .24, 0), seg=14)
            ico("bun", (0, .1, 1.58), .36, m["dark"], (1, 1, .9), 2)
            ring("bunr", (0, .1, 1.36), .26, .08, m["trim"], seg=18)
            link("pin", (-.62, .1, 1.62), (.62, .1, 1.5), .045, m["trim"])
            tube("tail", [(0, .55, 1.1), (0, .95, .6), (.05, 1.0, -.2), (0, 1.15, -1.0)], [.26, .28, .2, .01], m["dark"], 8)
            tube("must", [(-.55, -.62, .1), (-.2, -.62, .36), (.2, -.62, .36), (.55, -.62, .1)], [.01, .07, .07, .01], m["dark"], 6)


def violin_pose(f, key, s=.84):
    ch = f.h((.42, -.62, .02))
    d = V((.86, -.62, .12)).normalized()
    n = V((-.12, -.62, .78))
    G = mat4(ch + d * 1.1 * s + V((.05, -.1, -.12)), d, n, s)
    # string contact for the bow
    c = G @ V((0, -.36, .02))
    bd = V((-.95, -.2, .16)).normalized()
    bd = (bd - n.normalized() * bd.dot(n.normalized())).normalized()
    B = mat4(c + bd * .5, -bd, n.cross(bd), s * .86)
    put(key, G, B)
    f.armto(1, G @ V((.0, .1, 1.5)), (.6, .5, -1))
    f.armto(-1, c + bd * (.5 + 1.4 * s * .86), (-1, .5, -.8))


def s_thornrose(m):
    f = Fig(m, (0, .1, 2.0), (-3, 4, 14), (8, 14, 12))
    violin_pose(f, "thornrose")
    with under(f.T):
        skirt(m["cloth"], [(.98, .55), (1.05, .2), (1.3, -.5), (1.75, -1.35), (2.05, -1.95), (1.5, -1.95)], 11)
        for lay, (z, r0, n) in enumerate(((-.1, 1.12, 7), (-.85, 1.5, 9))):
            for i in range(n):
                a = 360 / n * i + lay * 20
                g = group("p", (math.cos(rad(a)) * r0, math.sin(rad(a)) * r0, z + .3), (0, 0, a + 90))
                with under(g):
                    prism("pet", [(-.5, 0), (.5, 0), (.56, -.6), (.25, -1.0), (0, -.88), (-.25, -1.0), (-.56, -.6)], .1, m["dark"] if lay else m["hi"], rot=(-30, 0, 0), bev=.03)
        ring("belt", (0, 0, .5), 1.0, .1, m["hi"], seg=11)
    with under(f.H):
        lathe("hair", [(.72, .35), (.76, .8), (.68, 1.14), (.36, 1.34), (0, 1.38)], m["dark"], (0, .25, 0), seg=14)
        locks([[(x, y, .6), (x * 1.15, y + .12, 0), (x * 1.0, y + .05, -.7), (x * 1.25, y + .25, -1.4)] for x, y in ((-.62, .15), (.62, .15), (-.4, .55), (0, .65), (.4, .55))], .27, m["dark"])
        for i in range(7):
            a = 200 + 140 * i / 6
            items.rose((math.cos(rad(a)) * .7, math.sin(rad(a)) * .68, 1.12), .26, m["hi"], m["glow"], (62, 0, a + 90))


def s_halcyon(m):
    f = Fig(m, (0, .1, 2.35), (-6, 4, 12), (-2, 12, 12))
    violin_pose(f, "halcyon", .78)
    with under(f.T):
        skirt(m["cloth"], [(1.0, .55), (1.05, .1), (1.2, -.8), (1.3, -1.6), (1.62, -2.3), (1.1, -2.2)], 14)
        for i in range(10):
            a = rad(36 * i)
            tube("fold", [(math.cos(a) * 1.03, math.sin(a) * 1.0, .4), (math.cos(a) * 1.2, math.sin(a) * 1.18, -.7), (math.cos(a + .12) * 1.5, math.sin(a + .12) * 1.48, -2.1)], [.04, .11, .13], m["dark"] if i % 2 else m["cloth"], 7)
        tube("drape", [(1.1, -.4, 1.8), (.2, -.62, 1.3), (-.8, -.6, .7), (-1.05, .1, .4)], [.14, .2, .2, .12], m["dark"], 8, flat=.6)
        ring("belt", (0, 0, .5), 1.02, .1, m["trim"], seg=20)
        for q in (-1, 1):
            cyl("brooch", (q * .9, -.5, 1.8), .17, .1, m["trim"], axis="y", seg=10)
            tube("cape", [(q * .8, .5, 1.8), (q * 1.4, 1.1, .8), (q * 1.9, 1.3, -.4), (q * 2.3, 1.7, -1.2)], [.3, .5, .55, .1], m["cloth"], 8, flat=.18)
    with under(f.H):
        lathe("hair", [(.7, .4), (.76, .8), (.68, 1.14), (.36, 1.34), (0, 1.38)], m["dark"], (0, .25, 0), seg=14)
        locks([[(x, .4, .6), (x * 1.3, .6, 0), (x * 1.2, .7, -.6), (x * 1.6, .95, -1.1)] for x in (-.5, 0, .5)], .28, m["dark"])
        for q in (-1, 1):
            for i in range(5):
                prism("laurel", [(0, 0), (.1, .16), (0, .4), (-.1, .16)], .05, m["trim"], (q * (.22 + .11 * i), -.62 + .13 * i, 1.0 + .02 * i), (0, q * (30 + 10 * i), 0), bev=.012, seg=1)


def s_sirencall(m):
    f = Fig(m, (.35, .35, 2.0), (4, -8, -14), (-4, -6, -10))
    s = 1.08
    G = Matrix.Translation((-1.32, -1.0, 2.06 * s)) @ Euler((rad(-2), rad(9), 0)).to_matrix().to_4x4() @ Matrix.Diagonal((s, s, s, 1))
    put("sirencall", G)
    f.armto(-1, G @ V((-.04, .1, .55)), (-1, .5, -.4))
    f.armto(1, (2.75, -.95, 4.35), (.3, .3, -1))
    with under(f.T):
        skirt(m["cloth"], [(1.0, .5), (1.04, 0), (.98, -.6), (.86, -1.1), (1.1, -1.6), (1.5, -1.95), (1.1, -1.96)], 12)
        for i in range(4):
            ring("scale", (0, 0, .15 - .34 * i), 1.06 - .05 * i, .055, m["hi"], seg=12, rseg=6)
        for a in (-60, -20, 20, 60, 120, 180, 240):
            g = group("fin", (math.cos(rad(a - 90)) * .95, math.sin(rad(a - 90)) * .95, -1.2), (0, 0, a))
            with under(g):
                prism("fn", [(-.16, 0), (.16, 0), (.62, -.7), (.22, -.6), (0, -.82), (-.22, -.6), (-.62, -.7)], .08, m["hi"], rot=(-52, 0, 0), bev=.02)
        for q in (-1, 1):
            for k in range(5):
                prism("shell", [(-.03, 0), (.03, 0), (.12, .42), (0, .5), (-.12, .42)], .1, m["hi"], (q * .45, -.56, 1.0), (0, -56 + 28 * k, 0), bev=.03)
    with under(f.H):
        lathe("hair", [(.74, .3), (.78, .8), (.7, 1.16), (.36, 1.36), (0, 1.4)], m["dark"], (0, .28, 0), seg=14)
        locks([[(x, y, .7), (x + .35, y + .2, .1), (x + .2, y + .3, -.7), (x + .85, y + .5, -1.35), (x + 1.3, y + .5, -1.3)] for x, y in ((-.6, .2), (.62, .1), (-.3, .6), (.1, .7), (.45, .55))], .3, m["dark"])
        for i in range(5):
            a = -52 + 26 * i
            prism("crown", [(-.05, 0), (.05, 0), (.16, .5 - .06 * abs(i - 2)), (0, .66 - .08 * abs(i - 2)), (-.16, .5 - .06 * abs(i - 2))], .12, m["hi"], (0, -.42, .98), (-10, a, 0), bev=.03)
        ico("gem", (0, -.62, 1.1), .13, m["glow"], sub=2)


def s_eclipse(m):
    f = Fig(m, (0, .1, 2.0), (-8, -4, -6), (-8, -6, 4))
    f.leg(-1, (-.62, .1, 0))
    f.leg(1, (.7, -.25, 0))
    mouth = f.h((0, -.95, .34))
    d = V((.62, .3, .72)).normalized()
    s = .46
    G = mat4(mouth - d * 1.25 * s + V((-.42, -.3, -.42)), d, (0, -1, .3), s)
    put("eclipse", G)
    f.armto(-1, G @ V((0, 0, -.75)), (-1, .5, -.6))
    hand, dd = f.armto(1, (2.3, -.35, 5.25), (1, .2, -.3))
    with under(f.T):
        for i in range(9):                      # torn cloak
            a = -20 + 220 * i / 8
            g = group("ck", (0, 0, 0), (0, 0, a))
            with under(g):
                L = 3.5 + .35 * (i % 2)
                prism("cloak", [(-.34, 0), (.34, 0), (.62, -L * .8), (.3, -L * .86), (.05, -L), (-.25, -L * .84), (-.62, -L * .9)], .1, m["dark"] if i % 2 else m["cloth"], (0, 0, 0), (0, 0, 90), bev=.02)
                STATE_last = bpy.context.scene.objects[-1]
        for q in (-1, 1):
            for k in range(3):
                crystal("spk", (q * (1.1 + .2 * k), .05, 1.95 - .06 * k), .17, .8 - .16 * k, m["trim"] if k % 2 == 0 else m["glow"], (0, q * (18 + 26 * k), 0), 5, .85)
        ring("clasp", (0, -.58, 1.62), .2, .055, m["glow"], (90, 0, 0), 24)
        for q in (-1, 1):
            tube("rib", [(q * .16, -.55, 1.3), (q * .6, -.56, 1.15), (q * .85, -.5, .8)], [.03, .045, .01], m["glow"], 6)
            tube("rib", [(q * .12, -.55, .95), (q * .5, -.56, .8), (q * .7, -.5, .5)], [.03, .04, .01], m["glow"], 6)
    with under(f.H):
        lathe("hood", [(.98, -.12), (.94, .4), (.88, .9), (.62, 1.36), (.2, 1.66), (0, 1.86)], m["dark"], (0, .3, 0), (-12, 0, 0), seg=12, smooth=0)
        for i in range(7):
            a = -60 + 20 * i
            crystal("crown", (math.sin(rad(a)) * .8, -.38 - .1 * math.cos(rad(a)), .92 + .2 * math.cos(rad(a))), .09, .62 - .09 * abs(i - 3), m["glow"] if i % 2 else m["trim"], (12, a, 0), 5, .9)


def fix_cloak():
    """Cloak panels: hang from the shoulders and flare outwards."""
    for o in list(bpy.data.objects):
        if o.name.startswith("cloak"):
            o.location = (.95, 0, 1.9)
            o.rotation_euler = Euler((rad(-14), 0, rad(90)))


def plinth(grade, c1, c2):
    """Legend: two square steps. Mythic: three round tiers with a light gap. Returns the top height."""
    st = M("pl_st", "#2F2E33", .5, .1, noise=.12, nscale=2)
    st2 = M("pl_st2", "#45434B", .45, .1, noise=.1, nscale=2)
    br = M("pl_br", "#D9A24A", .25, 1.)
    pl = M("pl_plate", "#C9C2B8", .3, .7)
    if grade == "legend":
        gs = M("pl_gr_" + grade, "#E07A1F", .35, .1, coat=.6)
        box("p1", (0, 0, .16), (5.2, 4.6, .32), st, bev=.06)
        box("p2", (0, 0, .56), (4.7, 4.1, .52), st2, bev=.05)
        box("ptrim", (0, 0, .36), (4.84, 4.24, .1), br, bev=.02)
        box("pgr", (0, 0, .8), (4.74, 4.14, .1), gs, bev=.02)
        box("ptop", (0, 0, .87), (4.5, 3.9, .1), st, bev=.03)
        box("plate", (0, -2.08, .56), (1.9, .06, .34), pl, bev=.02)
        return .92
    gs = M("pl_gr_" + grade, "#A3195B", .3, .1, coat=.8)
    gl = M("pl_gl_" + c1, c1, e=1., boost=4)
    cyl("p1", (0, 0, .18), 2.95, .36, st, seg=40, bev=.06)
    ring("pt", (0, 0, .37), 2.86, .06, br, seg=64)
    cyl("pgl", (0, 0, .47), 2.45, .2, gl, seg=48, bev=0)
    cyl("p2", (0, 0, .82), 2.68, .5, st2, seg=40, bev=.05)
    cyl("pgr", (0, 0, 1.12), 2.7, .12, gs, seg=48, bev=.02)
    cyl("p3", (0, 0, 1.24), 2.5, .14, st, seg=40, bev=.04)
    ring("ptop", (0, 0, 1.31), 2.3, .035, gl, seg=64)
    for i in range(8):
        a = rad(45 * i + 22.5)
        box("stud", (math.cos(a) * 2.7, math.sin(a) * 2.7, .82), (.12, .2, .42), br, (0, 0, math.degrees(a)), bev=.03)
    box("plate", (0, -2.68, .82), (1.9, .1, .34), pl, bev=.02)
    return 1.31


def build(key):
    m = mats(key)
    globals()["s_" + key](m)
    if key == "eclipse":
        fix_cloak()
