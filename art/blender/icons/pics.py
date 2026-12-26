"""The colour icons of the game (Figma, page "Ikon Game"): chunky objects from the studio world, front to -Y, roughly 3.4
units tall. to_parts.py turns them into plain Roblox parts."""
from lib import *
import boxes

V = Vector
LET = {
    "O": [[(.25, 1), (.75, 1), (1, .75), (1, .25), (.75, 0), (.25, 0), (0, .25), (0, .75), (.25, 1)]],
    "N": [[(0, 0), (0, 1), (1, 0), (1, 1)]],
}


def mm():
    k = dict(coat=.5)
    return type("P", (), dict(
        ink=M("ink", "#35343A", .4, **k), black=M("black", "#232226", .35, **k), cream=M("cream", "#FFF6E4", .5, **k), sand=M("sand", "#E6CFA0", .6),
        gold=M("gold", "#FFAF2E", .3, .25, **k), goldd=M("goldd", "#C9761A", .4, .2, **k), goldl=M("goldl", "#FFD477", .3, .15, **k),
        teal=M("teal", "#24A199", .4, **k), teald=M("teald", "#146B68", .45, **k), teall=M("teall", "#74DCD0", .4, **k),
        tom=M("tom", "#EF5A3C", .4, **k), tomd=M("tomd", "#B23420", .45, **k), toml=M("toml", "#FF8A6B", .4, **k),
        wood=M("wood", "#C98546", .5, **k), woodd=M("woodd", "#7C4A26", .55, **k), grey=M("grey", "#B9BBC2", .3, .5), skin=M("skin", "#C98A5C", .55),
        glow=M("glow", "#FFE08A", e=1., boost=2), red=M("red", "#FF4B3A", e=1., boost=2), white=M("white", "#FFFFFF", e=1., boost=1.5), green=M("green", "#8EDB6E", e=1., boost=1.5)))


def pick(m, rim, loc=(0, 0, 0), s=1.7, rot=(0, 0, 0), note=None, th=.5):
    g = group("pick", loc, rot)
    with under(g):
        P = boxes.pick_shape(s)
        prism("p", P, th, rim, bev=.1, seg=3)
        prism("p2", [(x * .82, .03 * s + z * .82) for x, z in P], th + .12, m, bev=.06, seg=2)
        if note:
            y = -th / 2 - .1
            ico("h", (-.32 * s / 1.7, y, -.22 * s / 1.7), .34 * s / 1.7, note, (1.2, .5, .9), 3, (0, -18, 0), smooth=60)
            box("st", (.0, y, .32 * s / 1.7), (.17 * s / 1.7, .16, 1.2 * s / 1.7), note, bev=.03)
            prism("fl", [(0, 0), (.62, -.32), (.66, -.72), (0, -.42)], .16, note, (.03 * s / 1.7, y, .9 * s / 1.7), bev=.03)
    return g


def star5(loc, R, mat, d=.3, inner=.5, rot=(0, 0, 0), bev=.05):
    pts = []
    for i in range(10):
        q = R if i % 2 == 0 else R * inner
        a = math.pi * i / 5 + math.pi / 2
        pts.append((q * math.cos(a), q * math.sin(a)))
    o = prism("star", pts, d, mat, loc, rot, bev=bev, seg=2)
    return o


def cash(p): pick(p.gold, p.goldd, s=1.75, note=p.woodd)


def reputation(p):
    cyl("disc", (0, 0, 0), 1.62, .3, p.ink, axis="y", seg=56, bev=.06)
    for r in (1.45, 1.2):
        ring("gr", (0, -.16, 0), r, .035, p.grey, (90, 0, 0), 56)
    star5((0, -.25, -.04), 1.3, p.gold, .42, .52)


def home(p):
    box("walls", (0, 0, -.55), (2.7, 1.9, 1.9), p.cream, bev=.08)
    prism("roof", [(-1.85, 0), (1.85, 0), (1.5, .45), (.0, 1.55), (-1.5, .45)], 2.3, p.teal, (0, 0, .35), bev=.09, seg=2)
    box("chim", (.95, .2, 1.45), (.42, .5, .9), p.tom, bev=.05)
    cyl("spk", (-.5, -.98, -.45), .62, .16, p.ink, axis="y", seg=32)
    cyl("spk2", (-.5, -1.06, -.45), .42, .12, p.gold, axis="y", seg=28)
    cyl("spk3", (-.5, -1.12, -.45), .16, .12, p.ink, axis="y", seg=20)
    box("door", (.75, -.97, -.85), (.72, .14, 1.28), p.tom, bev=.05)
    cyl("knob", (.52, -1.07, -.85), .07, .1, p.goldl, axis="y", seg=10)


def build(p):
    prof = [(1.52, 0), (1.5, .35), (1.32, .85), (.98, 1.25), (.5, 1.48), (0, 1.54)]
    lathe("dome", prof, p.gold, (0, 0, -.35), seg=40)
    lathe("brim", [(0, -.02), (1.72, -.02), (1.8, .06), (1.72, .16), (1.5, .2), (0, .2)], p.gold, (0, -.16, -.42), seg=40)
    tube("ridge", [(0, -1.5, -.05), (0, -1.18, .72), (0, -.55, 1.17), (0, .2, 1.24), (0, .9, .95)], .2, p.goldl, 10)
    for s in (-1, 1):
        cyl("cup", (s * 1.62, -.1, -.35), .62, .42, p.teal, axis="x", seg=28, bev=.1)
        cyl("cup2", (s * 1.84, -.1, -.35), .36, .1, p.teall, axis="x", seg=24)
    tube("band", [(-1.62, -.1, 0), (-1.55, -.1, .95), (-.95, -.1, 1.62), (0, -.1, 1.85), (.95, -.1, 1.62), (1.55, -.1, .95), (1.62, -.1, 0)], .14, p.teald, 10)


