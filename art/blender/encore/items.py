from lib import *

R = random.Random

# name: (label, family, grade, aura colour, second colour)
ITEMS = {
    "forgefire":   ("Forgefire", "guitar", "legend", "#FF7A2E", "#FFC36B"),
    "stormsplit":  ("Stormsplit", "guitar", "mythic", "#6FD0FF", "#EAF9FF"),
    "frostkeys":   ("Frostkeys", "keyboard", "legend", "#A9E9FF", "#F2FCFF"),
    "prismatica":  ("Prismatica", "keyboard", "mythic", "#FF6FB5", "#FFFFFF"),
    "stonequake":  ("Stonequake", "drum", "legend", "#B4E84A", "#EDFFC2"),
    "ringfall":    ("Ringfall", "drum", "mythic", "#A07CFF", "#FFE3B0"),
    "goldenhour":  ("Golden Hour", "sax", "legend", "#FFC94D", "#FFF0C2"),
    "jadeserpent": ("Jade Serpent", "sax", "mythic", "#2FE6A0", "#D2FFE9"),
    "thornrose":   ("Thornrose", "violin", "legend", "#FF5C8A", "#FFC2D3"),
    "halcyon":     ("Halcyon", "violin", "mythic", "#FFE9B8", "#FFFFFF"),
    "sirencall":   ("Siren Call", "mic", "legend", "#2FD8D0", "#D5FFFB"),
    "eclipse":     ("Eclipse", "mic", "mythic", "#FF3B4E", "#FFC0B0"),
}


def strings(x_w, z0, z1, y0, y1, mat, n=6, r=.0075, top_w=None):
    tw = top_w or x_w * .8
    for i in range(n):
        t = i / (n - 1) - .5
        link("string", (t * x_w, y0, z0), (t * tw, y1, z1), r, mat, 5)


def neck(z0, z1, mat, board, fret, y=-.24, w0=.27, w1=.21, nf=12, dots=None):
    h = z1 - z0
    prism("neck", [(-w0 / 2, 0), (w0 / 2, 0), (w1 / 2, h), (-w1 / 2, h)], .13, mat, (0, y + .1, z0), bev=.03)
    prism("board", [(-w0 / 2, 0), (w0 / 2, 0), (w1 / 2, h), (-w1 / 2, h)], .05, board, (0, y + .02, z0), bev=.008, seg=1)
    for i in range(1, nf + 1):
        z = z0 + h * (1 - (1 - i / (nf + 1)) ** 1.0)
        w = w0 + (w1 - w0) * (z - z0) / h
        box("fret", (0, y - .008, z), (w * .97, .014, .014), fret, bev=0)
        if dots and i in (3, 5, 7, 9):
            box("dot", (0, y - .006, z - h / (nf + 1) / 2), (.05, .012, .05), dots, bev=0)


# ------------------------------------------------------------------ guitars
def forgefire():
    rock = M("ff_rock", "#3A3230", .85, noise=.35, nscale=5)
    rock2 = M("ff_rock2", "#574A45", .8, noise=.3, nscale=7)
    iron = M("ff_iron", "#7E7A78", .35, .9)
    lava = M("ff_lava", "#FF7A2E", e=1., boost=5)
    hot = M("ff_hot", "#FFD27A", e=1., boost=4)
    # two basalt slabs around a molten core
    out = [(-.18, .52), (-.42, .66), (-.86, 1.16), (-.8, .62), (-.66, .22), (-.86, -.12), (-1.12, -.42), (-.98, -.92),
           (-.5, -1.24), (.1, -1.16), (.62, -1.34), (1.02, -.98), (1.06, -.46), (.78, -.1), (.66, .18), (.98, .74), (.52, .5), (.18, .46)]
    prism("slab_f", out, .17, rock, (0, -.135, 0), bev=.055, seg=1)
    prism("slab_b", out, .17, rock, (0, .135, 0), bev=.055, seg=1)
    prism("core", [(x * .985, z * .985) for x, z in out], .14, lava, bev=0)
    # raised plate
    prism("plate", [(-.3, .3), (.3, .3), (.52, -.05), (.44, -.75), (-.05, -.98), (-.5, -.72), (-.5, -.2)], .06, rock2, (0, -.235, 0), bev=.03, seg=1)
    for pts in ([(-.5, -.2), (-.68, -.36), (-.62, -.52), (-.88, -.66)], [(-.5, -.72), (-.66, -.84), (-.6, -1.0)],
                [(.5, -.3), (.66, -.36), (.72, -.56), (.94, -.62)], [(.44, -.75), (.6, -.88), (.62, -1.12)],
                [(-.4, .3), (-.52, .5), (-.5, .7), (-.68, .92)], [(.4, .22), (.55, .34), (.62, .5)],
                [(.3, .1), (.42, .06), (.5, -.05)], [(-.05, -.98), (.02, -1.1)]):
        tube("crack", [(x, -.225, z) for x, z in pts], [.03, .024, .012], lava, 6, curve=False)
    # horn tips
    crystal("tip", (-.83, 0, 1.08), .13, .42, iron, (0, -24, 0), 5, .8)
    crystal("tip", (.95, 0, .68), .12, .36, iron, (0, 28, 0), 5, .8)
    for z in (.02, -.32):
        box("pick", (0, -.285, z), (.46, .08, .16), iron, bev=.025)
        for i in range(6):
            ico("pole", (-.17 + i * .068, -.33, z), .018, hot, sub=1)
    box("bridge", (0, -.29, -.68), (.42, .1, .12), iron, bev=.03)
    for x, z in ((.6, -.62), (.72, -.82)):
        cyl("knob", (x, -.27, z), .085, .12, iron, axis="y", seg=8)
        cyl("knobt", (x, -.335, z), .045, .02, lava, axis="y", seg=8)
    neck(.3, 2.35, rock2, M("ff_board", "#1F1B1B", .6), iron, dots=lava)
    # hammer headstock
    box("handle", (0, -.15, 2.44), (.24, .16, .24), iron, bev=.04)
    box("hammer", (0, -.14, 2.74), (.86, .3, .4), rock, bev=.06, seg=1)
    box("hface", (-.47, -.14, 2.74), (.12, .34, .46), iron, bev=.04)
    prism("hclaw", [(.4, .2), (.4, -.2), (.86, .1)], .24, iron, (0, -.14, 2.74), bev=.03)
    tube("hcrack", [(-.38, -.3, 2.66), (-.15, -.3, 2.8), (.08, -.3, 2.7), (.36, -.3, 2.82)], [.014, .03, .014], lava, 6, curve=False)
    for s in (-1, 1):
        for k in range(3):
            cyl("peg", (s * (.18 + .02 * k), -.13, 2.5 + k * .0 + .0), .001, .001, iron)
    for i in range(3):
        for s in (-1, 1):
            cyl("peg", (-.22 + i * .22, -.14, 2.74 + s * .26), .05, .1, iron, seg=8)
    strings(.22, -.68, 2.42, -.345, -.29, hot)


