"""Guitars, acoustic guitars, basses and violins that are sold for Cash (D57), five levels of each.

Design: Figma, page "Alat Musik Cash". Studs; x to the right as seen from the front, the front is -Y, the floor z = 0.
Every one stands on a small stand, so the lowest point of a body is Z0.
"""
from lib import *

Z0 = .34
# The palette of the game (T_Palette_512), chrome, gold and the four lights.
C = dict(char="#2B2A2E", graph="#45434A", grey="#6E6A74", steel="#BDB8B1", cream="#F3E7D1", white="#FAF6EF", tan="#D8B98C",
         oak="#B9844F", wal="#6F4429", dwal="#4A2E1E", brick="#A55642", tom="#C8553A", teal="#2E8C86", navy="#3D3A5A",
         mar="#E9C24A", rose="#B06A5C")
GLOW = dict(cyan="#5CF0E6", violet="#B48CFF", warm="#FFE3B0", pink="#FF6FD0", lime="#7DF5C5")


def P(key):
    return M("p_" + key, C[key])


def chrome():
    return M("chrome", "#C9CBD0", .2, 1.)


def gold():
    return M("gold", "#E0A94A", .25, 1.)


def dgold():
    return M("dgold", "#A9742C", .3, 1.)


def glow(key):
    return M("g_" + key, GLOW[key], e=1.)


def up(pts, dz=Z0, dx=0, k=1., kx=None):
    return [((kx or k) * x + dx, k * z + dz) for x, z in pts]


def smooth(pts, sub=3):
    return [(p.x, p.y) for p in cr(pts, sub, True)]


def slab(pts, depth, mat, y=0., n="body"):
    prism(n, pts, depth, mat, (0, y, 0))


def edge(pts, r, mat, y=0., flat=1., n="edge"):
    tube(n, [(x, y, z) for x, z in pts], r, mat, closed=True, curve=False, flat=flat)


def inset(pts, by):
    """The outline a bit smaller, around its own middle."""
    cx, cz = (min(p[0] for p in pts) + max(p[0] for p in pts)) / 2, (min(p[1] for p in pts) + max(p[1] for p in pts)) / 2
    w, h = max(p[0] for p in pts) - cx, max(p[1] for p in pts) - cz
    return [(cx + (x - cx) * (1 - by / w), cz + (z - cz) * (1 - by / h)) for x, z in pts]


def stand(mat=None, wide=.46, high=1.05):
    m = mat or P("char")
    for s in (-1, 1):
        link("leg", (s * .1, .16, high), (s * wide, -.24, .04), .035, m)
        box("hook", (s * .27, -.02, Z0 - .05), (.09, .44, .08), m)
    link("leg", (0, .16, high), (0, .3, .04), .035, m)
    link("bar", (-.3, .1, Z0 - .05), (.3, .1, Z0 - .05), .035, m)


def neck(z0, z1, w, wood, board, fret, y=-.17, nf=7, dots=None, at=(2, 4, 6), fan=0.):
    """From the body to the nut; the strings run in front of it."""
    h, m = z1 - z0, (z0 + z1) / 2
    box("neckb", (0, y + .08, m), (w * .86, .13, h), wood)
    box("board", (0, y, m), (w, .05, h), board)
    for i in range(1, nf + 1):
        box("fr", (0, y - .028, z0 + h * i / (nf + 1)), (w * .97, .016, .022), fret, (0, fan * (i - nf / 2), 0))
    for i in at if dots else ():
        box("inl", (0, y - .03, z0 + h * (i + .5) / (nf + 1)), (.06, .016, .06), dots)


def pegs(zs, x, mat, both=True, y=-.06, r=.032, long=.14):
    for z in zs:
        for s in (-1, 1) if both is True else (both,):
            cyl("peg", (s * x, y, z), r, long, mat, axis="x")


def wires(n, w, z0, z1, mat, y=-.24, w1=None):
    for i in range(n):
        t = i / (n - 1) - .5
        link("wire", (t * w, y, z0), (t * (w1 or w * .82), y + .02, z1), .009, mat)


def pick(z, mat, w=.4, h=.1, y=-.2, tilt=0):
    box("pick", (0, y, z), (w, .07, h), mat, (0, tilt, 0))


def knob(x, z, mat, r=.055, y=-.2):
    cyl("knob", (x, y, z), r, .08, mat, axis="y")


def jack(x, z, mat=None, y=-.2, rot=0):
    """The flat place for the socket."""
    box("jack", (x, y, z), (.17, .06, .12), mat or P("grey"), (0, rot, 0))