def quest(p):
    box("board", (0, .08, -.1), (2.5, .22, 3.3), p.wood, bev=.1, seg=3)
    box("paper", (0, -.08, -.22), (2.12, .12, 2.75), p.cream, bev=.04)
    box("clip", (0, -.16, 1.45), (1.2, .34, .5), p.tom, bev=.1)
    for i, z in enumerate((.72, -.12, -.96)):
        box("ln", (.38, -.17, z), (1.05, .06, .2), p.sand if i < 2 else p.sand, bev=.02)
        if i < 2:
            tube("chk", [(-.88, -.2, z + .02), (-.66, -.2, z - .22), (-.26, -.2, z + .3)], .11, p.teal, 8, curve=False)
        else:
            cyl("dott", (-.58, -.18, z), .2, .1, p.tom, axis="y", seg=20)


def shop(p):
    prism("bag", [(-1.35, -1.6), (1.35, -1.6), (1.15, .75), (-1.15, .75)], 1.3, p.tom, bev=.1, seg=3)
    prism("fold", [(-1.36, -1.6), (1.36, -1.6), (1.32, -1.15), (-1.32, -1.15)], 1.36, p.tomd, bev=.08)
    for y in (-.42, .42):
        tube("h", [(-.62, y, .6), (-.6, y, 1.3), (0, y, 1.72), (.6, y, 1.3), (.62, y, .6)], .12, p.tomd, 10)
    y = -.72
    ico("n1", (-.42, y, -.62), .32, p.cream, (1.15, .45, .85), 3, (0, -18, 0), smooth=60)
    ico("n2", (.45, y, -.42), .32, p.cream, (1.15, .45, .85), 3, (0, -18, 0), smooth=60)
    box("s1", (-.13, y, -.1), (.15, .14, 1.1), p.cream, bev=.03)
    box("s2", (.74, y, .1), (.15, .14, 1.1), p.cream, bev=.03)
    box("bm", (.3, y, .54), (1.02, .14, .3), p.cream, (0, -13, 0), bev=.03)


def admin(p):
    tube("strap", [(-.35, .05, .85), (-1.0, .1, 1.5), (-.55, .15, 2.1), (.55, .15, 2.1), (1.0, .1, 1.5), (.35, .05, .85)], .16, p.teal, 8, flat=.5)
    box("clip", (0, -.02, .86), (.5, .2, .36), p.grey, bev=.06)
    box("card", (0, 0, -.65), (2.25, .26, 2.75), p.ink, bev=.12, seg=3)
    box("head", (0, -.1, .3), (2.27, .14, .62), p.gold, bev=.05)
    box("slot", (0, -.19, .42), (.7, .04, .14), p.black, bev=.02)
    star5((0, -.2, -.85), .82, p.gold, .22, .5)


def suggest(p):
    M("bulbg", "#FFC43A", .15, coat=1.)
    lathe("bulb", [(.5, -.55), (.62, -.25), (1.0, .2), (1.22, .75), (1.12, 1.3), (.75, 1.7), (.3, 1.88), (0, 1.9)], MATS["bulbg"], seg=36)
    tube("fil", [(-.42, -.95, .55), (-.2, -1.18, 1.0), (0, -1.22, .6), (.2, -1.18, 1.0), (.42, -.95, .55)], .08, p.white, 8, curve=False)
    for i, z in enumerate((-.62, -.86, -1.1)):
        cyl("scr", (0, 0, z), .52 - .03 * i, .2, p.grey, seg=28, bev=.05)
    lathe("jack", [(.26, -1.2), (.26, -1.62), (.18, -1.66), (.24, -1.74), (.22, -1.9), (0, -2.02)], p.gold, seg=20)
    for a in (-62, -31, 31, 62):
        g = group("r", (0, 0, .85), (0, a, 0))
        with under(g):
            box("ray", (0, 0, 1.75), (.22, .22, .55), p.goldl, bev=.08)


def wire(p):
    g = group("g", rot=(0, 45, 0))
    with under(g):
        cyl("sl", (0, 0, -.25), .56, 1.5, p.tom, seg=28, bev=.12)
        for z in (-.6, -.3, 0):
            ring("rb", (0, 0, z), .56, .07, p.tomd, seg=28)
        cyl("col", (0, 0, .62), .42, .3, p.goldd, seg=24, bev=.05)
        cyl("sh", (0, 0, 1.2), .29, .95, p.goldl, seg=22)
        cyl("rg", (0, 0, 1.68), .3, .1, p.ink, seg=22, bev=0)
        lathe("tip", [(.29, 0), (.29, .2), (.19, .3), (.3, .5), (.2, .74), (0, .82)], p.gold, (0, 0, 1.73), seg=22)
        lathe("bt", [(.3, 0), (.42, .5)], p.tomd, (0, 0, -1.4), seg=22)
    tube("cb", [(-.85, 0, -.85), (-1.35, 0, -1.4), (-1.0, 0, -2.0), (-.1, 0, -1.75), (.35, 0, -1.2), (1.0, 0, -1.25), (1.4, 0, -1.8)], .24, p.teal, 12, 8)


def shoe(p, body, sole, lace):
    o = [(-1.6, -.55), (1.75, -.55), (1.85, -.2), (1.5, .12), (.85, .28), (.32, .75), (.0, 1.25), (-.5, 1.12), (-.95, 1.2), (-1.5, 1.45), (-1.66, .5)]
    prism("up", o, 1.15, body, bev=.2, seg=4)
    prism("so", [(-1.75, -.95), (1.75, -.95), (2.0, -.72), (1.95, -.45), (-1.75, -.45), (-1.85, -.7)], 1.35, sole, bev=.1, seg=3)
    prism("toe", [(1.15, -.5), (1.95, -.5), (1.88, -.12), (1.45, .14), (1.15, .2)], 1.2, p.cream, bev=.12, seg=3)
    for i in range(3):
        x, z = .22 + i * .34, .86 - i * .24
        box("lc", (x, -.58, z), (.5, .16, .15), lace, (0, 38, 0), bev=.04)
    star5((-.75, -.6, .32), .42, lace, .14)