def stormsplit():
    steel = M("st_steel", "#DCE6F0", .22, .35, coat=.5)
    navy = M("st_navy", "#1E3A6B", .3, .3, coat=.6)
    dark = M("st_dark", "#1B2230", .4, .4)
    bolt = M("st_bolt", "#8FE0FF", e=1., boost=7)
    core = M("st_core", "#F2FCFF", e=1., boost=6)
    # left half and right half, torn apart along a zigzag
    left = [(-.12, .62), (-.34, .7), (-.62, 1.34), (-.74, .66), (-.62, .2), (-1.0, -.08), (-1.34, -.62), (-.92, -.86), (-.7, -1.24),
            (-.2, -1.06), (-.34, -.62), (-.1, -.5), (-.3, -.02), (-.06, .1)]
    right = [(.14, .62), (.3, .58), (.84, 1.02), (.72, .42), (.62, .16), (.92, -.2), (1.06, -.7), (.74, -1.0), (.42, -1.62),
             (.02, -1.1), (-.08, -.62), (.16, -.5), (-.04, -.02), (.2, .1)]
    for nm, o, dx, m2 in (("L", left, -.07, navy), ("R", right, .07, navy)):
        prism("half" + nm, o, .34, steel, (dx, 0, 0), bev=.06, seg=2)
        cx = sum(p[0] for p in o) / len(o)
        cz = sum(p[1] for p in o) / len(o)
        prism("inlay" + nm, [(cx + (x - cx) * .74, cz + (z - cz) * .78) for x, z in o], .06, m2, (dx, -.18, 0), bev=.02)
    # lightning core
    zz = [(-.02, .78), (.17, .3), (.02, .24), (.1, -.1), (-.1, -.2), (.06, -.56), (-.18, -.62), (-.04, -1.7), (-.34, -.5), (-.12, -.42), (-.28, .02), (-.08, .1), (-.16, .5)]
    prism("bolt", zz, .2, bolt, (.02, -.03, 0), bev=0)
    prism("boltc", [(x * .5 - .02, z * .92 - .02) for x, z in zz], .26, core, (.02, -.03, 0), bev=0)
    for z in (.36, .08):
        box("pick", (0, -.25, z), (.4, .09, .13), dark, (0, 14, 0), bev=.025)
        box("pickl", (0, -.3, z), (.32, .02, .03), bolt, (0, 14, 0), bev=0)
    box("bridge", (0, -.25, -.56), (.4, .1, .11), dark, bev=.03)
    for x, z in ((.56, -.44), (.62, -.66)):
        cyl("knob", (x + .07, -.26, z), .08, .12, steel, axis="y", seg=10)
    neck(.55, 2.5, navy, dark, bolt, dots=core)
    # bolt-shaped headstock
    prism("head", [(-.12, 0), (.12, 0), (.2, .3), (.42, .34), (.1, .98), (.14, .56), (-.14, .52), (-.2, .2)], .14, steel, (0, -.13, 2.46), bev=.03)
    prism("headl", [(-.03, .1), (.06, .1), (.12, .36), (.24, .4), (.13, .62), (.14, .46), (-.04, .42)], .04, bolt, (0, -.21, 2.46), bev=0)
    for i in range(3):
        cyl("peg", (-.2, -.13, 2.62 + i * .13), .035, .12, steel, axis="x", seg=8)
        cyl("peg", (.27, -.13, 2.6 + i * .1), .035, .12, steel, axis="x", seg=8)
    strings(.22, -.56, 2.48, -.31, -.27, core)
    # torn shards
    for i, (x, z, s, a) in enumerate(((-1.5, -.2, .16, 20), (-1.2, .5, .12, -30), (1.34, .1, .15, 40), (1.3, -1.1, .13, 10), (-.95, -1.35, .14, 60), (.75, 1.4, .1, -20))):
        prism("shard", [(-s, -s * .4), (s * .3, -s), (s, s * .6), (-s * .2, s)], .1, steel if i % 2 else navy, (x, 0, z), (15 * i, 20, a), bev=.02)