# ------------------------------------------------------------------ electric guitars
def guitar_club():  # Side Street: one cutaway, uneven waist
    teal, cream, ch = P("teal"), P("cream"), chrome()
    o = smooth(up([(0, 0), (.42, .04), (.68, .3), (.62, .66), (.52, .92), (.6, 1.16), (.82, 1.42), (.68, 1.44), (.4, 1.24), (.16, 1.3),
                   (-.14, 1.56), (-.46, 1.62), (-.62, 1.4), (-.56, 1.06), (-.6, .78), (-.78, .48), (-.72, .18), (-.42, .02)]), 2)
    slab(o, .3, teal)
    slab(smooth(up([(-.34, 1.3), (-.1, 1.24), (.1, 1.12), (.42, 1.1), (.44, .8), (.46, .5), (.3, .2), (.06, .26), (-.08, .6), (-.4, .9)]), 2), .03, cream, -.165, "guard")
    for z in (1.02, .62, .48):
        pick(Z0 + z, P("char") if z < .7 else ch, y=-.2)
    box("bridge", (0, -.2, Z0 + .3), (.4, .08, .1), ch)
    knob(.36, Z0 + .36, ch)
    knob(.24, Z0 + .18, ch)
    jack(-.42, Z0 + .3)
    neck(Z0 + 1.08, 3.46, .27, P("wal"), P("wal"), ch, dots=cream)
    slab([(-.17, 3.44), (.17, 3.44), (.25, 3.62), (.24, 4.0), (.1, 4.14), (-.02, 4.06), (-.12, 4.22), (-.27, 4.16), (-.24, 3.62)], .12, P("tan"), -.06, "head")
    pegs((3.68, 3.84, 4.0), .29, ch)
    wires(4, .22, Z0 + .3, 3.5, ch)
    stand()


def guitar_stage():  # Stagehand: two long horns, chrome plate
    oak, ch, dark = P("oak"), chrome(), M("flame", "#9A6430")
    o = smooth(up([(0, 0), (.4, .06), (.66, .34), (.6, .7), (.5, .94), (.68, 1.3), (.88, 1.7), (.62, 1.5), (.38, 1.22), (.16, 1.2),
                   (-.14, 1.22), (-.34, 1.36), (-.56, 1.74), (-.66, 1.66), (-.56, 1.2), (-.5, .92), (-.72, .56), (-.68, .22), (-.4, .04)]), 2)
    slab(o, .3, oak)
    for x, z, w in ((-.46, 1.2, .16), (-.5, .5, .3), (-.34, .2, .3), (.42, .22, .26), (.5, .56, .2), (.5, 1.1, .16)):
        box("flame", (x, -.153, Z0 + z), (w, .012, .05), dark, (0, 28, 0))
    slab(up([(-.28, 1.08), (.24, 1.1), (.3, .74), (.44, .4), (.3, .12), (-.02, .2), (-.24, .5)]), .03, ch, -.165, "guard")
    for z in (.98, .74, .5):
        pick(Z0 + z, P("char"), y=-.2)
    box("bridge", (0, -.2, Z0 + .3), (.4, .08, .1), ch)
    knob(.3, Z0 + .36, ch)
    knob(.24, Z0 + .2, ch)
    jack(-.42, Z0 + .22, ch)
    neck(Z0 + 1.1, 3.46, .27, oak, P("dwal"), ch, dots=P("cream"))
    slab([(-.16, 3.44), (.16, 3.44), (.24, 3.6), (.27, 4.18), (.06, 4.06), (-.08, 4.1), (-.27, 4.26), (-.24, 3.6)], .12, oak, -.06, "head")
    box("slot", (0, -.125, 3.84), (.14, .02, .26), P("char"))
    pegs((3.66, 3.84, 4.02), .3, ch)
    wires(4, .22, Z0 + .3, 3.5, ch)
    stand()


def guitar_hall():  # Nightliner: vents with light in them, reversed head
    navy, ch, led = P("navy"), chrome(), glow("cyan")
    o = smooth(up([(0, 0), (.42, .04), (.68, .26), (.66, .6), (.5, .86), (.56, 1.08), (.76, 1.42), (.6, 1.34), (.36, 1.16), (.14, 1.18),
                   (-.18, 1.28), (-.3, 1.62), (-.5, 1.84), (-.66, 1.7), (-.64, 1.3), (-.52, .92), (-.72, .56), (-.68, .2), (-.4, .02)]), 2)
    slab(o, .3, navy)
    edge(o, .035, ch, -.15)
    slab(up([(-.58, 1.6), (-.44, 1.72), (-.32, 1.5), (-.38, 1.06), (-.52, 1.1)]), .02, P("char"), -.158, "well")
    link("led", (-.46, -.175, Z0 + 1.6), (-.45, -.175, Z0 + 1.16), .045, led)
    slab(up([(.3, .72), (.58, .62), (.6, .28), (.4, .1), (.24, .14)]), .02, P("char"), -.158, "well")
    for i in range(5):
        box("led", (.43 - .01 * i, -.175, Z0 + .62 - i * .11), (.27 - .02 * i, .03, .05), led, (0, -16, 0))
    for z in (.9, .52):
        pick(Z0 + z, P("char"), y=-.2)
    box("bridge", (0, -.2, Z0 + .3), (.36, .08, .1), ch)
    knob(-.44, Z0 + .56, ch)
    knob(-.36, Z0 + .74, ch)
    jack(-.42, Z0 + .26, ch)
    neck(Z0 + 1.08, 3.46, .27, navy, P("char"), ch, dots=led, at=(1, 2, 3, 4, 5, 6))
    slab([(-.17, 3.44), (.17, 3.44), (.24, 3.6), (.3, 4.02), (.14, 4.28), (-.06, 4.2), (-.2, 3.7)], .12, navy, -.06, "head")
    pegs((3.62, 3.72, 3.82, 3.92, 4.02), .32, ch, 1, r=.024)
    wires(4, .22, Z0 + .3, 3.5, ch)
    stand()