def walk(p):
    o = [(-1.55, -.6), (1.7, -.6), (1.86, -.25), (1.6, .05), (1.05, .22), (.62, .5), (.2, 1.05), (-.18, 1.42), (-.5, 1.3), (-.95, 1.22), (-1.35, 1.38), (-1.62, 1.5), (-1.66, .4)]
    prism("up", o, 1.2, p.tom, bev=.18, seg=4)
    prism("so", [(-1.75, -1.05), (1.8, -1.05), (2.05, -.8), (2.0, -.5), (-1.75, -.5), (-1.86, -.75)], 1.42, p.cream, bev=.12, seg=3)
    box("ln", (.1, -.72, -.78), (3.6, .06, .12), p.teal, bev=.02)
    prism("toe", [(1.12, -.52), (1.98, -.52), (1.9, -.2), (1.6, .06), (1.12, .2)], 1.28, p.cream, bev=.12, seg=3)
    prism("heel", [(-1.72, -.52), (-1.1, -.52), (-1.2, .4), (-1.7, .5)], 1.27, p.tomd, bev=.08, seg=2)
    for x, z in ((.12, .82), (.44, .44), (.76, .12)):
        box("lc", (x, -.62, z), (.62, .12, .17), p.cream, (0, -38, 0), bev=.05)
    star5((-.52, -.62, .3), .46, p.gold, .14)


def clients(p):
    prism("body", [(-1.65, -1.75), (1.65, -1.75), (1.55, -.75), (1.05, -.4), (-1.05, -.4), (-1.55, -.75)], 1.2, p.teal, bev=.14, seg=3)
    box("head", (0, -.05, .55), (1.75, 1.6, 1.65), p.skin, bev=.3, seg=4)
    box("hair", (0, .12, 1.32), (1.9, 1.62, .62), p.woodd, bev=.22, seg=3)
    box("fr", (-.3, -.72, 1.12), (1.15, .3, .36), p.woodd, (0, -8, 0), bev=.12, seg=3)
    for s in (-1, 1):
        box("eye", (s * .36, -.86, .55), (.2, .06, .32), p.black, bev=.03)
        cyl("cup", (s * 1.02, -.05, .5), .52, .42, p.gold, axis="x", seg=26, bev=.1)
    tube("sm", [(-.3, -.88, .14), (0, -.9, .05), (.3, -.88, .14)], .05, p.black, 6)
    tube("bd", [(-1.05, -.05, .8), (-.95, -.05, 1.62), (0, -.05, 2.0), (.95, -.05, 1.62), (1.05, -.05, .8)], .14, p.ink, 10)


def store(p):
    box("wall", (0, .15, -.45), (3.3, 1.5, 2.3), p.woodd, bev=.06)
    box("base", (0, .1, -1.62), (3.6, 1.9, .22), p.ink, bev=.06)
    box("sgn", (0, -.35, 1.12), (3.0, .5, .95), p.ink, bev=.1)
    pick(p.gold, p.goldd, (0, -.7, 1.18), .42, th=.16)
    for s in (-1, 1):
        box("bar", (s * .95, -.63, 1.12), (.7, .08, .18), p.cream, bev=.03)
    n = 7
    for i in range(n):
        x = -1.62 + 3.24 * (i + .5) / n
        prism("aw", [(-.24, 0), (.24, 0), (.24, -.3), (.12, -.44), (-.12, -.44), (-.24, -.3)], .14, p.tom if i % 2 == 0 else p.cream, (x, -1.2, .24), bev=.02)
        box("aw2", (x, -.88, .42), (.475, .85, .12), p.tom if i % 2 == 0 else p.cream, (28, 0, 0), bev=.02)
    box("win", (-.72, -.64, -.75), (1.35, .12, 1.15), p.glow, bev=.04)
    box("dr", (.85, -.64, -.85), (.85, .12, 1.4), p.teal, bev=.04)
    box("gn", (-.72, -.74, -.55), (.12, .08, .75), p.woodd, bev=.02)
    ico("gb", (-.72, -.74, -1.02), .28, p.tom, (1, .4, 1), 2, smooth=60)


def gear(p):
    box("cs", (0, 0, -.85), (3.1, 1.7, 1.7), p.ink, bev=.06)
    for x in (-1, 1):
        for z in (-1.7, 0):
            for y in (-1, 1):
                ball("c", (x * 1.55, y * .85, z), .24, p.gold, seg=14)
    for z in (-1.7, 0):
        box("e", (0, -.88, z), (3.0, .14, .16), p.grey, bev=.03)
    for x in (-1, 1):
        box("e", (x * 1.55, -.88, -.85), (.16, .14, 1.6), p.grey, bev=.03)
    pick(p.gold, p.goldd, (0, -.95, -.82), .55, th=.16)
    # what sticks out: a guitar neck, a mic and a cymbal
    g = group("n", (-.75, .1, 0), (0, -14, 0))
    with under(g):
        box("nk", (0, 0, .7), (.36, .26, 1.6), p.wood, bev=.05)
        prism("hd", [(-.28, 0), (.28, 0), (.38, .75), (.0, .92), (-.36, .7)], .26, p.tom, (0, 0, 1.42), bev=.07)
    g = group("m", (.75, .05, 0), (0, 16, 0))
    with under(g):
        lathe("ms", [(.2, 0), (.3, .95)], p.teal, seg=20)
        ball("mb", (0, 0, 1.32), .52, p.grey, seg=22)
        ring("mr", (0, 0, 1.02), .42, .1, p.ink, seg=26)