# ------------------------------------------------------------------ keyboards
def frostkeys():
    ice = M("fk_ice", "#BFE6F7", .12, 0, coat=1., noise=.12, nscale=3)
    ice2 = M("fk_ice2", "#7FC4E8", .1, 0, coat=1.)
    deep = M("fk_deep", "#2D5E88", .25, coat=.8)
    white = M("fk_white", "#F4FBFF", .25, coat=.5)
    gl = M("fk_glow", "#C9F3FF", e=1., boost=4)
    snow = M("fk_snow", "#FFFFFF", .9)
    W = 4.0
    box("base", (0, .1, 0), (W, 1.3, .34), deep, bev=.07)
    box("top", (0, .42, .24), (W, .62, .2), ice, bev=.06)
    box("glowline", (0, -.565, -.02), (W - .3, .02, .05), gl, bev=0)
    n = 21
    kw = (W - .34) / n
    for i in range(n):
        x = -W / 2 + .17 + kw * (i + .5)
        box("wk", (x, -.24, .2), (kw * .9, .68, .12), white, bev=.016)
        if i % 7 not in (2, 6) and i < n - 1:
            box("bk", (x + kw / 2, -.08, .3), (kw * .56, .38, .14), deep, bev=.016)
    # panel
    for i in range(5):
        cyl("knob", (-1.55 + i * .3, .42, .39), .085, .1, ice2, seg=6)
    box("scr", (.35, .42, .35), (.8, .34, .03), gl, bev=.0)
    for i in range(6):
        box("pad", (1.0 + (i % 3) * .24, .34 + (i // 3) * .2, .36), (.17, .14, .05), ice2, bev=.012)
    # crystals growing from both ends and the back
    r = R(4)
    for s in (-1, 1):
        for i in range(8):
            h = r.uniform(.5, 1.25) * (1 - .06 * i)
            crystal("cr", (s * (W / 2 - .02 + r.uniform(-.22, .12)), .5 - i * .13, -.05 + r.uniform(-.1, .12)), r.uniform(.12, .22), h,
                    [ice, ice2, white][i % 3], (r.uniform(-25, 15), s * r.uniform(12, 62), r.uniform(0, 60)), 6, .35)
    for i in range(15):
        x = -1.75 + i * .25
        h = .35 + .8 * abs(math.sin(i * 1.7 + .6)) * (0.55 + .45 * abs(x) / 1.75)
        crystal("crb", (x, .72 + r.uniform(-.05, .1), .1), r.uniform(.1, .18), h, [ice2, ice, white][i % 3], (r.uniform(-26, -8), r.uniform(-16, 16), r.uniform(0, 60)), 6, .35)
    # icicles
    for i in range(17):
        x = -1.85 + i * .231
        crystal("icicle", (x, -.42 + (i % 3) * .22, -.12), r.uniform(.06, .1), r.uniform(.25, .75), ice if i % 2 else white, (180, 0, r.uniform(0, 60)), 6, .85)
    for x, w in ((-1.5, .5), (-.4, .35), (1.55, .42)):
        ico("snow", (x, .56, .36), w * .5, snow, (1.2, .5, .28), 3, smooth=60)


SPEC = ["#FF5A5F", "#FF9A3D", "#FFD94D", "#6FE36B", "#3FD0F0", "#5B7CFF", "#B56BFF"]


def prismatica():
    blk = M("pr_blk", "#25242A", .12, .2, coat=1.)
    blk2 = M("pr_blk2", "#3C3A43", .25, .4)
    chrome = M("pr_chr", "#DADDE3", .12, .95)
    white = M("pr_white", "#FFFFFF", e=1., boost=3)
    sp = [M(f"pr_s{i}", c, e=1., boost=4) for i, c in enumerate(SPEC)]
    # keytar lying along X, neck to the left
    body = [(-.7, .34), (1.5, .62), (2.1, 1.02), (1.92, .3), (2.2, -.14), (1.75, -.62), (.9, -.5), (-.75, -.36)]
    prism("body", body, .3, blk, bev=.06)
    # rainbow rim, one colour per edge segment
    k = len(body)
    for i in range(k):
        a, b = body[i], body[(i + 1) % k]
        link("rim", (a[0], -.17, a[1]), (b[0], -.17, b[1]), .028, sp[i % 7], 6)
    # neck: a long prism bar
    prism("neck", [(-.66, .17), (-.66, -.2), (-2.35, -.1), (-2.5, .02), (-2.35, .13)], .22, blk2, bev=.03)
    for i in range(7):
        x = -.86 - i * .215
        box("ribbon", (x, -.125, -.012), (.18, .03, .15), sp[i], bev=.008)
    prism("nhead", [(-.28, 0), (.12, .3), (.12, -.3)], .2, chrome, (-2.45, 0, .015), bev=.03)
    # keys: dark sharps over glowing naturals
    n = 14
    kw = 2.05 / n
    for i in range(n):
        x = -.5 + kw * (i + .5)
        box("wk", (x, -.2, -.1), (kw * .88, .12, .56), M("pr_key", "#F7F5F2", .2, coat=.6), bev=.014)
        box("kl", (x, -.265, -.33), (kw * .7, .012, .06), sp[int(i / n * 7)], bev=0)
        if i % 7 not in (2, 6) and i < n - 1:
            box("bk", (x + kw / 2, -.27, .01), (kw * .56, .12, .32), blk, bev=.014)
    # glass prism emblem that splits white light
    prism("tri", [(-.24, -.2), (.24, -.2), (0, .22)], .14, chrome, (1.82, -.2, .28), bev=.02)
    prism("tril", [(-.15, -.14), (.15, -.14), (0, .13)], .18, white, (1.82, -.2, .28), bev=0)
    for i in range(4):
        cyl("knob", (-.4 + i * .22, -.19, .33 + i * .025), .06, .1, chrome, axis="y", seg=10)
    for i in range(7):
        box("led", (.62 + i * .11, -.17, .36), (.06, .03, .09 + .03 * (i % 3)), sp[i], bev=0)


# ------------------------------------------------------------------ drums
def drum(n, loc, r, h, shell, skin, rim, rot=(0, 0, 0), seg=16, lugs=6, lugm=None):
    g = group(n, loc, rot)
    with under(g):
        cyl("shell", (0, 0, 0), r, h, shell, seg=seg, bev=.02)
        for s in (-1, 1):
            cyl("skin", (0, 0, s * (h / 2 + .005)), r * .95, .03, skin, seg=28)
            ring("hoop", (0, 0, s * h / 2), r * 1.0, .045, rim, seg=28, rseg=6)
        for i in range(lugs):
            a = 2 * math.pi * i / lugs + .3
            box("lug", (math.cos(a) * r * 1.03, math.sin(a) * r * 1.03, 0), (.07, .07, h * .7), lugm or rim, (0, 0, math.degrees(a)), bev=.015)
    return g


def stonequake():
    st = M("sq_st", "#8A8478", .9, noise=.3, nscale=4)
    st2 = M("sq_st2", "#5F5A52", .9, noise=.3, nscale=5)
    moss = M("sq_moss", "#6E8F3A", .95, noise=.35, nscale=12)
    hide = M("sq_hide", "#E9DEC6", .7, noise=.1)
    br = M("sq_br", "#A8783A", .35, .85)
    gl = M("sq_gl", "#B4E84A", e=1., boost=5)
    # kick, facing the viewer
    k = drum("kick", (0, 0, -.35), .98, .95, st, hide, st2, (90, 0, 0), 9, 0)
    with under(k):
        for i in range(9):
            a = 2 * math.pi * i / 9 + .35
            ico("claw", (math.cos(a) * 1.02, math.sin(a) * 1.02, .47), .17, st2, sub=1, jitter=.2, seed=i)
        # rune: a fault line across the skin
        tube("rune", [(-.62, .12, .53), (-.3, -.1, .53), (-.12, .2, .53), (.1, -.22, .53), (.3, .08, .53), (.64, -.12, .53)], [.02, .045, .055, .045, .02], gl, 6, curve=False)
        for a, b in (((-.12, .2), (-.22, .5)), ((.1, -.22), (.02, -.55)), ((.3, .08), (.46, .36)), ((-.3, -.1), (-.46, -.36))):
            tube("rune", [(*a, .53), (*b, .53)], [.035, .012], gl, 6, curve=False)
    # toms, floor tom, snare
    for x, rr, tilt in ((-.52, .46, 14), (.52, .5, -14)):
        g = drum("tom", (x, -.05, .92), rr, .48, st, hide, st2, (24, tilt * .4, 0), 8, 0)
        with under(g):
            tube("vein", [(math.cos(a) * rr * 1.0, math.sin(a) * rr * 1.0, (-.12 if i % 2 else .12)) for i, a in enumerate([2 * math.pi * j / 16 for j in range(16)])], .022, gl, 6, closed=True, curve=False)
        tube("post", [(x * .6, .1, .5), (x, .1, .8)], .11, st2, 6, curve=False)
    g = drum("floor", (1.5, -.15, -.45), .6, .9, st, hide, st2, (0, 0, 10), 8, 0)
    with under(g):
        tube("vein", [(math.cos(a) * .605, math.sin(a) * .605, (-.2 if i % 2 else .14)) for i, a in enumerate([2 * math.pi * j / 16 for j in range(16)])], .026, gl, 6, closed=True, curve=False)
    g = drum("snare", (-1.42, -.35, .12), .5, .32, st2, hide, st, (10, 6, 0), 8, 0)
    # rock pillars
    for x, y, h in ((-1.42, -.32, 1.15),):
        lathe("pillar", [(.34, 0), (.2, .25), (.16, .7), (.3, h)], st, (x, y, -1.33), seg=7, smooth=0)
    for i in range(3):
        a = rad(90 + 120 * i)
        ico("foot", (1.5 + .5 * math.cos(a), -.15 + .5 * math.sin(a), -1.08), .26, st2, sub=1, jitter=.2, seed=i + 20)
    for s in (-1, 1):
        ico("wedge", (s * .82, -.2, -1.14), .34, st2, (1.2, 1, .7), 1, jitter=.2, seed=5 + s)
    # hammered cymbals on stone spires
    for x, y, z, rr, rx, ry in ((-1.35, .5, 1.72, .74, 14, 14), (1.42, .5, 1.95, .82, 12, -14)):
        lathe("spire", [(.36, 0), (.17, .5), (.1, 1.6), (.05, z + 1.33)], st2, (x, y, -1.33), seg=6, smooth=0)
        g = group("cym", (x, y, z), (rx, ry, 0))
        with under(g):
            lathe("cy", [(0, .1), (.14, .09), (.2, .03), (rr * .6, .0), (rr, -.07), (rr * .98, -.09), (.2, .0), (0, .05)], br, seg=11, smooth=0)
            ring("cyg", (0, 0, -.015), rr * .62, .016, gl, seg=22, rseg=5)
            ico("nut", (0, 0, .13), .06, st, sub=1)
    r = R(8)
    for i in range(16):
        x, y, z = [(-.9, -.4, .32), (.75, -.42, .3), (1.5, -.7, -.02), (1.1, -.55, -.05), (-1.15, -.75, .1), (0, -.42, .62), (-.3, -.45, .6), (-1.7, -.7, .02),
                   (.95, -.6, -1.2), (-1.0, -.6, -1.2), (1.95, -.4, -.06), (-1.45, .25, .2), (1.45, .25, .5), (.3, -.45, .6), (-.95, -.4, -.1), (-1.5, -.6, -1.15)][i]
        ico("moss", (x, y, z), r.uniform(.1, .2), moss, (1.3, .8, .55), 2, jitter=.12, seed=i)


def ringfall():
    navy = M("rf_navy", "#27305E", .35, .2, coat=.6, noise=.25, nscale=3)
    navy2 = M("rf_navy2", "#4A4C86", .4, .1, noise=.3, nscale=2.5)
    gold = M("rf_gold", "#E8B65A", .2, .95)
    skin = M("rf_skin", "#EFE9FF", .4)
    v = M("rf_v", "#A07CFF", e=1., boost=5)
    w = M("rf_w", "#FFE3B0", e=1., boost=5)
    # kick = a planet cut flat at the front
    g = group("kick", (0, 0, -.35))
    with under(g):
        prof = [(0, -1.02)] + [(1.05 * math.cos(a), 1.05 * math.sin(a)) for a in [rad(-75 + i * 13.5) for i in range(10)]] + [(.9, .56), (0, .56)]
        lathe("planet", prof, navy, rot=(90, 0, 0), seg=28)
        cyl("skin", (0, -.575, 0), .82, .04, skin, axis="y", seg=32)
        ring("hoop", (0, -.57, 0), .88, .06, gold, (90, 0, 0), 36)
        for i in range(8):
            a = 2 * math.pi * i / 8
            star("st", (math.cos(a) * .6, -.605, math.sin(a) * .6), .07 if i % 2 else .11, v, depth=.02)
        ring("cr", (0, -.6, 0), .32, .03, v, (90, 0, 0), 32)
        ico("sun", (0, -.6, 0), .15, w, (1, .35, 1), 2)
        # Saturn ring around the kick
        ring("sat", (0, 0, 0), 1.72, .13, gold, (-16, 14, 0), 64, 6, .16)
        ring("sat2", (0, 0, 0), 1.45, .06, v, (-16, 14, 0), 64, 6, .3)
    # toms = moons with flat skins, floating
    for x, y, z, rr, ry, m in ((-.62, -.15, 1.12, .46, 10, navy2), (.6, -.15, 1.2, .5, -10, navy2), (1.86, -.45, .32, .58, -8, navy), (-1.86, -.45, .3, .48, 8, navy)):
        g = group("moon", (x, y, z), (22, ry, 0))
        with under(g):
            prof = [(0, -rr)] + [(rr * math.cos(a), rr * math.sin(a)) for a in [rad(-70 + i * 12) for i in range(9)]] + [(rr * .86, rr * .5), (0, rr * .5)]
            lathe("ms", prof, m, seg=20)
            cyl("sk", (0, 0, rr * .52), rr * .82, .03, skin, seg=28)
            ring("hp", (0, 0, rr * .52), rr * .87, .045, gold, seg=30)
            ring("gl", (0, 0, .02), rr * 1.0, .02, v, seg=30)
    # cymbals = ringed little stars
    for x, y, z, rr, rx, ry in ((-1.6, .3, 1.95, .8, 12, 16), (1.65, .3, 2.1, .86, 12, -18)):
        g = group("cym", (x, y, z), (rx, ry, 0))
        with under(g):
            ico("s", (0, 0, 0), .2, w, sub=2)
            ring("c", (0, 0, 0), rr * .72, rr * .26, gold, seg=48, rseg=6, flat=.07)
            ring("c2", (0, 0, 0), rr * 1.08, .022, v, seg=48)
    for i, (x, y, z, s) in enumerate(((-1.15, -.6, -1.15, .13), (1.3, -.5, -1.2, .17), (-2.2, .1, -.6, .12), (2.35, 0, 1.2, .1), (0, .1, 2.0, .12))):
        ico("asteroid", (x, y, z), s, navy2, (1.2, .9, .9), 1, jitter=.15, seed=i)


# ------------------------------------------------------------------ saxophones
def goldenhour():
    gold = M("gh_gold", "#F2B53A", .18, 1., coat=.4)
    dark = M("gh_dark", "#B9782A", .3, 1.)
    ivory = M("gh_iv", "#FAF1DC", .3, coat=.6)
    blk = M("gh_blk", "#26211F", .3)
    sun = M("gh_sun", "#FFD56B", e=1., boost=6)
    core = M("gh_core", "#FFF6DA", e=1., boost=5)
    tube("body", [(-.42, 0, 1.75), (-.4, 0, 1.0), (-.38, 0, 0), (-.34, 0, -.9), (-.2, 0, -1.42), (.18, 0, -1.62), (.56, 0, -1.4), (.72, 0, -.9), (.82, -.04, -.35)],
         [.1, .13, .17, .21, .25, .28, .3, .33, .38], gold, 20, 8)
    # flared bell
    g = group("bell", (.84, -.05, -.32), (12, 14, 0))
    with under(g):
        lathe("bl", [(.36, -.1), (.42, .2), (.54, .5), (.78, .74), (.84, .76), (.8, .79), (.72, .74), (.5, .5), (.38, .2), (.32, -.05)], gold, seg=32)
        cyl("glowin", (0, 0, .34), .4, .02, core, seg=32)
        cyl("glowin", (0, 0, .5), .47, .015, sun, seg=32)
        # sunrays around the bell rim
        for i in range(16):
            a = 2 * math.pi * i / 16
            L = .42 if i % 2 == 0 else .26
            rg = group("ray", (math.cos(a) * .82, math.sin(a) * .82, .77), (0, 0, math.degrees(a) - 90))
            with under(rg):
                prism("r", [(-.085, 0), (.085, 0), (0, L)], .04, gold if i % 2 == 0 else dark, (0, 0, 0), (-68, 0, 0), bev=.008, seg=1)
    # neck and mouthpiece
    tube("neck", [(-.42, 0, 1.72), (-.43, 0, 2.0), (-.56, 0, 2.24), (-.86, 0, 2.32), (-1.16, 0, 2.22)], [.095, .085, .075, .065], gold, 14, 8)
    tube("mouth", [(-1.08, 0, 2.26), (-1.3, 0, 2.17), (-1.62, 0, 2.02)], [.085, .1, .055], blk, 12, 6)
    ring("lig", (-1.22, 0, 2.205), .1, .02, gold, (0, 66, 0), 20)
    for z in (1.72, 1.55):
        ring("col", (-.42, 0, z), .13, .035, dark, seg=24)
    # keywork
    for i, z in enumerate((1.25, .93, .61, .2, -.12, -.44)):
        xx = -.4 + .012 * i
        cyl("cup", (xx, -.2 - .012 * i, z), .125 + .006 * i, .07, dark, axis="y", seg=18)
        cyl("pearl", (xx, -.245 - .012 * i, z), .075, .03, ivory, axis="y", seg=18)
    link("rod", (-.24, -.14, 1.4), (-.17, -.2, -.75), .02, dark)
    link("rod", (-.58, -.12, 1.3), (-.56, -.14, -.6), .02, dark)
    for z in (1.0, .4, -.3):
        link("post", (-.24, -.14, z), (-.4, 0, z), .018, dark)
    for x, z, s in ((-.14, -1.02, .15), (.08, -1.22, .16), (.66, -.72, .17)):
        cyl("bigcup", (x, -.31, z), s, .07, dark, axis="y", seg=20)
        ring("bc", (x, -.35, z), s * .6, .016, sun, (90, 0, 0), 20)
    # guard with a sun disc
    ring("disc", (.3, -.3, -.35), .17, .03, dark, (90, 0, 0), 24)
    cyl("discg", (.3, -.3, -.35), .11, .03, sun, axis="y", seg=20)
    link("brace", (-.2, -.12, -.35), (.14, -.28, -.35), .03, dark)
    link("brace", (.46, -.28, -.35), (.6, -.14, -.38), .03, dark)


def jadeserpent():
    jade = M("js_j", "#2C9C78", .22, .1, coat=1., noise=.18, nscale=4)
    jade2 = M("js_j2", "#17614E", .3, .1, coat=.7)
    pale = M("js_p", "#CDEBD3", .3, coat=.6)
    gold = M("js_g", "#E2AE4B", .2, 1.)
    gl = M("js_gl", "#2FE6A0", e=1., boost=5)
    eye = M("js_e", "#FFE66B", e=1., boost=5)
    path = [(-.5, 0, 1.8), (-.28, 0, 1.3), (-.56, 0, .72), (-.26, 0, .1), (-.52, 0, -.55), (-.36, 0, -1.2), (.1, 0, -1.6), (.62, 0, -1.34), (.74, -.03, -.75), (.72, -.06, -.2), (.9, -.12, .3)]
    P = cr(path, 8)
    Rr = lerpl([.1, .13, .16, .19, .21, .23, .26, .28, .29, .3, .3], len(P))
    tube("body", path, [.1, .13, .16, .19, .21, .23, .26, .28, .29, .3, .3], jade, 16, 8)
    # scale collars
    for i in range(4, len(P) - 3, 5):
        d = (P[i + 1] - P[i - 1]).normalized()
        q = d.to_track_quat("Z", "Y").to_euler()
        ring("sc", P[i], Rr[i] * 1.03, .035, gold if (i // 5) % 2 else jade2, [math.degrees(a) for a in q], 22, 6)
    # sail fins along the outer back
    for i in (10, 19, 28, 37, 46, 56, 66):
        d = (P[i + 1] - P[i - 1]).normalized()
        side = Vector((d.z, 0, -d.x)) * (1 if P[i].x > .3 else -1)
        ang = math.degrees(math.atan2(side.x, side.z))
        k = .75 + i / 90
        prism("fin", [(-.2 * k, 0), (.2 * k, 0), (.17 * k, .16 * k), (.02 * k, .2 * k), (-.03 * k, .44 * k), (-.17 * k, .2 * k)], .05, gl if i in (19, 37, 56) else jade2, P[i] + side * Rr[i] * .8, (0, ang, 0), bev=.012, seg=1)
    # mouthpiece = tail
    tube("neck", [(-.5, 0, 1.76), (-.62, 0, 2.1), (-.92, 0, 2.28), (-1.24, 0, 2.18)], [.1, .085, .07], gold, 14, 8)
    tube("mouth", [(-1.16, 0, 2.21), (-1.4, 0, 2.12), (-1.72, 0, 1.96)], [.08, .1, .05], jade2, 12, 6)
    for i, z in enumerate((1.36, 1.02, .66, .3, -.06, -.45, -.85)):
        k = min(range(len(P)), key=lambda q: abs(P[q].z - z) + (P[q].x > .1) * 9)
        cyl("cup", (P[k].x, -Rr[k] - .05, z), .11 + .006 * i, .07, gold, axis="y", seg=16)
        ico("gem", (P[k].x, -Rr[k] - .1, z), .055, gl, sub=1)
    # serpent head as the bell, seen from the side, jaws open to the upper right
    g = group("head", (.98, -.12, .5), (0, -38, 14), 1.18)
    with under(g):
        prism("skull", [(-.42, -.34), (-.52, .02), (-.36, .34), (-.02, .46), (.24, .32), (.56, .32), (.82, .4), (.95, .22), (.86, .06), (.5, .05), (.08, -.04), (-.1, -.3)], .56, jade, bev=.11, seg=2)
        jg = group("jaw", (-.12, 0, -.12), (0, 24, 0))
        with under(jg):
            prism("jaw", [(-.24, -.06), (.06, .02), (.42, -.06), (.72, .02), (.84, -.08), (.68, -.24), (.2, -.32), (-.2, -.26)], .46, jade2, bev=.08, seg=2)
            prism("tongue", [(0, .0), (.5, -.01), (.76, .12), (.5, .08), (.0, .1)], .16, gl, bev=.01)
            for s in (-1, 1):
                crystal("fangl", (.66, s * .15, -.02), .05, .24, pale, (0, 8, 0), 6, .9)
        prism("throat", [(-.05, -.06), (.42, .0), (.36, -.24), (.0, -.22)], .36, gl, bev=0)
        for s in (-1, 1):
            crystal("fang", (.78, s * .19, .12), .065, .34, pale, (0, 176, 0), 6, .92)
            crystal("fang", (.52, s * .2, .1), .045, .2, pale, (0, 178, 0), 6, .92)
            ico("eye", (.12, s * .27, .22), .1, eye, (1, .5, 1), 2)
            tube("brow", [(-.16, s * .27, .3), (.1, s * .33, .42), (.34, s * .3, .3)], [.03, .07, .02], gold, 8)
            tube("horn", [(-.22, s * .18, .3), (-.52, s * .28, .52), (-.88, s * .34, .56), (-1.12, s * .32, .84)], [.1, .085, .055, .005], gold, 8)
            ico("nostril", (.84, s * .16, .33), .05, jade2, sub=1)
            tube("whisk", [(.84, s * .22, .22), (1.1, s * .34, .34), (1.2, s * .4, .62), (1.42, s * .42, .72)], [.03, .022, .004], gl, 6)
            prism("frill", [(0, 0), (-.2, .3), (-.24, .06), (-.46, .08), (-.32, -.12), (-.5, -.28), (-.18, -.26)], .04, gl, (-.36, s * .27, -.04), (0, 0, -s * 24), bev=0)


# ------------------------------------------------------------------ violins
def violin_outline(k=1.):
    h = [(.0, 1.02), (.3, 1.0), (.52, .84), (.55, .6), (.46, .44), (.36, .2), (.4, -.06), (.56, -.2), (.68, -.46), (.66, -.8), (.46, -1.06), (.2, -1.14), (0, -1.15)]
    pts = [(x * k, z * k) for x, z in h] + [(-x * k, z * k) for x, z in reversed(h[1:-1])]
    p = cr(pts, 3, True)
    return [(v.x, v.y) for v in p] if len(p[0]) == 3 else [(v[0], v[1]) for v in p]


def fhole(mat, y, s=1, dx=.27):
    for q in (-1, 1):
        tube("fh", [(q * (dx - .06), y, .1), (q * (dx - .08), y, .17), (q * (dx - .02), y, .2), (q * dx, y, -.02), (q * (dx + .03), y, -.24), (q * (dx + .1), y, -.22), (q * (dx + .08), y, -.14)],
             [.016, .022, .03, .03, .022, .016], mat, 6)


def rose(loc, r, mat, mat2, rot=(0, 0, 0)):
    g = group("rose", loc, rot)
    with under(g):
        ico("c", (0, 0, .02), r * .3, mat2, sub=2)
        for ringi, (n, rr, tilt, sz) in enumerate(((3, .22, 14, .55), (5, .42, 34, .72), (6, .66, 58, .85))):
            for i in range(n):
                a = 360 / n * i + ringi * 25
                pg = group("p", (0, 0, 0), (0, 0, a))
                with under(pg):
                    ico("pt", (0, -r * rr, r * (.32 - .13 * ringi)), r * sz * .55, mat if ringi else mat2, (1, .2, .9), 2, (tilt, 0, 0), smooth=60)


def thornrose():
    wood = M("tr_w", "#7A1F2B", .25, coat=1., noise=.18, nscale=3)
    wood2 = M("tr_w2", "#4A1420", .3, coat=.8)
    blk = M("tr_b", "#2A1A1C", .4)
    vine = M("tr_v", "#4B6B3C", .6)
    thorn = M("tr_t", "#8C6A45", .5)
    petal = M("tr_p", "#E23B62", .5)
    petal2 = M("tr_p2", "#A81E42", .5)
    gl = M("tr_g", "#FF6F98", e=1., boost=5)
    o = violin_outline()
    prism("body", o, .3, wood, bev=.06)
    prism("ribs", [(x * 1.03, z * 1.02) for x, z in o], .1, wood2, bev=.02)
    fhole(gl, -.155)
    prism("board", [(-.09, -.12), (.09, -.12), (.07, 1.95), (-.07, 1.95)], .07, blk, (0, -.24, 0), bev=.02)
    prism("neck", [(-.08, .9), (.08, .9), (.065, 1.95), (-.065, 1.95)], .13, wood2, (0, -.14, 0), bev=.03)
    prism("tail", [(-.05, -1.05), (.05, -1.05), (.13, -.5), (-.13, -.5)], .06, blk, (0, -.21, 0), bev=.02)
    box("bridge", (0, -.21, -.3), (.34, .05, .16), thorn, bev=.02)
    # scroll
    tube("scroll", [(0, -.14, 1.92), (0, -.12, 2.18), (0, -.02, 2.4), (0, -.14, 2.52), (0, -.27, 2.42), (0, -.2, 2.33)], [.08, .08, .085, .075, .06, .04], wood, 12)
    for i, z in enumerate((2.02, 2.1, 2.18, 2.26)):
        s = 1 if i % 2 else -1
        cyl("peg", (s * .14, -.12, z), .022, .22, blk, axis="x", seg=8)
        ico("pegb", (s * .27, -.12, z), .055, blk, (.5, 1, 1), 1)
    strings(.13, -.3, 1.98, -.3, -.29, gl, 4, .008, .09)
    # thorny vine climbing the body and neck
    vp = [(.5, -.2, -1.0), (.2, -.27, -.88), (-.35, -.24, -.7), (-.66, -.06, -.4), (-.5, .12, -.05), (-.42, -.1, .2), (-.12, -.33, .5), (.3, -.24, .78), (.38, .02, .98),
          (.1, .12, 1.12), (-.14, -.1, 1.24), (0, -.34, 1.38), (.16, -.12, 1.52), (0, .06, 1.66), (-.14, -.14, 1.78), (0, -.32, 1.92), (.2, -.2, 2.14), (.34, -.12, 2.42), (.2, -.1, 2.74)]
    tube("vine", vp, [.055, .055, .05, .045, .012], vine, 8, 6)
    P = cr(vp, 6)
    for i in range(3, len(P) - 3, 4):
        t = (P[i + 1] - P[i - 1]).normalized()
        n = t.cross(Vector((0, 1, 0)) if i % 8 < 4 else Vector((1, 0, .3))).normalized() * (1 if i % 3 else -1)
        e = n.to_track_quat("Z", "Y").to_euler()
        crystal("th", P[i], .035, .16, thorn, [math.degrees(a) for a in e], 5, .95)
    for (x, y, z), q in (((.42, -.3, -.86), 40), ((-.66, -.24, -.42), 80), ((-.22, -.34, .52), 10), ((.36, -.22, .92), 60)):
        prism("leaf", [(0, 0), (.1, .1), (0, .3), (-.1, .1)], .025, vine, (x, y, z), (20, q, 0), bev=.008, seg=1)
        prism("leaf", [(0, 0), (.09, .1), (0, .26), (-.09, .1)], .025, vine, (x, y, z), (20, q + 130, 0), bev=.008, seg=1)
    rose((.46, -.3, -.98), .34, petal, petal2, (72, 0, 14))
    rose((-.62, -.22, -.36), .24, petal, petal2, (80, 0, -30))
    rose((.36, -.26, .86), .2, petal, petal2, (76, 0, 30))
    rose((.2, -.2, 2.72), .24, petal, petal2, (60, 0, 0))
    # bow = thorn branch
    g = group("bow", (1.18, -.1, .1), (0, 9, 0))
    with under(g):
        tube("stick", [(0, 0, -1.55), (.05, 0, -.6), (.06, 0, .5), (0, 0, 1.5)], [.045, .035, .03, .03], thorn, 8)
        link("hair", (-.13, 0, -1.4), (-.11, 0, 1.42), .02, gl)
        box("frog", (-.05, 0, -1.4), (.18, .09, .2), blk, bev=.02)
        prism("tip", [(.02, 1.36), (.02, 1.6), (-.16, 1.4)], .06, blk, bev=.015)
        for i in range(7):
            crystal("th", (.05, 0, -1.0 + i * .36), .03, .15, thorn, (0, 60 if i % 2 else 110, 0), 5, .95)


def feather(L, w, mat, loc, rot, mat2=None):
    pts = [(0, 0), (w * .55, L * .22), (w * .6, L * .6), (w * .3, L * .9), (0, L), (-w * .3, L * .84), (-w * .42, L * .5), (-w * .3, L * .18)]
    o = prism("feather", pts, .045, mat, loc, rot, bev=.018, seg=1)
    if mat2:
        g = group("q", loc, rot)
        with under(g):
            link("quill", (0, -.03, .02), (0, -.03, L * .86), .012, mat2, 5)
    return o


def wing(side, mats, gold, scale=1., n=9, a0=8, a1=118, L0=1.5):
    """Wing in the XZ plane, root at the current origin."""
    for layer, (k, ln, col, y) in enumerate(((n, 1., mats[0], .05), (n - 2, .68, mats[1], 0), (n - 4, .42, mats[2], -.05))):
        for i in range(k):
            t = i / (k - 1)
            a = a0 + (a1 - a0) * t
            L = L0 * ln * (1 - .5 * t) * scale
            bx, bz = side * (.12 + .55 * (1 - t) * .9) * scale, (.32 * (1 - t) + .04) * scale
            feather(L, .3 * scale, col, (bx, y, bz), (0, side * a, 0), gold if layer == 0 else None)
    tube("arm", [(0, -.05, -.02), (side * .35 * scale, -.07, .2 * scale), (side * .72 * scale, -.06, .42 * scale)], [.1 * scale, .09 * scale, .05 * scale], gold, 10)


def halcyon():
    pearl = M("hc_p", "#F7F1E6", .22, .05, coat=1.)
    pearl2 = M("hc_p2", "#E3D5BE", .3, .05, coat=.6)
    white = M("hc_w", "#FFFFFF", .45)
    cream = M("hc_c", "#F6E7CB", .45)
    blush = M("hc_b", "#EBCF9C", .45)
    gold = M("hc_g", "#E9B649", .18, 1.)
    gl = M("hc_gl", "#FFF1C9", e=1., boost=5)
    o = violin_outline()
    prism("body", o, .3, pearl, bev=.06)
    prism("ribs", [(x * 1.035, z * 1.025) for x, z in o], .1, gold, bev=.02)
    fhole(gl, -.155)
    prism("board", [(-.09, -.12), (.09, -.12), (.07, 1.95), (-.07, 1.95)], .07, gold, (0, -.24, 0), bev=.02)
    prism("neck", [(-.08, .9), (.08, .9), (.065, 1.95), (-.065, 1.95)], .13, pearl2, (0, -.14, 0), bev=.03)
    prism("tail", [(-.05, -1.05), (.05, -1.05), (.13, -.5), (-.13, -.5)], .06, gold, (0, -.21, 0), bev=.02)
    box("bridge", (0, -.21, -.3), (.34, .05, .16), gold, bev=.02)
    tube("scroll", [(0, -.14, 1.92), (0, -.12, 2.18), (0, -.02, 2.4), (0, -.14, 2.52), (0, -.27, 2.42), (0, -.2, 2.33)], [.08, .08, .085, .075, .06, .04], gold, 12)
    for i, z in enumerate((2.02, 2.1, 2.18, 2.26)):
        s = 1 if i % 2 else -1
        cyl("peg", (s * .14, -.12, z), .022, .22, gold, axis="x", seg=8)
        ico("pegb", (s * .27, -.12, z), .055, pearl, (.5, 1, 1), 1)
    strings(.13, -.3, 1.98, -.3, -.29, gl, 4, .009, .09)
    star("em", (0, -.17, -.86), .1, gl, 8, .4, .03)
    for s in (-1, 1):
        g = group("wing", (s * .4, .12, .5), (0, 0, s * -10))
        with under(g):
            wing(s, (white, cream, blush), gold)
        g = group("winglet", (s * .56, .12, -.62), (0, 0, s * -10), .55)
        with under(g):
            wing(s, (white, cream, blush), gold, n=6, a0=60, a1=150)
    # bow = a long quill
    g = group("bow", (0, -.42, -.42), (0, 74, 0))
    with under(g):
        tube("stick", [(0, 0, -1.6), (.05, 0, -.6), (.06, 0, .5), (0, 0, 1.6)], [.04, .032, .028, .024], gold, 8)
        link("hair", (-.12, 0, -1.45), (-.1, 0, 1.5), .018, gl)
        box("frog", (-.05, 0, -1.42), (.16, .08, .18), pearl, bev=.02)
        prism("tip", [(.02, 1.44), (.02, 1.68), (-.15, 1.48)], .06, gold, bev=.015)


# ------------------------------------------------------------------ microphones
def sirencall():
    teal = M("sc_t", "#1F8E92", .25, .2, coat=.8)
    pearl = M("sc_p", "#F3EDE4", .18, .05, coat=1.)
    coral = M("sc_c", "#F08A6B", .5)
    coral2 = M("sc_c2", "#F6B79A", .5)
    gold = M("sc_g", "#E5B255", .2, 1.)
    gl = M("sc_gl", "#4FF0E6", e=1., boost=5)
    core = M("sc_co", "#E6FFFC", e=1., boost=5)
    # open scallop shell facing the audience, the pearl inside is the capsule
    g = group("head", (0, 0, 1.5), (0, 0, 0))
    with under(g):
        for y, z, tilt, sc, m in ((.16, -.36, -8, 1.12, pearl), (-.02, -.34, 78, .66, coral2)):
            fg = group("fan", (0, y, z), (tilt, 0, 0), sc)
            with under(fg):
                n = 9
                for i in range(n):
                    a = -78 + 156 * i / (n - 1)
                    L = 1.16 - .24 * abs(i - (n - 1) / 2) / ((n - 1) / 2)
                    prism("rib", [(-.03, 0), (.03, 0), (.165, L * .86), (.09, L), (-.09, L), (-.165, L * .86)], .13, m if i % 2 == 0 else (coral if m is coral2 else coral2), (0, 0, 0), (0, a, 0), bev=.045, seg=2)
                    if m is pearl:
                        prism("ribg", [(-.012, .5), (.012, .5), (.03, L * .84), (-.03, L * .84)], .02, gl, (0, -.075, 0), (0, a, 0), bev=0)
        cyl("hinge", (0, .06, -.36), .12, .5, gold, axis="x", seg=12)
        ball("pearl", (0, -.24, .02), .36, core)
        for q in (0, 60, 120):
            ring("cage", (0, -.24, .02), .385, .022, gold, (90, 0, q), 36)
        for z in (-.18, .0, .18):
            ring("cage", (0, -.24, .02 + z), math.sqrt(.385 ** 2 - z * z), .02, gold, seg=36)
    # stand: a twisted sea stem with coral
    lathe("collar", [(.05, 0), (.16, .05), (.2, .16), (.12, .28), (.05, .3)], gold, (0, 0, .92), seg=16)
    link("rod", (0, 0, -1.9), (0, 0, .95), .055, gold, 12)
    for k in range(2):
        tube("wrap", [(math.cos(t * 1.15 + k * math.pi) * (.12 + .012 * t), math.sin(t * 1.15 + k * math.pi) * (.12 + .012 * t), .9 - t * .235) for t in range(12)], [.03, .06, .08], teal if k == 0 else gl, 8, 6)
    # wave base
    lathe("base", [(0, .1), (.3, .12), (.62, .06), (.82, -.04), (.86, -.14), (0, -.14)], teal, (0, 0, -1.9), seg=28)
    for i in range(9):
        a = 360 / 9 * i
        g = group("wv", (math.cos(rad(a)) * .72, math.sin(rad(a)) * .72, -1.92), (0, 0, a))
        with under(g):
            tube("curl", [(0, -.28, 0), (.04, -.1, .14), (.02, .1, .27), (-.12, .2, .3), (-.17, .12, .2)], [.05, .09, .08, .05, .01], teal if i % 3 else pearl, 8)
    for x, y, h, q in ((-.34, -.2, .62, -14), (.36, -.18, .5, 18), (.12, .32, .55, 6)):
        g = group("coral", (x, y, -1.86), (0, q, 0))
        with under(g):
            tube("b", [(0, 0, 0), (.02, 0, h * .5), (-.02, 0, h)], [.055, .04, .028], coral, 7)
            tube("b", [(.01, 0, h * .4), (.16, 0, h * .62), (.18, 0, h * .9)], [.04, .03, .022], coral, 7)
            tube("b", [(0, 0, h * .55), (-.13, .02, h * .72), (-.16, .02, h * .98)], [.036, .028, .02], coral, 7)


def eclipse():
    ob = M("ec_ob", "#211D22", .14, .3, coat=1.)
    ob2 = M("ec_ob2", "#3B343A", .3, .6)
    sil = M("ec_si", "#C9C3C6", .2, 1.)
    gl = M("ec_gl", "#FF3B4E", e=1., boost=7)
    core = M("ec_co", "#FFD9C8", e=1., boost=6)
    # black sun head
    ico("head", (0, 0, 1.25), .68, ob, sub=2, smooth=0)
    ico("headin", (0, 0, 1.25), .655, gl, sub=2, smooth=0, rot=(20, 14, 33))
    ring("corona", (0, 0, 1.25), .8, .05, core, (78, 0, 0), 56)
    ring("corona2", (0, 0, 1.25), .91, .03, gl, (78, 0, 0), 56)
    r = R(3)
    for i in range(20):
        a = 360 / 20 * i
        L = .22 + .34 * (i % 2) + .1 * r.random()
        g = group("ray", (0, 0, 1.25), (-12, 0, 0))
        with under(g):
            prism("sp", [(-.06, .93), (.06, .93), (0, .93 + L)], .05, gl if i % 2 else ob2, (0, 0, 0), (0, a, 0), bev=0)
    # collar and handle of twisted blades
    lathe("collar", [(.2, 0), (.42, .16), (.46, .26), (.4, .36), (.2, .4)], sil, (0, 0, .42), seg=20)
    ring("cg", (0, 0, .69), .44, .03, gl, seg=32)
    lathe("handle", [(.1, 0), (.17, .2), (.2, 1.0), (.27, 1.95), (.3, 2.2)], ob2, (0, 0, -1.72), seg=12)
    for k in range(4):
        tube("blade", [(math.cos(rad(k * 90 + t * 26)) * (.2 + .012 * t), math.sin(rad(k * 90 + t * 26)) * (.2 + .012 * t), -1.6 + t * .235) for t in range(10)], [.02, .07, .075, .05], ob if k % 2 else gl, 6, 5, flat=.7)
    crystal("tip", (0, 0, -1.66), .16, .52, ob, (180, 0, 0), 6, .75)
    ring("tipr", (0, 0, -1.66), .19, .04, sil, seg=24)


# pose used on the item card: (rot, loc)
CARD = {
    "forgefire": ((0, 16, -14), (0, 0, -.62)), "stormsplit": ((0, -15, 12), (0, 0, -.55)),
    "frostkeys": ((34, -8, -16), (0, 0, -.1)), "prismatica": ((0, -20, 10), (.15, 0, 0)),
    "stonequake": ((0, 0, 14), (0, 0, -.2)), "ringfall": ((0, 0, -12), (0, 0, -.3)),
    "goldenhour": ((0, 8, -14), (.1, 0, -.2)), "jadeserpent": ((0, 6, -16), (.05, 0, -.25)),
    "thornrose": ((0, 12, -14), (-.2, 0, -.7)), "halcyon": ((0, -8, 10), (0, 0, -.55)),
    "sirencall": ((0, 6, -18), (0, 0, 0)), "eclipse": ((0, 24, 0), (-.1, 0, -.1)),
}


def build(key, loc=(0, 0, 0), rot=(0, 0, 0), scale=1.):
    g = group("ITEM_" + key, loc, rot, scale)
    with under(g):
        globals()[key]()
    return g