def guitar_arena():  # Skybox: a frame around a middle block, lit inside
    white, led, navy, ch = P("white"), glow("violet"), P("navy"), chrome()
    left = up([(-.24, .02), (-.66, .14), (-.92, .5), (-.78, .96), (-.74, 1.5), (-.62, 1.94), (-.36, 2.02), (-.24, 1.5)])
    right = up([(.24, .02), (.64, .06), (.88, .4), (.8, .84), (.98, 1.28), (.86, 1.44), (.5, 1.36), (.24, 1.22)])
    for o in (left, right):
        edge(o, .125, white, 0, n="frame")
        edge(inset(o, .15), .05, led, -.02, n="ledf")
        slab(inset(o, .1), .04, navy, .12)
    slab(up([(-.24, 0), (.24, 0), (.26, 1.36), (-.26, 1.5)]), .3, navy, 0, "mid")
    for z in (1.16, .86, .56):
        pick(Z0 + z, white if z > 1 else ch, y=-.19)
    box("bridge", (0, -.2, Z0 + .34), (.36, .08, .1), ch)
    knob(-.12, Z0 + .14, ch)
    knob(.12, Z0 + .14, ch)
    jack(-.56, Z0 + .12, ch, -.14)
    neck(Z0 + 1.4, 4.3, .29, navy, P("graph"), ch, nf=9, dots=led, at=(2, 4, 6, 8))
    edge([(-.2, 4.32), (.18, 4.32), (.36, 4.6), (.34, 5.0), (.02, 5.2), (-.28, 5.1), (-.32, 4.6)], .08, white, -.06, n="frame")
    edge([(-.13, 4.44), (.12, 4.44), (.24, 4.64), (.22, 4.92), (.0, 5.06), (-.18, 4.98), (-.2, 4.64)], .035, led, -.08, n="ledf")
    pegs((4.56, 4.76, 4.96), .42, ch)
    wires(4, .22, Z0 + .34, 4.4, ch)
    stand(ch, .5, 1.2)


def guitar_headliner():  # Centerpiece: carved, gilded, a gem in the middle
    navy, g, dg, gem = P("navy"), gold(), dgold(), glow("cyan")
    o = smooth(up([(0, .02), (.36, 0), (.6, .16), (.86, .3), (.84, .62), (.66, .82), (.72, 1.08), (.58, 1.24), (.2, 1.34), (-.2, 1.42),
                   (-.62, 1.32), (-.72, 1.08), (-.64, .84), (-.9, .62), (-.88, .3), (-.62, .14), (-.36, 0)]), 2)
    slab(o, .26, navy)
    edge(o, .07, g, 0, n="frame")
    for s in (-1, 1):  # the horns end in scrolls
        tube("horn", [(s * .5, 0, Z0 + 1.24), (s * .66, 0, Z0 + 1.5), (s * .62, 0, Z0 + 1.7)], [.09, .08, .06], g)
        ring("scroll", (s * .74, 0, Z0 + 1.76), .14, .05, g, (90, 0, 0))
        ball("bead", (s * .74, -.04, Z0 + 1.76), .07, g)
    for i in range(8):  # petals round the gem
        a = math.pi * 2 * i / 8 + .39
        x, z = math.cos(a), math.sin(a)
        with under(group("petalg", (x * .5, -.15, Z0 + .68 + z * .46), (0, 45 - math.degrees(a), 0))):
            box("petl", (0, 0, 0), (.2, .04, .2), g)
            box("petl", (0, -.012, 0), (.11, .04, .11), navy)
    cyl("setting", (0, -.17, Z0 + .68), .3, .08, g, axis="y")
    ball("gem", (0, -.2, Z0 + .68), .22, gem, (1, .5, 1))
    ball("gemt", (-.05, -.29, Z0 + .74), .07, P("white"), (1, .5, 1))
    pick(Z0 + 1.12, g, .4, .09, -.2)
    box("bridge", (0, -.2, Z0 + .3), (.36, .08, .09), g)
    for x, z in ((-.62, .36), (.62, .36)):
        ball("bead", (x, -.15, Z0 + z), .06, g)
    jack(.32, Z0 + .12, g)
    neck(Z0 + 1.34, 4.3, .29, navy, P("dwal"), g, nf=9, dots=g, at=(2, 4, 6, 8))
    slab([(-.18, 4.28), (.18, 4.28), (.32, 4.62), (.4, 5.12), (.16, 4.98), (0, 5.3), (-.16, 4.98), (-.4, 5.12), (-.32, 4.62)], .13, navy, -.06, "head")
    box("dia", (0, -.14, 4.7), (.2, .04, .2), g, (0, 45, 0))
    box("dia", (0, -.15, 4.7), (.11, .04, .11), dg, (0, 45, 0))
    edge([(-.18, 4.28), (.18, 4.28), (.32, 4.62), (.4, 5.12), (.16, 4.98), (0, 5.3), (-.16, 4.98), (-.4, 5.12), (-.32, 4.62)], .03, g, -.06, n="hrim")
    pegs((4.52, 4.7, 4.88), .42, g)
    wires(4, .22, Z0 + .3, 4.36, g)
    stand(g, .5, 1.2)


# ------------------------------------------------------------------ acoustic guitars
FOLK = [(0, 0), (.46, .06), (.72, .34), (.66, .66), (.48, .94), (.54, 1.22), (.44, 1.46), (0, 1.56), (-.44, 1.46), (-.54, 1.22), (-.48, .94), (-.66, .66), (-.72, .34), (-.46, .06)]
JUMBO = [(0, 0), (.5, .02), (.84, .3), (.8, .68), (.54, .94), (.5, 1.16), (.84, 1.5), (.62, 1.5), (.3, 1.3), (0, 1.5), (-.36, 1.62), (-.62, 1.46), (-.64, 1.16), (-.6, .92),
         (-.84, .66), (-.86, .3), (-.52, .02)]