def brand(p):
    box("b1", (0, 0, -1.6), (2.0, 1.4, .5), p.ink, bev=.08)
    box("pl", (0, -.72, -1.6), (1.1, .06, .26), p.goldl, bev=.02)
    lathe("cup", [(.55, -1.35), (.5, -1.2), (.2, -1.0), (.17, -.55), (.55, -.3), (1.05, .15), (1.28, .8), (1.32, 1.35), (1.15, 1.35), (1.05, .9), (0, .6)], p.gold, seg=40)
    for s in (-1, 1):
        tube("h", [(s * 1.2, 0, 1.1), (s * 1.85, 0, 1.12), (s * 1.8, 0, .4), (s * 1.0, 0, .0)], .15, p.goldd, 10)
    star5((0, -1.22, .66), .56, p.cream, .2, .5, rot=(8, 0, 0))


def city(p):
    prism("fr", [(-1.35, -1.2), (1.35, -1.2), (1.45, .6), (1.15, 1.45), (.6, 1.72), (-.6, 1.72), (-1.15, 1.45), (-1.45, .6)], 2.0, p.teal, bev=.16, seg=3)
    prism("wn", [(-1.02, .1), (1.02, .1), (.92, .95), (.6, 1.16), (-.6, 1.16), (-.92, .95)], .14, p.ink, (0, -1.0, 0), bev=.05)
    prism("wl", [(-.82, .22), (.1, .22), (-.25, 1.02), (-.55, 1.02), (-.76, .86)], .1, p.teall, (0, -1.08, 0), bev=.02)
    box("st", (0, -1.02, -.22), (2.7, .12, .3), p.gold, bev=.04)
    for s in (-1, 1):
        cyl("hl", (s * .85, -1.04, -.72), .27, .16, p.glow, axis="y", seg=20)
        cyl("hr", (s * .85, -1.02, -.72), .36, .1, p.cream, axis="y", seg=22)
    box("bp", (0, -1.0, -1.28), (2.3, .5, .36), p.tom, bev=.1)
    for s in (-1, 1):
        link("rl", (s * .8, -1.0, -1.72), (s * 1.35, -2.0, -1.95), .1, p.grey)
    for y, w in ((-1.2, 2.3), (-1.7, 2.9)):
        box("sl", (0, y, -1.86 - (.06 if y < -1.3 else 0)), (w, .24, .14), p.woodd, bev=.03)


def cases(p):
    M("b_shell", "#C0692E", .4, 0, noise=.05, nscale=9, coat=.4)
    M("b_dark", "#35343A", .5)
    boxes.build("guitar", False)


def stage(p):
    prism("fl", [(-1.9, 0), (1.9, 0), (1.9, .45), (-1.9, .45)], 1.7, p.woodd, (0, -.1, -1.75), bev=.08)
    box("trim", (0, -.96, -1.42), (3.8, .12, .14), p.gold, bev=.03)
    for i in range(6):
        ball("lt", (-1.5 + i * .6, -1.02, -1.62), .1, p.glow, seg=10)
    for i in range(12):  # the folds of the curtain
        cyl("cur", (-1.65 + .3 * i, .62 + .05 * (-1) ** i, .1), .17, 2.8, p.tomd)
    for s in (-1, 1):
        for k in range(3):
            tube("dr", [(s * (1.75 - k * .32), .1 - .08 * k, 1.4), (s * (1.78 - .2 * k), .05 - .06 * k, .3), (s * (1.8 - .06 * k), 0 - .03 * k, -.4), (s * (1.78 - .14 * k), .05 - .05 * k, -1.3)], [.25, .24, .13, .25], p.tom, 8)
        ring("ti", (s * 1.74, -.02, -.4), .24, .08, p.gold, seg=18)
    box("vl", (0, -.1, 1.55), (3.9, .7, .5), p.tom, bev=.12, seg=3)
    box("vl2", (0, -.46, 1.36), (3.8, .08, .12), p.gold, bev=.03)
    star5((0, -.5, .1), .82, p.gold, .3, .5)


def ticket(p, face, dark, loc, rot):
    g = group("t", loc, rot)
    with under(g):
        o = [(-1.6, -.8), (1.6, -.8), (1.6, -.28), (1.38, -.1), (1.38, .1), (1.6, .28), (1.6, .8), (-1.6, .8), (-1.6, .28), (-1.38, .1), (-1.38, -.1), (-1.6, -.28)]
        prism("tk", o, .22, face, bev=.05)
        for i in range(4):
            box("ds", (.72, -.13, -.55 + i * .37), (.1, .04, .2), dark, bev=.01)
        star5((-.35, -.15, 0), .52, dark, .1, .5, bev=.02)


def passes(p):
    ticket(p, p.teal, p.cream, (.12, .3, .62), (0, -28, 0))
    ticket(p, p.gold, p.tomd, (-.05, -.1, -.45), (0, -10, 0))


def boosts(p):
    cyl("pl", (0, .1, 0), 1.3, .3, p.ink, axis="y", seg=48)
    lathe("kn", [(1.02, 0), (1.0, .4), (.82, .72), (.7, .78), (0, .78)], p.tom, rot=(90, 0, 0), seg=14, smooth=0)
    g = group("pt", (0, -.8, 0), (0, 48, 0))
    with under(g):
        box("ptr", (0, 0, .5), (.24, .14, .8), p.cream, bev=.05)
    n = 9
    for i in range(n):
        a = rad(215 - 250 * i / (n - 1))
        ball("led", (math.cos(a) * 1.72, -.05, math.sin(a) * 1.72), .25, p.green if i < 4 else (p.glow if i < 7 else p.red), seg=16)


def double(p):
    pick(p.gold, p.goldd, (.62, .5, .12), 1.45, (0, 24, 0))
    pick(p.gold, p.goldd, (-.42, -.2, -.08), 1.5, (0, -8, 0), p.woodd)


def autopatch(p):
    box("hd", (0, 0, .1), (2.6, 1.8, 2.1), p.teal, bev=.35, seg=4)
    box("fc", (0, -.88, .12), (2.05, .16, 1.35), p.ink, bev=.16, seg=3)
    for s in (-1, 1):
        cyl("ey", (s * .5, -.99, .3), .3, .1, p.glow, axis="y", seg=24)
        cyl("ear", (s * 1.42, 0, .1), .42, .34, p.gold, axis="x", seg=24, bev=.08)
    for i in range(4):
        box("mt", (-.36 + i * .24, -.99, -.28), (.14, .06, .22), p.cream, bev=.02)
    cyl("as", (0, 0, 1.36), .3, .42, p.tom, seg=22, bev=.06)
    cyl("ash", (0, 0, 1.75), .16, .5, p.goldl, seg=18)
    lathe("at", [(.16, 0), (.1, .08), (.18, .22), (0, .42)], p.gold, (0, 0, 2.0), seg=18)
    tube("cb", [(0, 0, -.95), (.1, 0, -1.45), (.8, 0, -1.55), (1.5, 0, -1.3)], .2, p.tomd, 10)


def sofa(p):
    box("bk", (0, .45, .3), (3.1, .7, 1.9), p.tom, bev=.25, seg=4)
    for s in (-1, 1):
        box("cu", (s * .62, -.35, -.35), (1.2, 1.4, .55), p.toml, bev=.16, seg=3)
        box("cb", (s * .62, .12, .35), (1.2, .45, 1.05), p.toml, (-8, 0, 0), bev=.18, seg=3)
        box("ar", (s * 1.6, -.1, -.35), (.62, 1.8, 1.25), p.tom, bev=.24, seg=4)
        for y in (-.75, .55):
            cyl("ft", (s * 1.45, y, -1.25), .16, .4, p.woodd, seg=14)
    box("bs", (0, -.1, -.85), (2.9, 1.7, .5), p.tomd, bev=.12, seg=3)


def vip(p):
    n = 5
    lathe("bd", [(1.45, 0), (1.5, .1), (1.5, .62), (1.44, .7), (1.25, .7), (1.25, 0)], p.goldd, (0, 0, -1.35), seg=40)
    lathe("ring", [(1.38, .6), (1.5, 1.2), (1.38, 1.2), (1.26, .6)], p.gold, (0, 0, -1.35), seg=40)
    for i in range(7):
        a = 360 / 7 * i - 90
        g = group("pt", (math.cos(rad(a)) * 1.4, math.sin(rad(a)) * 1.4, -.35), (0, 0, a + 90))
        with under(g):
            prism("p", [(-.66, 0), (.66, 0), (.0, 1.5)], .2, p.gold, (0, 0, 0), (12, 0, 0), bev=.05)
            ball("b", (0, -.3, 1.62), .25, p.goldl, seg=16)
    for i in range(7):
        a = rad(360 / 7 * (i + .5) - 90)
        ico("gm", (math.cos(a) * 1.5, math.sin(a) * 1.5, -1.0), .22, (p.tom, p.teal)[i % 2], (1, 1, 1), 2)


def jar(p):
    # an open-front jar: a pale back, the picks in full colour, and a shine; real glass washes them out at 24 px
    pale = M("pale", "#CDEFEA", .5)
    o = [(-1.0, -1.75), (1.0, -1.75), (1.42, -1.4), (1.42, .45), (1.02, .98), (1.02, 1.2), (-1.02, 1.2), (-1.02, .98), (-1.42, .45), (-1.42, -1.4)]
    prism("bk", o, .3, pale, (0, .55, 0), bev=.08, seg=3)
    tube("rm", [(x * 1.0, .42, z) for x, z in o], .1, p.teall, 8, closed=True, curve=False)
    r = random.Random(3)
    n = 0
    for z, xs in ((-1.22, (-.82, -.28, .28, .82)), (-.72, (-.95, -.4, .15, .7)), (-.25, (-.7, -.1, .5, .95)), (.2, (-.45, .2))):
        for x in xs:
            pick(p.gold, p.goldd, (x, .2 - .16 * (n % 3), z), .52, (r.uniform(-10, 10), r.uniform(-50, 50), r.uniform(-18, 18)), th=.2)
            n += 1
    tube("sh", [(-1.12, -.3, .35), (-1.16, -.3, -.2)], .1, p.cream, 8, curve=False)
    cyl("lid", (0, .3, 1.42), 1.12, .55, p.teal, seg=36, bev=.1)
    cyl("lid2", (0, .3, 1.72), .52, .14, p.ink, seg=24)
    pick(p.gold, p.goldd, (0, .25, 2.12), .58, (0, 12, 0), th=.22)


def deal(p):
    for x, z, w, h in ((0, 1.6, 3.5, .42), (0, -1.6, 3.5, .42), (-1.55, 0, .42, 2.9), (1.55, 0, .42, 2.9)):
        box("f", (x, 0, z), (w, .42, h), p.wood, bev=.08)
    box("mat", (0, .06, 0), (2.9, .2, 2.9), p.teald, bev=.02)
    cyl("rc", (0, -.1, .15), 1.15, .16, p.gold, axis="y", seg=48)
    for r_ in (.95, .75):
        ring("g", (0, -.19, .15), r_, .025, p.goldd, (90, 0, 0), 48)
    cyl("lb", (0, -.2, .15), .42, .08, p.tom, axis="y", seg=28)
    cyl("lh", (0, -.25, .15), .1, .06, p.cream, axis="y", seg=16)
    box("pl", (0, -.12, -1.2), (1.2, .1, .24), p.goldl, bev=.03)


def tour(p):
    box("bd", (0, 0, .05), (3.8, 1.6, 1.9), p.teal, bev=.24, seg=4)
    box("st", (0, -.8, -.38), (3.7, .08, .3), p.gold, bev=.03)
    for i in range(4):
        box("w", (-1.35 + i * .74, -.8, .4), (.58, .08, .62), p.cream if i < 3 else p.cream, bev=.06)
    box("ws", (1.55, -.8, .3), (.5, .09, .85), p.ink, bev=.06)
    for x in (-1.1, 1.05):
        cyl("wh", (x, -.72, -.95), .48, .34, p.black, axis="y", seg=26, bev=.06)
        cyl("wh2", (x, -.9, -.95), .22, .06, p.grey, axis="y", seg=18)
    box("rk", (-.3, 0, 1.2), (2.3, 1.1, .5), p.tom, bev=.1)
    for x in (-.85, .25):
        cyl("sp", (x, -.58, 1.2), .17, .08, p.cream, axis="y", seg=16)
    cyl("hl", (1.8, -.78, -.35), .14, .1, p.glow, axis="y", seg=14)