def box_body(o, side, front, deep=.44, by=.05):
    slab(o, deep, side)
    slab(inset(o, by), .03, front, -deep / 2 - .008, "front")


def hole(x, z, r, rim, y=-.24, dark=None):
    cyl("holer", (x, y, z), r * 1.22, .03, rim, axis="y")
    cyl("hole", (x, y - .012, z), r, .03, dark or P("char"), axis="y")


def acoustic_club():  # Porchlight: small, dark edge
    o = smooth(up(FOLK), 2)
    box_body(o, P("wal"), M("spruce", "#C99A62"))
    hole(0, Z0 + .92, .17, P("cream"))
    box("bridge", (0, -.25, Z0 + .42), (.5, .06, .1), P("dwal"))
    box("saddle", (0, -.285, Z0 + .44), (.34, .02, .03), P("cream"))
    jack(.36, Z0 + .14, None, -.24, 20)
    neck(Z0 + 1.1, 3.36, .29, P("wal"), P("oak"), P("cream"), y=-.25, dots=P("cream"))
    slab([(-.17, 3.34), (.17, 3.34), (.26, 3.54), (.24, 3.98), (.1, 4.1), (-.1, 4.1), (-.24, 3.98), (-.26, 3.54)], .12, P("wal"), -.14, "head")
    pegs((3.6, 3.75, 3.9), .3, P("cream"), y=-.14)
    wires(4, .22, Z0 + .42, 3.4, P("cream"), -.3)
    stand()


def acoustic_stage():  # Longroad: jumbo with a road on it
    red, ch = P("rose"), chrome()
    o = smooth(up(JUMBO), 2)
    box_body(o, M("cherry", "#8E4638"), P("tan"))
    for x, z in ((-.55, .34), (-.3, .14), (-.46, 1.2), (-.56, .58), (.0, .16)):
        box("grain", (x, -.246, Z0 + z), (.04, .012, .22), P("oak"), (0, 14, 0))
    road = [(.34, 1.2), (.44, .98), (.36, .74), (.5, .5), (.48, .3), (.24, .12)]
    tube("road", [(x, -.245, Z0 + z) for x, z in road], .1, P("char"), flat=.25)
    for i in range(5):
        a, b = road[i], road[i + 1]
        link("dash", ((a[0] * .65 + b[0] * .35), -.275, Z0 + a[1] * .65 + b[1] * .35), ((a[0] * .35 + b[0] * .65), -.275, Z0 + a[1] * .35 + b[1] * .65), .014, P("mar"))
    hole(0, Z0 + .92, .17, ch)
    box("bridge", (-.02, -.25, Z0 + .42), (.52, .06, .1), P("wal"))
    jack(-.56, Z0 + .24, ch, -.24)
    neck(Z0 + 1.1, 3.36, .29, red, P("dwal"), ch, y=-.25, dots=P("cream"))
    slab([(-.17, 3.34), (.17, 3.34), (.25, 3.54), (.27, 4.04), (.02, 3.92), (-.25, 4.14), (-.25, 3.54)], .12, red, -.14, "head")
    pegs((3.6, 3.75, 3.9), .3, ch, y=-.14)
    wires(4, .22, Z0 + .42, 3.4, ch, -.3)
    stand()


def acoustic_hall():  # Twin Harbor: two holes with rings of light, twelve strings
    wal, ch, led = P("wal"), chrome(), glow("warm")
    o = smooth(up(JUMBO), 2)
    box_body(o, P("char"), wal)
    for x in (-.6, -.36, .56):
        box("grain", (x, -.246, Z0 + .5), (.03, .012, .5), P("dwal"))
    hole(-.36, Z0 + 1.28, .15, led)
    hole(.4, Z0 + .66, .24, led)
    box("bridge", (0, -.25, Z0 + .34), (.5, .06, .1), P("dwal"))
    jack(-.58, Z0 + .22, ch, -.24)
    neck(Z0 + 1.1, 3.36, .31, wal, P("char"), ch, y=-.25, dots=led, at=(1, 2, 3, 4, 5, 6))
    slab([(-.18, 3.34), (.18, 3.34), (.28, 3.5), (.32, 4.14), (-.24, 4.08), (-.28, 3.5)], .12, wal, -.14, "head")
    for s in (-1, 1):
        box("slot", (s * .09, -.21, 3.78), (.07, .02, .36), P("char"))
    pegs((3.54, 3.68, 3.82, 3.96), .34, ch, y=-.14, r=.026)
    wires(6, .24, Z0 + .34, 3.4, ch, -.3)
    stand()