def hit(p):
    for i, (h, c) in enumerate(((1.0, p.teal), (1.75, p.gold), (2.6, p.tom))):
        box("b", (-1.15 + i * 1.12, 0, -1.7 + h / 2), (.9, .9, h), c, bev=.1, seg=3)
    ico("h", (-1.15, -.3, .12), .42, p.ink, (1.2, .6, .9), 3, (0, -18, 0), smooth=60)
    box("s", (-.73, -.3, .9), (.22, .24, 1.55), p.ink, bev=.04)
    prism("fl", [(0, 0), (.74, -.35), (.78, -.9), (0, -.5)], .22, p.ink, (-.72, -.3, 1.68), bev=.04)


def rush(p):
    cyl("bd", (0, 0, -.2), 1.45, .55, p.tom, axis="y", seg=48, bev=.1)
    cyl("fc", (0, -.26, -.2), 1.16, .14, p.cream, axis="y", seg=44)
    for i in range(12):
        a = rad(30 * i)
        g = group("t", (0, -.36, -.2), (0, 30 * i, 0))
        with under(g):
            box("tk", (0, 0, .95), (.1, .05, .2), p.ink, bev=0)
    prism("wd", [(0, 0)] + [(math.sin(rad(a)) * .82, math.cos(rad(a)) * .82) for a in range(0, 121, 15)], .06, p.gold, (0, -.36, -.2), bev=0)
    g = group("hd", (0, -.42, -.2), (0, 120, 0))
    with under(g):
        box("hn", (0, 0, .4), (.15, .08, .95), p.ink, bev=.03)
    cyl("c", (0, -.45, -.2), .15, .12, p.tomd, axis="y", seg=16)
    cyl("bt", (0, 0, 1.42), .22, .35, p.grey, seg=18)
    cyl("bt2", (0, 0, 1.68), .4, .26, p.tomd, seg=22, bev=.06)
    for s in (-1, 1):
        cyl("sb", (s * 1.05, 0, 1.02), .2, .4, p.grey, (0, s * 45, 0), seg=16)


def e_guitar(body, dark, p, neck):
    o = [(-.2, .55), (-.55, .75), (-.98, 1.2), (-.95, .6), (-.8, .2), (-.88, -.15), (-1.12, -.55), (-1.05, -1.1), (-.55, -1.45), (.05, -1.42), (.62, -1.5), (1.1, -1.1), (1.12, -.55), (.86, -.15), (.82, .15), (1.0, .62), (.62, .62), (.2, .45)]
    prism("bd", o, .5, body, bev=.12, seg=3)
    prism("pg", [(-.35, .35), (.5, .35), (.72, -.3), (.6, -.95), (-.1, -1.0), (-.45, -.4)], .08, dark, (0, -.27, 0), bev=.03)
    for z in (.05, -.42):
        box("pk", (0, -.34, z), (.66, .12, .2), p.cream, bev=.04)
    box("br", (0, -.34, -.88), (.6, .12, .16), p.grey, bev=.04)
    cyl("kn", (.62, -.36, -.8), .13, .14, p.gold, axis="y", seg=14)
    box("nk", (0, -.2, 1.35), (.36, .26, 2.1), neck, bev=.05)
    for i in range(5):
        box("f", (0, -.34, .8 + i * .34), (.34, .03, .06), p.goldl, bev=0)
    prism("hd", [(-.22, 0), (.22, 0), (.42, .5), (.3, 1.0), (-.12, .92), (-.36, .45)], .28, body, (0, -.18, 2.36), bev=.07)


def style_rock(p):
    g = group("g", rot=(0, 30, 0))
    with under(g):
        e_guitar(p.tom, p.ink, p, p.wood)


def style_acoustic(p):
    g = group("g", rot=(0, 30, 0))
    with under(g):
        o = [(0, .72), (.5, .66), (.72, .3), (.6, -.05), (.72, -.35), (1.12, -.8), (1.05, -1.4), (.5, -1.72), (0, -1.76)]
        o = [(v.x, v.y) for v in cr(o + [(-x, z) for x, z in reversed(o[1:-1])], 4, True)]
        prism("bd", o, .75, p.woodd, bev=.08)
        prism("tp", [(x * .93, -.03 + z * .95) for x, z in o], .8, p.gold, bev=.04)
        cyl("hl", (0, -.42, -.12), .4, .05, p.ink, axis="y", seg=30)
        ring("hr", (0, -.43, -.12), .46, .06, p.woodd, (90, 0, 0), 30)
        box("br", (0, -.45, -1.05), (.85, .1, .2), p.woodd, bev=.04)
        box("nk", (0, -.4, 1.2), (.36, .24, 1.9), p.woodd, bev=.05)
        for i in range(4):
            box("f", (0, -.53, .7 + i * .36), (.34, .03, .06), p.goldl, bev=0)
        box("hd", (0, -.36, 2.42), (.62, .26, .85), p.woodd, bev=.08)
        for s in (-1, 1):
            for k in range(2):
                ball("pg", (s * .42, -.36, 2.22 + k * .38), .14, p.cream, seg=12)