def acoustic_arena():  # Trellis: a lattice for a top, light inside
    wal, tan, led, ch = P("wal"), P("tan"), glow("cyan"), chrome()
    k = 1.2
    o = smooth(up(JUMBO, Z0, 0, k, 1.1), 2)
    slab(o, .08, P("char"), .2, "back")
    edge(o, .1, wal, .02, n="frame")
    edge(o, .035, ch, -.16, n="hrim")
    edge(inset(o, .13), .05, led, .04, n="ledf")
    inside = inset(o, .1)
    for d in (-1, 1):  # the lattice, cut off where the body ends
        for i in range(-5, 7):
            c = i * .36
            hits = []
            for (x0, z0), (x1, z1) in zip(inside, inside[1:] + inside[:1]):
                f0, f1 = (z0 - Z0 - 1.0) - d * x0 - c, (z1 - Z0 - 1.0) - d * x1 - c
                if f0 * f1 < 0:
                    t = f0 / (f0 - f1)
                    hits.append((x0 + (x1 - x0) * t, z0 + (z1 - z0) * t))
            hits.sort()
            for a, b in zip(hits[::2], hits[1::2]):
                if (a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2 > .02:
                    link("lat", (a[0], -.12 + d * .012, a[1]), (b[0], -.12 + d * .012, b[1]), .026, tan)
    box("spine", (0, -.13, Z0 + .86), (.32, .1, 1.7), wal)
    box("bridge", (0, -.2, Z0 + .5), (.46, .06, .1), P("dwal"))
    jack(-.6, Z0 + .16, ch, -.14)
    neck(Z0 + 1.5, 4.24, .31, wal, P("dwal"), ch, y=-.2, nf=9, dots=led, at=(2, 4, 6, 8))
    slab([(-.2, 4.22), (.2, 4.22), (.33, 4.44), (.31, 4.94), (0, 5.12), (-.31, 4.94), (-.33, 4.44)], .12, wal, -.1, "head")
    for z in (4.58, 4.82):
        box("win", (0, -.17, z), (.26, .03, .17), led)
    pegs((4.5, 4.68, 4.86), .38, ch, y=-.1)
    wires(4, .22, Z0 + .5, 4.28, ch, -.25)
    stand(ch, .5, 1.2)


def acoustic_headliner():  # Grand Atelier: a harp guitar with a second arm
    white, g, dg, wal = P("white"), gold(), dgold(), P("wal")
    o = smooth(up(JUMBO, Z0, .06, 1.14, 1.02), 2)
    slab(o, .4, white)
    edge(o, .045, g, -.19, n="hrim")
    edge(o, .045, g, .19, n="hrim")
    arm = [(-.5, 1.7), (-.68, 2.3), (-.74, 2.9), (-.6, 3.5), (-.52, 4.1), (-.66, 4.44)]
    tube("arm", [(x, 0, z + .1) for x, z in arm], [.24, .2, .17, .15, .14, .16], white)
    for s in (-1, 1):
        tube("armr", [(x + s * r, -.1, z + .1) for (x, z), r in zip(arm, (.2, .17, .15, .13, .12, .13))], .03, g)
    ball("bead", (-.66, 0, 4.6), .15, g)
    for i in range(4):  # bass strings from the arm to the bridge
        link("wire", (-.6 - .05 * i, -.2, 4.3 - .3 * i), (-.26 - .05 * i, -.24, Z0 + .5), .01, g)
    link("tie", (-.52, -.05, 3.7), (-.14, -.1, 3.7), .04, g)
    cyl("rose", (.06, -.21, Z0 + .98), .28, .03, dg, axis="y")
    for i in range(4):
        with under(group("roseg", (.06, -.23, Z0 + .98), (0, 45 * i, 0))):
            box("ray", (0, 0, 0), (.09, .03, .46), g if i % 2 else white)
    ball("bead", (.06, -.24, Z0 + .98), .07, g, (1, .6, 1))
    box("bridge", (-.06, -.22, Z0 + .5), (.72, .06, .11), wal)
    for x in (-.24, 0, .24):
        box("dia", (x, -.21, Z0 + .3), (.08, .03, .08), g, (0, 45, 0))
    jack(.44, Z0 + .16, g, -.21, 14)
    neck(Z0 + 1.44, 4.24, .31, wal, P("dwal"), g, y=-.23, nf=9, dots=g, at=(2, 4, 6, 8))
    pts = []
    for i in range(10):
        q, a = (.44 if i % 2 == 0 else .22), math.pi * i / 5 + math.pi / 2
        pts.append((q * math.cos(a), 4.72 + q * math.sin(a)))
    slab(pts, .13, white, -.12, "head")
    box("headb", (0, -.12, 4.4), (.3, .13, .4), white)
    ball("bead", (0, -.2, 4.74), .08, g)
    pegs((4.42, 4.58), .24, g, y=-.12)
    wires(4, .22, Z0 + .5, 4.3, g, -.28)
    stand(g, .5, 1.2)


# ------------------------------------------------------------------ basses
def bass_stage():  # Freight: long and lopsided, a big bridge
    teal, ch, oak = P("teal"), chrome(), P("tan")
    o = smooth(up([(0, 0), (.4, .04), (.62, .34), (.56, .8), (.48, 1.12), (.7, 1.4), (.82, 1.66), (.56, 1.62), (.3, 1.44), (.14, 1.5),
                   (-.16, 1.7), (-.3, 2.2), (-.5, 2.42), (-.6, 2.2), (-.54, 1.6), (-.56, 1.1), (-.76, .64), (-.7, .22), (-.42, .02)]), 2)
    slab(o, .32, teal)
    box("strip", (0, -.155, Z0 + .8), (.34, .03, 1.5), oak)
    for z in (1.2, .86):
        pick(Z0 + z, P("char"), .44, .12, -.21)
    box("bridge", (0, -.21, Z0 + .42), (.5, .1, .34), ch)
    for i in range(4):
        box("sad", (-.15 + .1 * i, -.275, Z0 + .42), (.06, .04, .22), P("steel"))
    for x, z in ((.44, .66), (.42, .46), (.36, .26)):
        knob(x, Z0 + z, ch)
    jack(-.52, Z0 + .22, ch, -.19)
    neck(Z0 + 1.4, 4.5, .27, oak, P("wal"), ch, nf=9, dots=P("cream"))
    slab([(-.16, 4.48), (.16, 4.48), (.26, 4.64), (.24, 5.02), (-.04, 5.2), (-.3, 5.06), (-.14, 4.94), (-.26, 4.7)], .13, teal, -.06, "head")
    pegs((4.7, 4.92), .3, ch, r=.045, long=.18)
    wires(4, .22, Z0 + .5, 4.54, ch)
    stand(None, .5, 1.2)


def bass_hall():  # Archway: no head, two lit arches
    tom, ch, led = P("tom"), chrome(), glow("warm")
    o = smooth(up([(0, 0), (.42, .02), (.62, .24), (.58, .66), (.5, 1.0), (.62, 1.32), (.78, 1.6), (.62, 1.7), (.34, 1.44), (.14, 1.4),
                   (-.16, 1.5), (-.34, 1.8), (-.58, 1.96), (-.66, 1.7), (-.54, 1.2), (-.5, .9), (-.66, .56), (-.64, .2), (-.42, .02)]), 2)
    slab(o, .32, tom)
    for s in (-1, 1):
        x = s * .38
        slab(up([(x - .1, .16), (x + .1, .16), (x + .1, .62), (x, .76), (x - .1, .62)]), .02, P("char"), -.168, "well")
        tube("arch", [(x - .12, -.18, Z0 + .14), (x - .12, -.18, Z0 + .62), (x, -.18, Z0 + .78), (x + .12, -.18, Z0 + .62), (x + .12, -.18, Z0 + .14), (x - .12, -.18, Z0 + .14)], .032, led, curve=False)
    for z in (1.16, .86):
        pick(Z0 + z, P("char"), .42, .11, -.21)
    box("bridge", (0, -.21, Z0 + .36), (.36, .1, .34), ch)
    for i in range(4):
        cyl("tune", (-.13 + .087 * i, -.2, Z0 + .13), .034, .14, P("char"))
    for x, z in ((-.46, 1.5), (-.44, 1.32)):
        knob(x, Z0 + z, P("char"))
    jack(.56, Z0 + 1.44, ch, -.19)
    neck(Z0 + 1.34, 4.66, .27, tom, P("char"), ch, nf=9, dots=P("cream"), at=(2, 4, 6, 8))
    box("cap", (0, -.12, 4.74), (.34, .2, .18), ch)
    wires(4, .22, Z0 + .5, 4.68, ch)
    stand(None, .5, 1.2)


def bass_arena():  # Long Span: a suspension bridge
    white, led, navy, ch = P("white"), glow("cyan"), P("navy"), chrome()
    k = 1.18
    left = up([(-.18, .04), (-.6, .1), (-.78, .5), (-.6, 1.0), (-.62, 1.7), (-.46, 2.2), (-.22, 2.1), (-.18, 1.5)], Z0, 0, k)
    right = up([(.18, .0), (.56, .06), (.7, .5), (.66, 1.1), (.7, 1.44), (.44, 1.56), (.18, 1.34)], Z0, 0, k)
    for o in (left, right):
        edge(o, .085, white, 0, n="frame")
        edge(inset(o, .1), .04, led, -.02, n="ledf")
    slab(up([(-.19, 0), (.19, 0), (.2, 1.6), (-.2, 1.6)], Z0, 0, k), .3, navy, 0, "mid")
    box("tower", (0, -.06, Z0 + .98), (1.5, .09, .09), white)
    for s in (-1, 1):  # wires from the tower to the edge
        for i in range(5):
            a = rad(-62 + 31 * i)
            link("span", (s * .2, -.04, Z0 + .98 + .06 * (i - 2)), (s * (.24 + .58 * math.cos(a)), -.04, Z0 + .98 + .86 * math.sin(a)), .014, ch)
    for z in (1.46, 1.16):
        pick(Z0 + z, ch, .4, .11, -.19)
    box("bridge", (0, -.2, Z0 + .52), (.4, .1, .3), ch)
    knob(-.1, Z0 + .18, ch)
    knob(.1, Z0 + .18, ch)
    jack(.44, Z0 + .1, ch, -.12)
    neck(Z0 + 1.7, 5.56, .29, navy, P("graph"), ch, nf=11, dots=led, at=(2, 4, 6, 8, 10))
    slab([(-.18, 5.54), (.18, 5.54), (.3, 5.74), (.3, 6.2), (.14, 6.36), (-.14, 6.36), (-.3, 6.2), (-.3, 5.74)], .14, white, -.06, "head")
    box("win", (0, -.14, 5.96), (.15, .03, .4), led)
    pegs((5.78, 5.96, 6.14), .36, ch, r=.045, long=.18)
    wires(5, .24, Z0 + .6, 5.6, ch)
    stand(ch, .5, 1.4)


def bass_headliner():  # Grand Pillar: layers of wood and light, frets like a fan
    wal, g, led = P("wal"), gold(), glow("warm")
    k = 1.2
    o = smooth(up([(0, 0), (.42, .02), (.64, .26), (.6, .7), (.5, 1.04), (.66, 1.4), (.82, 1.7), (.6, 1.66), (.32, 1.42), (.14, 1.44),
                   (-.16, 1.56), (-.32, 1.96), (-.54, 2.2), (-.64, 2.0), (-.54, 1.4), (-.5, 1.0), (-.7, .6), (-.66, .22), (-.42, .02)], Z0, 0, k, 1.1), 2)
    slab(o, .32, wal)
    edge(o, .04, g, .1, n="hrim")
    edge(inset(o, .08), .035, led, -.16, n="ledf")
    slab(inset(o, .17), .05, M("maple", "#D9BE94"), -.17, "front")
    for s in (-1, 1):
        tube("arch", [(s * .42, -.2, Z0 + .3), (s * .42, -.2, Z0 + .74)], .05, led, curve=False)
    for z in (1.36, 1.02):
        pick(Z0 + z, g, .46, .1, -.22, 6)
    for i in range(6):
        box("bridge", (-.17 + .068 * i, -.23, Z0 + .5 + .02 * i), (.05, .08, .34), g)
    for x, z in ((.52, .72), (.5, .52)):
        knob(x, Z0 + z, g, y=-.22)
    jack(-.6, Z0 + .3, g, -.2)
    neck(Z0 + 1.66, 5.5, .33, wal, P("dwal"), g, nf=11, dots=led, at=(2, 4, 6, 8, 10), fan=1.6)
    head = [(-.2, 5.48), (.2, 5.48), (.34, 5.78), (.38, 6.28), (.18, 6.14), (0, 6.42), (-.18, 6.14), (-.38, 6.28), (-.34, 5.78)]
    slab(head, .14, wal, -.06, "head")
    edge(head, .03, g, -.06, n="hrim")
    box("dia", (0, -.15, 5.9), (.22, .04, .22), g, (0, 45, 0))
    pegs((5.72, 5.88, 6.04), .4, g, r=.045, long=.18)
    wires(6, .27, Z0 + .6, 5.54, g)
    stand(g, .5, 1.4)


# ------------------------------------------------------------------ violins
FIDDLE = [(0, 0), (.32, .02), (.5, .2), (.52, .44), (.36, .62), (.3, .8), (.38, .96), (.44, 1.18), (.34, 1.38), (0, 1.46),
          (-.34, 1.38), (-.44, 1.18), (-.38, .96), (-.3, .8), (-.36, .62), (-.52, .44), (-.5, .2), (-.32, .02)]


def fiddle(o, z1, wood, board, metal, tail, rest, strings=4, y=-.16, clip=None, bridge=None):
    """What all violins have: fingerboard, bridge, tailpiece, chin rest and the clip with the mic."""
    k = (z1 - Z0) / 3.26
    box("neckb", (0, y + .06, Z0 + 2.1 * k), (.15, .12, 1.4 * k), wood)
    box("board", (0, y - .04, Z0 + 1.86 * k), (.18, .05, 2.0 * k), board)
    box("vbridge", (0, y - .06, Z0 + .62 * k), (.34, .05, .1), bridge or P("tan"))
    slab([(-.07, Z0 + .12), (.07, Z0 + .12), (.12, Z0 + .46 * k), (-.12, Z0 + .46 * k)], .06, tail, y - .05, "tailp")
    cyl("chin", (-.4 * k, y - .06, Z0 + .26 * k), .19 * k, .08, rest, axis="y")
    box("jack", (.32 * k, y - .03, Z0 + .22 * k), (.16, .07, .13), clip or P("grey"), (0, 30, 0))
    for i in range(strings):
        t = i / (strings - 1) - .5
        link("wire", (t * .16, y - .1, Z0 + .4 * k), (t * .11, y - .05, Z0 + 2.88 * k), .008, metal)


def fholes(mat, k=1., y=-.158):
    for s in (-1, 1):
        tube("fh", [(s * .16, y, Z0 + .84 * k), (s * .23, y, Z0 + .74 * k), (s * .2, y, Z0 + .58 * k), (s * .27, y, Z0 + .48 * k)], .02, mat, curve=False)


def vpegs(z, mat, k=1., w=.14):
    for i, s in enumerate((-1, 1, -1, 1)):
        cyl("peg", (s * w, -.12, z + .09 * k * (i // 2)), .028, .16, mat, axis="x")


def violin_stand(mat=None):
    stand(mat, .36, .8)


def violin_club():  # First Chair: the classic, reddish
    red, dark = M("violinr", "#9A4632"), P("char")
    o = smooth(up(FIDDLE), 2)
    slab(o, .24, red)
    edge(o, .028, M("violind", "#6E2F22"), -.11, n="hrim")
    fholes(dark)
    fiddle(o, 3.6, red, dark, P("steel"), dark, dark)
    box("pegbox", (0, -.12, 3.3), (.15, .13, .3), red)
    ball("scroll", (0, -.12, 3.5), .12, red)
    vpegs(3.24, dark)
    violin_stand()


def violin_stage():  # Courtyard: black, a large scroll
    blk, tan, ch = P("char"), P("tan"), chrome()
    o = smooth(up(FIDDLE, Z0, 0, 1, 1.08), 2)
    slab(o, .24, blk)
    edge(inset(o, .05), .018, tan, -.125, n="hrim")
    edge(o, .022, tan, .02, n="hrim")
    fholes(tan)
    fiddle(o, 3.6, blk, P("graph"), ch, ch, blk)
    box("pegbox", (0, -.12, 3.26), (.15, .13, .26), blk)
    ring("scroll", (0, -.12, 3.5), .15, .05, blk, (90, 0, 0))
    ball("scr", (0, -.14, 3.5), .06, ch)
    vpegs(3.2, ch)
    violin_stand()


def violin_hall():  # Skylight: only the frame, lit
    ch, led, dark = chrome(), glow("cyan"), P("graph")
    o = smooth(up(FIDDLE), 2)
    edge(o, .06, ch, 0, n="frame")
    edge(inset(o, .06), .035, led, -.04, n="ledf")
    box("spine", (0, -.04, Z0 + .74), (.16, .14, 1.44), dark)
    box("rib", (0, -.04, Z0 + .8), (.66, .08, .07), ch)
    fiddle(o, 3.6, dark, P("char"), ch, ch, P("char"), clip=ch, bridge=ch)
    edge([(-.12, 3.2), (.12, 3.2), (.15, 3.56), (-.15, 3.56)], .035, ch, -.12, n="hrim")
    box("rib", (0, -.12, 3.38), (.24, .07, .05), ch)
    vpegs(3.28, ch, w=.2)
    violin_stand(ch)


def violin_arena():  # Fanfold: folded like a fan, light between the folds
    pearl, pearl2, led, navy, ch = M("pearl", "#EBDDD6"), M("pearl2", "#C9B3AE"), glow("pink"), P("navy"), chrome()
    k = 1.2
    o = smooth(up(FIDDLE, Z0, 0, k, k * 1.08), 3)
    slab(inset(o, .06), .1, led, .02, "inner")
    cx, cz = 0, Z0 + .66 * k
    n = 26
    for i in range(n):  # folds from the middle to the edge
        a = 2 * math.pi * (i + .5) / n
        d = Vector((math.cos(a), math.sin(a)))
        far = 0
        for (x0, z0), (x1, z1) in zip(o, o[1:] + o[:1]):
            e, f = Vector((x1 - x0, z1 - z0)), Vector((x0 - cx, z0 - cz))
            det = d.x * -e.y + e.x * d.y
            if abs(det) > 1e-9:
                t = (f.x * -e.y + e.x * f.y) / det
                u = (d.x * f.y - d.y * f.x) / det
                if 0 <= u <= 1 and t > far:
                    far = t
        wide = 2 * math.pi * far / n * .84
        with under(group("foldg", (cx, 0, cz), (0, -math.degrees(a), 0))):
            prism("fold", [(.06, .02), (far, wide / 2), (far, -wide / 2), (.06, -.02)], .24, pearl if i % 2 else pearl2, (0, -.02, 0), (0, 0, 0))
    box("spine", (0, -.12, Z0 + .8), (.2, .1, 1.6), navy)
    fiddle(o, 4.4, navy, P("graph"), ch, ch, navy, clip=ch, bridge=ch)
    slab([(-.1, 3.86), (.1, 3.86), (.19, 4.24), (-.19, 4.24)], .14, navy, -.12, "pegbox")
    for i in range(5):  # a small fan on top
        with under(group("fang", (0, -.12, 4.2), (0, -44 + 22 * i, 0))):
            prism("fan", [(-.03, 0), (.03, 0), (.075, .32), (-.075, .32)], .1, pearl if i % 2 else pearl2)
    vpegs(3.96, ch, 1.2, .2)
    violin_stand(ch)


def violin_headliner():  # Final Bow: a mosaic in gold, two scrolls
    navy, g, white, led, dwal = P("navy"), gold(), P("white"), glow("warm"), P("dwal")
    k = 1.2
    o = smooth(up(FIDDLE, Z0, 0, k, k * 1.08), 2)
    slab(o, .28, navy)
    edge(o, .035, g, -.12, n="hrim")
    edge(o, .035, g, .1, n="hrim")
    inside = inset(o, .1)

    def within(x, z):
        hit = False
        for (x0, z0), (x1, z1) in zip(inside, inside[1:] + inside[:1]):
            if (z0 > z) != (z1 > z) and x < (x1 - x0) * (z - z0) / (z1 - z0) + x0:
                hit = not hit
        return hit
    s = .235
    for i in range(-4, 5):  # the mosaic
        for j in range(0, 16):
            x, z = i * s + (s / 2 if j % 2 else 0), Z0 + .14 + j * s / 2 * 1.3
            if within(x, z) and (i * 2 + (j % 2) + j) % 3 != 0:
                box("tile", (x, -.146, z), (s * .74, .02, s * .74), g if (i + j) % 2 else white, (0, 45, 0))
    fholes(led, k, -.17)
    fiddle(o, 4.4, dwal, P("wal"), g, g, dwal, 5, -.19, g, g)
    box("pegbox", (0, -.12, 4.04), (.17, .14, .34), navy)
    for q in (-1, 1):
        ring("scroll", (q * .2, -.12, 4.28), .13, .05, g, (90, 0, 0))
        ball("bead", (q * .2, -.14, 4.28), .06, g)
    ball("bead", (0, -.12, 4.34), .08, white)
    vpegs(3.96, g, 1.2, .17)
    violin_stand(g)