def style_electronic(p):
    g = group("g", rot=(38, 0, 0))
    with under(g):
        box("bd", (0, 0, 0), (3.6, 2.5, .55), p.ink, bev=.14, seg=3)
        cl = (p.teal, p.gold, p.tom, p.teall)
        for i in range(4):
            for j in range(3):
                lit = (i * 2 + j) % 4
                box("pd", (-.45 + i * .6, -.72 + j * .6, .34), (.5, .5, .2), cl[lit], bev=.07, seg=3)
        for j in range(3):
            cyl("kn", (-1.3, -.72 + j * .6, .4), .23, .3, p.cream, seg=20, bev=.05)
            box("kp", (-1.3, -.6 + j * .6, .57), (.06, .2, .03), p.tomd, bev=0)


def style_podcast(p):
    g = group("g", (0, 0, .25), (0, 28, 0))
    with under(g):
        cyl("bd", (0, 0, -.35), .82, 1.5, p.ink, seg=32, bev=.12)
        ring("r1", (0, 0, .35), .84, .1, p.gold, seg=36)
        lathe("gr", [(.86, 0), (.95, .35), (.9, .9), (.6, 1.3), (0, 1.42)], p.tom, (0, 0, .42), seg=32)
        for z in (.75, 1.05, 1.35):
            ring("m", (0, 0, z), .95 - .12 * max(0, z - .95) * 2.4, .045, p.tomd, seg=36)
        ring("r2", (0, 0, -.9), .84, .08, p.gold, seg=36)
    tube("arm", [(-.95, .1, -.35), (-1.45, .1, -.9), (-1.2, .1, -1.65), (0, .1, -1.75)], .16, p.grey, 10)
    cyl("ft", (.2, .1, -1.85), 1.15, .28, p.ink, seg=36, bev=.06)


def session(p):
    box("bx", (0, 0, .1), (3.6, .9, 1.9), p.ink, bev=.2, seg=3)
    box("fc", (0, -.42, .1), (3.2, .14, 1.5), p.red, bev=.12, seg=3)
    h, w = .9, .72
    for ch, x in (("O", -.92), ("N", .2)):
        for pl in LET[ch]:
            tube("l", [(x + a * w, -.55, -.35 + b * h) for a, b in pl], .11, p.white, 8, curve=False)
    for s in (-1, 1):
        link("ch", (s * 1.2, 0, 1.0), (s * .7, 0, 1.75), .08, p.grey)
    box("mt", (0, 0, 1.8), (1.9, .5, .24), p.grey, bev=.06)


def great(p):
    for s in (-1, 1):
        prism("rb", [(-.42, 0), (.42, 0), (.42, -1.9), (0, -1.5), (-.42, -1.9)], .2, p.teald if s < 0 else p.teal, (s * .5, .1, -.2), (0, -s * 14, 0), bev=.04)
    n = 14
    pts = []
    for i in range(n * 2):
        q = 1.42 if i % 2 == 0 else 1.2
        pts.append((q * math.cos(math.pi * i / n), q * math.sin(math.pi * i / n)))
    prism("ro", pts, .34, p.gold, (0, 0, .5), bev=.06)
    cyl("in", (0, -.18, .5), .98, .16, p.tom, axis="y", seg=40)
    star5((0, -.3, .47), .74, p.cream, .18, .5)


def bonus_pay(p):
    o = [(v.x, v.y) for v in cr([(-1.85, -.55), (-1.85, .75), (-1.0, 1.12), (0, 1.28), (1.0, 1.12), (1.85, .75), (1.85, -.55), (0, -.75)], 3, True)]
    prism("bk", [(x * 1.07, z * 1.1) for x, z in o], .5, p.tom, (0, .08, .35), bev=.1)
    prism("bd", o, .56, p.ink, (0, 0, .35), bev=.05)
    for i in range(0, len(o), 2):
        x, z = o[i]
        ball("bl", (x * .92, -.34, .35 + z * .88), .15, p.glow, seg=12)
    star5((0, -.42, .58), .78, p.gold, .24, .5)
    for s in (-1, 1):
        star5((s * 1.12, -.38, .5), .42, p.cream, .18, .5)
    box("po", (0, .05, -1.2), (.42, .42, 1.7), p.ink, bev=.06)
    box("ft", (0, .05, -2.0), (1.5, 1.0, .26), p.goldd, bev=.07)


def bonus_start(p):
    ball("bd", (0, 0, -.2), 1.35, p.toml, (1.2, 1, .95), seg=36)
    cyl("sn", (-1.55, -.35, -.25), .46, .5, p.tom, (0, 0, 22), axis="x", seg=24, bev=.1)
    for z in (-.12, .12):
        cyl("ns", (-1.83, -.45 + z * .9, -.22), .08, .06, p.tomd, (0, 0, 22), axis="x", seg=10)
    for y in (-.55, .4):
        prism("er", [(-.3, 0), (.3, 0), (.1, .58)], .16, p.tom, (-.75, y, .78), (0, -18, 0), bev=.05)
    for x in (-.8, .8):
        for y in (-.55, .55):
            cyl("lg", (x, y, -1.4), .28, .6, p.tom, seg=18, bev=.08)
    ico("ey", (-1.0, -.98, .12), .13, p.black, sub=2, smooth=60)
    tube("tl", [(1.55, 0, .1), (1.95, 0, .3), (1.85, 0, .65), (1.6, 0, .45)], [.1, .1, .08, .05], p.tom, 8)
    box("sl", (.1, 0, 1.08), (.9, .22, .08), p.tomd, bev=.02)
    pick(p.gold, p.goldd, (.1, 0, 1.75), .72, (0, 10, 0), th=.22)


def bonus_crew(p):
    box("bd", (0, 0, -.45), (1.8, 1.0, 2.8), p.teal, bev=.2, seg=4)
    cyl("an", (-.55, 0, 1.6), .17, 1.5, p.ink, seg=18, bev=.08)
    cyl("kn", (.45, 0, 1.12), .27, .4, p.gold, seg=20)
    box("sc", (0, -.5, .42), (1.3, .1, .62), p.goldl, bev=.06)
    for i in range(4):
        box("sp", (0, -.51, -.28 - i * .28), (1.2, .1, .13), p.ink, bev=.03)
    cyl("bt", (0, -.5, -1.5), .2, .12, p.tom, axis="y", seg=18)
    box("pt", (-.98, -.05, .1), (.18, .5, .9), p.tom, bev=.06)


def bonus_prices(p):
    g = group("g", rot=(0, 24, 0))
    with under(g):
        prism("tg", [(-1.05, -1.7), (1.05, -1.7), (1.05, .7), (.45, 1.5), (-.45, 1.5), (-1.05, .7)], .4, p.gold, bev=.12, seg=3)
        cyl("ho", (0, -.2, .95), .28, .08, p.woodd, axis="y", seg=22)
        ring("hr", (0, -.24, .95), .3, .07, p.cream, (90, 0, 0), 24)
        link("pc", (-.45, -.27, -1.15), (.45, -.27, .1), .1, p.tomd)
        for x, z in ((-.42, -.1), (.42, -.95)):
            ring("pr", (x, -.25, z), .24, .1, p.tomd, (90, 0, 0), 22)
        tube("sg", [(0, -.1, .95), (.1, .1, 1.7), (-.35, .1, 2.2), (-.9, .1, 2.0)], .08, p.teal, 8)


def bonus_buzz(p):
    g = group("g", (-.1, 0, 0), (0, 0, 0))
    with under(g):
        lathe("hn", [(.42, 0), (.5, .3), (.8, 1.2), (1.35, 1.95), (1.42, 2.0), (1.3, 2.02), (.7, 1.3), (0, 1.1)], p.tom, (-.75, 0, .2), (0, 72, 0), seg=36)
        g2 = group("rm", (-.75, 0, .2), (0, 72, 0))
        with under(g2):
            ring("r", (0, 0, 2.0), 1.38, .12, p.cream, seg=44)
            cyl("bk", (0, 0, -.3), .5, .7, p.cream, seg=28, bev=.1)
            cyl("bk2", (0, 0, -.72), .34, .3, p.ink, seg=22)
        box("gr", (-.75, 0, -.75), (.42, .4, 1.25), p.ink, (0, -14, 0), bev=.12, seg=3)
    for i, a in enumerate((-24, 6, 36)):
        gg = group("w", (1.35, 0, .55), (0, -a, 0))
        with under(gg):
            box("ln", (.95, 0, 0), (.62, .2, .2), p.gold, bev=.07)


def band(p):
    box("ps", (0, 0, 0), (2.9, .16, 3.6), p.cream, bev=.04)
    box("bg", (0, -.06, .02), (2.55, .1, 3.2), p.tom, bev=.02)
    cyl("sn", (0, -.1, .3), 1.1, .06, p.gold, axis="y", seg=44)
    for x, k, y in ((-.78, .86, -.16), (.78, .86, -.16), (0, 1.12, -.24)):
        prism("sh", [(-.52 * k, -.0), (.52 * k, 0), (.5 * k, .62 * k), (.3 * k, .86 * k), (-.3 * k, .86 * k), (-.5 * k, .62 * k)], .1, p.black, (x, y, -1.5), bev=.03)
        cyl("fh", (x, y, -1.5 + 1.18 * k), .34 * k, .1, p.black, axis="y", seg=24)
    star5((0, -.16, 1.18), .3, p.cream, .1, .5, bev=.02)
    for s in (-1, 1):
        box("tp", (s * 1.28, -.14, 1.66), (.95, .06, .36), p.sand, (0, s * 42, 0), bev=.01)



def trade(p):
    """Two records, side A and side B of the Trading Post, and an arrow from each to the other."""
    for s, m, y in ((-1, p.tom, .16), (1, p.teal, -.16)):
        at = (s * .8, y, -s * .42)
        cyl("disc", at, 1.24, .26, p.ink, axis="y", seg=48, bev=.05)
        ring("gr", (at[0], y - .14, at[2]), .94, .04, p.grey, (90, 0, 0), 44)
        cyl("lb", (at[0], y - .14, at[2]), .56, .12, m, axis="y", seg=32)
        cyl("ho", (at[0], y - .2, at[2]), .13, .1, p.cream, axis="y", seg=16)
        arrow = [(-.85, -.19), (.12, -.19), (.12, -.5), (.95, 0), (.12, .5), (.12, .19), (-.85, .19)]
        prism("ar", [(-s * x, z) for x, z in (arrow if s < 0 else arrow[::-1])], .34, p.gold, (-s * .95, -.05, -s * 1.36), bev=.05)


ALL = {  # key: turn of the object
    "cash": (0, 10, 14), "reputation": (0, 0, 16), "home": (0, 0, 26), "build": (6, 0, 20), "quest": (0, 7, 18), "shop": (0, -5, 22), "admin": (0, 8, 16), "suggest": (0, 10, 0),
    "wire": (0, 0, 14), "walk": (0, -8, 10), "clients": (0, 0, 20), "store": (0, 0, 24), "gear": (0, 0, 24), "brand": (0, 0, 16), "city": (0, 0, 24),
    "cases": (0, 30, 16), "trade": (0, 0, 14), "stage": (0, 0, 14), "passes": (0, 0, 14), "boosts": (0, 0, 16),
    "double": (0, 0, 14), "autopatch": (0, 0, 22), "sofa": (0, 0, 22), "vip": (0, 0, 0), "jar": (0, 6, 0), "deal": (0, 0, 20), "tour": (0, 0, 20), "hit": (0, 0, 22), "rush": (0, 10, 16),
    "style_rock": (0, 0, 14), "style_acoustic": (0, 0, 14), "style_electronic": (0, 0, 22), "style_podcast": (0, 0, 0),
    "session": (0, 0, 16), "great": (0, 0, 14), "bonus_pay": (0, 0, 16), "bonus_start": (0, 0, 12), "bonus_crew": (0, 10, 22), "bonus_prices": (0, 0, 16), "bonus_buzz": (0, -8, 12), "band": (0, -6, 16),
}
