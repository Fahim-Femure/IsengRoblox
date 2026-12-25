"""Drum kits, vocal mics and saxophones that are sold for Cash (D57).

Design: Figma, page "Alat Musik Cash". Studs; x to the right as seen from the front, the front is -Y, the floor z = 0.
"""
from lib import *
from strings import C, P, chrome, dgold, edge, glow, gold, slab


# ------------------------------------------------------------------ drums
def drum(x, y, z, r, h, shell, rim, rot=(0, 0, 0), skin=None, lugs=6, lug=None, lit=None):
    """One drum around its middle. Its skins are at the ends of its own z axis."""
    with under(group("drumg", (x, y, z), rot)):
        cyl("shell", (0, 0, 0), r, h, shell)
        for s in (-1, 1):
            cyl("skn", (0, 0, s * (h / 2 + .02)), r * .92, .04, skin or P("white"))
            cyl("hoopd", (0, 0, s * (h / 2 - .03)), r * 1.06, .08, rim)
        for i in range(lugs):
            a = 2 * math.pi * i / lugs + .3
            box("lugb", (math.cos(a) * r * 1.03, math.sin(a) * r * 1.03, 0), (.06, .06, h * .78), lug or rim, (0, 0, math.degrees(a)))
        if lit:
            ring("ledr", (0, 0, h / 2 + .03), r * .98, .045, lit)


def kick(x, y, z, r, h, shell, rim, skin=None, lit=None, lugs=8):
    drum(x, y, z, r, h, shell, rim, (90, 0, 0), skin, lugs, None, lit)


def cymbal(x, y, z, r, mat, pole, foot=None, tilt=(10, 0, 0)):
    with under(group("cymg", (x, y, z), tilt)):
        cyl("cyb", (0, 0, 0), r, .045, mat)
        cyl("cyc", (0, 0, .04), r * .3, .06, mat)
        cyl("nutb", (0, 0, .1), .045, .1, P("char"))
    link("cympole", (x, y, foot or .05), (x, y, z), .035, pole)


def tripod(x, y, r, high, mat):
    for i in range(3):
        a = rad(90 + 120 * i)
        link("leg", (x, y, high), (x + r * math.cos(a), y + r * math.sin(a), .04), .032, mat)


def sockets(x, y, mat=None, face=None):
    """The box the three mic cables go to."""
    box("jack", (x, y, .2), (.72, .34, .4), mat or P("char"), (-14, 0, 0))
    box("jackf", (x, y - .18, .22), (.6, .03, .28), face or P("grey"), (-14, 0, 0))


def drums_stage():  # Corner Kit: five drums of maple, two cymbals
    maple, ch, w = M("maple2", "#B9793F"), chrome(), P("white")
    brass = M("cymbal", "#D9A94E", .3, .9)
    kick(0, .1, 1.15, 1.08, 1.3, maple, ch)
    ring("ringk", (0, -.6, 1.15), .56, .05, P("wal"), (90, 0, 0))
    cyl("ringm", (0, -.6, 1.15), .12, .05, P("wal"), axis="y")
    for s in (-1, 1):
        link("spur", (s * .9, -.3, .9), (s * 1.24, -.62, .04), .035, ch)
        drum(s * .56, .1, 2.62, .5, .52, maple, ch, (16, 0, 0))
        link("post", (s * .3, .2, 2.0), (s * .5, .2, 2.5), .05, ch)
    drum(-1.72, .2, 1.3, .68, .92, maple, ch)
    for i in range(3):
        a = rad(90 + 120 * i)
        link("leg", (-1.72 + .7 * math.cos(a), .2 + .7 * math.sin(a), 1.2), (-1.72 + .74 * math.cos(a), .2 + .74 * math.sin(a), .04), .035, ch)
    drum(1.72, -.1, 1.52, .58, .36, maple, ch)
    link("post", (1.72, -.1, .5), (1.72, -.1, 1.4), .05, ch)
    tripod(1.72, -.1, .5, .72, ch)
    for x, y in ((-2.0, 1.0), (2.1, .9)):
        cymbal(x, y, 3.92, .86, brass, ch)
        tripod(x, y, .5, .8, ch)
    sockets(1.24, -1.3)


def drums_hall():  # Road Rig: hangs from a curved rack
    red, ch, w, led = P("tom"), chrome(), P("white"), glow("warm")
    brass = M("cymbal", "#D9A94E", .3, .9)
    arc = [(2.5 * math.cos(rad(a)), .5, 3.1 * math.sin(rad(a)) + .1) for a in range(0, 181, 15)]
    tube("frame", arc, .1, ch, curve=False)
    for s in (-1, 1):
        box("foot", (s * 2.5, .5, .06), (.5, 1.1, .12), P("graph"))
        link("legs", (s * 2.5, .5, .1), (s * 2.34, .5, 1.2), .13, ch)
    kick(0, .0, 1.1, 1.02, 1.2, red, ch, P("graph"), led)
    ring("ringk", (0, -.64, 1.1), .4, .03, ch, (90, 0, 0))
    for s in (-1, 1):
        link("spur", (s * .85, -.3, .85), (s * 1.16, -.6, .04), .035, ch)
    drum(-.72, .0, 2.5, .5, .5, red, ch, (16, 0, 0))
    drum(.74, .0, 2.34, .54, .54, red, ch, (16, 0, 0))
    drum(-1.72, .05, 1.62, .62, .8, red, ch, (6, 0, 0))
    drum(1.72, .0, 1.44, .6, .42, red, ch, (6, 0, 0))
    for x, z in ((-.72, 2.6), (.74, 2.5), (-1.72, 1.9), (1.72, 1.6)):
        top = 3.1 * math.sqrt(max(0, 1 - (x / 2.5) ** 2)) + .1
        link("hang", (x, .5, top), (x, .42, z), .05, ch)
        box("clamp", (x, .5, top), (.22, .26, .2), P("char"))
    for x in (-1.5, 1.6):
        top = 3.1 * math.sqrt(1 - (x / 2.5) ** 2) + .1
        cymbal(x, .6, 4.0, .84, brass, ch, top)
    sockets(1.2, -1.2)


def drums_arena():  # Full House: two kicks, a gong, clear and lit
    clear, led, ch, navy = M("acryl", "#F2A8D8", .1, 0, alpha=.6), glow("pink"), chrome(), P("navy")
    brass, bronze = M("cymbal", "#D9A94E", .3, .9), M("gongm", "#A8672E", .35, .8)
    for s in (-1, 1):
        kick(s * 1.12, .0, 1.16, 1.08, 1.2, clear, ch, clear)
        cyl("core", (s * 1.12, .1, 1.16), .5, .7, led, axis="y")
        link("spur", (s * 2.0, -.3, .8), (s * 2.34, -.6, .04), .035, ch)
    for i in range(4):
        x = -1.62 + i * 1.08
        drum(x, .0, 2.72, .5, .46, clear, ch, (18, 0, 0), None, 4)
        cyl("core", (x, .0, 2.72), .3, .3, led, (18, 0, 0))
    link("bar", (-2.3, .34, 2.6), (2.3, .34, 2.6), .06, ch)
    for s in (-1, 1):
        link("rack", (s * 2.3, .34, .06), (s * 2.3, .34, 2.7), .08, ch)
        box("foot", (s * 2.3, .34, .06), (.3, .9, .12), P("graph"))
        link("gongp", (s * 1.62, 1.3, .06), (s * 1.62, 1.3, 5.2), .1, navy)
        box("foot", (s * 1.62, 1.3, .06), (.34, .8, .12), navy)
        link("rope", (s * .5, 1.3, 5.2), (s * .4, 1.24, 4.66), .02, ch)
        cymbal(s * 2.5, .5, 4.1, .84, brass, ch, 2.6)
    link("gongb", (-1.86, 1.3, 5.2), (1.86, 1.3, 5.2), .12, navy)
    cyl("gong", (0, 1.2, 3.8), 1.3, .12, bronze, axis="y")
    cyl("gongc", (0, 1.1, 3.8), .86, .06, brass, axis="y")
    cyl("gongc", (0, 1.05, 3.8), .34, .08, bronze, axis="y")
    sockets(2.0, -1.24)


def drums_headliner():  # Grand Parade: on a stage of its own, with bells
    g, dg, w, navy, led = gold(), dgold(), P("white"), P("navy"), glow("warm")
    brass = M("cymbal", "#D9A94E", .3, .9)
    for r, z, h, m in ((1.0, .1, .2, navy), (.985, .24, .1, g), (.97, .36, .16, w)):  # an oval stage in steps
        prism("deck", [(3.5 * r * math.cos(rad(a)), 1.9 * r * math.sin(rad(a))) for a in range(0, 360, 30)], h, m, (0, .1, z), (90, 0, 0))
    T = .44
    kick(0, -.2, T + 1.06, 1.0, 1.2, g, navy, dg)
    for i in range(8):
        a = rad(45 * i)
        with under(group("petg", (.52 * math.cos(a), -.86, T + 1.06 + .52 * math.sin(a)), (0, -45 * i, 0))):
            box("petb", (0, 0, 0), (.28, .05, .28), w, (0, 45, 0))
    ball("gem", (0, -.9, T + 1.06), .16, led, (1, .6, 1))
    for i, a in enumerate((158, 120, 60, 22)):  # toms in a bow
        x, y = 1.5 * math.cos(rad(a)), .1 + .55 * math.sin(rad(a))
        drum(x, y, T + 2.5 + (.24 if i in (1, 2) else 0), .44, .44, g, navy, (16, 0, 0), None, 4)
        link("post", (x, y + .2, T), (x, y + .2, T + 2.3), .05, g)
    for s in (-1, 1):
        drum(s * 2.2, -.1, T + (1.5 if s < 0 else 1.1), .6, .8 if s < 0 else .5, g, navy, (4, 0, 0), None, 6)
        for i in range(3):
            q = rad(90 + 120 * i)
            link("leg", (s * 2.2 + .5 * math.cos(q), -.1 + .5 * math.sin(q), T + 1.0), (s * 2.2 + .5 * math.cos(q), -.1 + .5 * math.sin(q), T), .045, g)
        cymbal(s * 2.56, .7, T + 3.5, .8, brass, g, T)
    top = [(-2.0, 1.4, T + 2.7), (-1.7, 1.4, T + 3.5), (-.9, 1.4, T + 4.1), (0, 1.4, T + 4.5), (.9, 1.4, T + 4.1), (1.7, 1.4, T + 3.5), (2.0, 1.4, T + 2.7)]
    tube("frame", top, .09, g, curve=False)
    for s in (-1, 1):
        link("post", (s * 2.0, 1.4, T), (s * 2.0, 1.4, T + 2.7), .08, g)
    for i in range(9):  # tubular bells
        x = -1.6 + .4 * i
        z = T + 4.38 - .56 * abs(x) - .12 * (abs(x) > 1.2)
        link("bell", (x, 1.4, z), (x, 1.4, T + 1.5 + .14 * abs(i - 4)), .06, g if i % 2 else brass)
    lathe("drop", [(.1, 0), (.14, .1), (.05, .34)], w, (0, 1.4, T + 4.5))
    sockets(1.36, -1.3, navy, g)


# ------------------------------------------------------------------ vocal mics
def mic_stage():  # Ring Leader: a capsule on springs in a ring
    ch, tom, graph = chrome(), P("tom"), P("graph")
    z = 5.0
    ring("ringo", (0, 0, z), .56, .075, ch, (90, 0, 0))
    ring("ringi", (0, 0, z), .46, .04, tom, (90, 0, 0))
    cyl("caps", (0, 0, z), .27, .3, tom, axis="y")
    cyl("grille", (0, -.16, z), .22, .06, P("steel"), axis="y")
    for k in (-.09, 0, .09):
        box("mesh", (k, -.2, z), (.022, .02, .36), graph)
        box("mesh", (0, -.2, z + k), (.36, .02, .022), graph)
    for a in (45, 135, 225, 315):
        c, s = math.cos(rad(a)), math.sin(rad(a))
        link("spring", (.26 * c, 0, z + .26 * s), (.46 * c, 0, z + .46 * s), .028, ch)
    box("neckb", (0, 0, z - .7), (.2, .2, .26), graph)
    link("post", (0, 0, .2), (0, 0, z - .6), .05, ch)
    cyl("collar1", (0, 0, 2.6), .085, .24, graph)
    lathe("base", [(.66, 0), (.6, .08), (.12, .2)], graph, (0, 0, .02))


def mic_hall():  # Signal Tower: a tall tube with rings of light
    ch, graph, led = chrome(), P("graph"), glow("cyan")
    z = 3.4
    cyl("tubeg", (0, 0, z + .5), .24, 1.0, M("tealg", "#2A6E70"))
    for k in range(4):
        cyl("ledr", (0, 0, z + .14 + k * .25), .27, .06, led)
    cyl("cap", (0, 0, z - .02), .31, .1, ch)
    cyl("cap", (0, 0, z + 1.04), .31, .1, ch)
    lathe("head", [(.3, 0), (.3, .5), (.22, .72), (.06, .84)], graph, (0, 0, z + 1.1))
    for i in range(8):
        a = 2 * math.pi * i / 8
        link("mesh", (.31 * math.cos(a), .31 * math.sin(a), z + 1.1), (.31 * math.cos(a), .31 * math.sin(a), z + 1.62), .018, ch)
    for k in (.18, .36, .54):
        cyl("meshr", (0, 0, z + 1.1 + k), .32, .03, ch)
    link("tipm", (0, 0, z + 1.9), (0, 0, z + 2.3), .03, ch)
    link("post", (0, 0, .2), (0, 0, z), .05, ch)
    for i in range(5):
        a = rad(-90 + 72 * i)
        link("foot", (0, 0, .24), (.62 * math.cos(a), .62 * math.sin(a), .06), .05, ch)
    box("jack", (0, -.26, z + .1), (.18, .1, .16), graph)


def mic_arena():  # Follow Spot: looks like a stage light
    w, ch, led = P("white"), chrome(), glow("pink")
    z = 5.7
    cyl("body", (0, .16, z), .52, .6, w, axis="y")
    cyl("face", (0, -.18, z), .46, .1, led, axis="y")
    for k in (-.3, -.1, .1, .3):
        h = 2 * math.sqrt(.46 ** 2 - k * k)
        box("mesh", (k, -.25, z), (.028, .03, h), w)
        box("mesh", (0, -.25, z + k), (h, .03, .028), w)
    for i in range(4):  # the barn doors
        with under(group("doorg", (0, -.16, z), (0, 90 * i, 0))):
            with under(group("doorh", (0, 0, .52), (52, 0, 0))):
                prism("door", [(-.34, 0), (.34, 0), (.46, .44), (-.46, .44)], .04, w)
    for s in (-1, 1):
        tube("yoke", [(s * .62, .14, z), (s * .62, .14, z - .5), (s * .2, .1, z - .84), (0, .1, z - .84)], .05, ch, curve=False)
        cyl("bolt", (s * .62, .14, z), .1, .12, P("navy"), axis="x")
    link("post", (0, .1, 1.1), (0, .1, z - .84), .06, w)
    for q in (z - 1.1, 2.9):
        cyl("collar1", (0, .1, q), .1, .22, ch)
    for i in range(3):
        a = rad(-90 + 120 * i)
        link("leg", (0, .1, 1.2), (.7 * math.cos(a), .1 + .7 * math.sin(a), .08), .06, w)
        ball("footb", (.7 * math.cos(a), .1 + .7 * math.sin(a), .08), .08, ch)


def mic_headliner():  # First Voice: a crystal in a golden cage
    g, dg, w, led = gold(), dgold(), P("white"), M("cryst", "#FFE3C0", e=1.)
    z = 5.5
    lathe("cr", [(.04, -.56), (.3, -.06), (.34, .06), (.22, .34), (.04, .6)], led, (0, 0, z))
    for i in range(6):
        a = 2 * math.pi * i / 6 + .26
        c, s = math.cos(a), math.sin(a)
        tube("cagb", [(.2 * c, .2 * s, z - .74), (.52 * c, .52 * s, z - .2), (.52 * c, .52 * s, z + .24), (.1 * c, .1 * s, z + .84)], .04, g, curve=False)
    ring("cagr", (0, 0, z), .54, .035, g)
    lathe("cup", [(.1, 0), (.24, .2), (.34, .3)], dg, (0, 0, z - 1.0))
    lathe("crown", [(.14, 0), (.16, .12), (.04, .4)], g, (0, 0, z + .82))
    link("post", (0, 0, .5), (0, 0, z - 1.0), .055, g)
    for q, m in ((4.1, dg), (3.4, g), (2.6, P("navy")), (1.8, g)):
        cyl("knot", (0, 0, q), .13, .08, m)
        cyl("knotb", (0, 0, q), .09, .2, m)
    lathe("foot", [(.34, 0), (.2, .2), (.08, .5)], g, (0, 0, .42))
    cyl("marb", (0, 0, .1), .68, .2, w)
    cyl("marbr", (0, 0, .24), .58, .08, g)
    cyl("marb", (0, 0, .34), .52, .14, w)


# ------------------------------------------------------------------ saxophones
def cups(points, r, body, pearl, y=-.2, lit=None):
    for i, (x, z) in enumerate(points):
        cyl("cupb", (x, y, z), r, .07, body, axis="y")
        cyl("pearlb", (x, y - .045, z), r * .66, .04, lit if lit and i % 2 == 0 else pearl, axis="y")


def sax_stand(mat, z=.5, y=.1):
    for i in range(3):
        a = rad(90 + 120 * i)
        link("leg", (0, y, z), (.5 * math.cos(a), y + .34 * math.sin(a), .04), .035, mat)
    link("post", (0, y + .12, z - .1), (0, y + .12, z + .9), .035, mat)


def horn(k, body, keysm, pearl, mouth, bell_in, n=6, big=1., dx=0., lit=None, band=None, tall=1.):
    """The usual curved saxophone, `k` times as large. The bell opens to the right."""
    z0 = .42
    X = lambda x: x * k + dx
    Z = lambda z: z0 + z * k * (tall if z > 1.2 else 1)
    top = 3.0
    tube("bodyt", [(X(-.32), 0, Z(top)), (X(-.3), 0, Z(1.6)), (X(-.27), 0, Z(.62)), (X(-.12), 0, Z(.16)), (X(.18), 0, Z(.04)), (X(.42), 0, Z(.24)), (X(.5), 0, Z(.7))],
         [.09 * k, .13 * k, .19 * k, .22 * k, .24 * k, .25 * k, .24 * k], body, curve=False)
    with under(group("bellg", (X(.5), 0, Z(.66)), (6, 10, 0), k)):
        lathe("bel", [(.24, 0), (.28, .5), (.38, .84), (.52 * big, 1.08)], body)
        cyl("bellr", (0, 0, 1.1), .55 * big, .05, band or body)
        cyl("belli", (0, 0, 1.13), .47 * big, .03, bell_in)
    tube("neckt", [(X(-.32), 0, Z(top)), (X(-.34), 0, Z(top + .24)), (X(-.5), 0, Z(top + .4)), (X(-.78), 0, Z(top + .34))], [.08 * k, .075 * k, .065 * k, .06 * k], body, curve=False)
    link("mouthp", (X(-.74), 0, Z(top + .35)), (X(-1.04), 0, Z(top + .2)), .075 * k, mouth)
    cyl("col", (X(-.32), 0, Z(top - .06)), .125 * k, .08 * k, band or keysm)
    pts = [(X(-.31 + .008 * i), Z(top - .42 - i * (2.0 / n))) for i in range(n)]
    cups(pts, .1 * k, keysm, pearl, -.17 * k, lit)
    cups([(X(-.06), Z(.16)), (X(.36), Z(.42))], .125 * k, keysm, pearl, -.27 * k)
    link("rod", (X(-.17), -.14 * k, Z(top - .3)), (X(-.1), -.2 * k, Z(.6)), .018 * k, keysm)
    for q in (2.4, 1.7, 1.0):
        link("postk", (X(-.3), 0, Z(q)), (X(-.06), -.1 * k, Z(q)), .022 * k, keysm)
        link("postk", (X(-.3), 0, Z(q + .16)), (X(-.52), -.06 * k, Z(q + .16)), .022 * k, keysm)
    link("brace", (X(-.2), 0, Z(1.02)), (X(.4), 0, Z(1.02)), .03 * k, keysm)
    box("jack", (X(.48), -.3 * k, Z(1.16)), (.17, .08, .15), P("graph"))


def sax_club():  # Boardwalk: alto, matt brass
    brass, pearl = M("brassm", "#B98A45", .5, .7), P("tan")
    horn(.86, brass, M("brassd", "#94692F", .4, .8), pearl, P("char"), gold())
    sax_stand(P("char"))


def sax_stage():  # Late Show: a larger tenor in black
    g = gold()
    horn(1.0, P("char"), g, P("cream"), P("wal"), g, band=g, tall=1.06)
    sax_stand(P("graph"))


def sax_hall():  # Uptown: a straight soprano with rings of light
    ch, graph, led = chrome(), P("graph"), glow("cyan")
    lathe("bodyt", [(.24, 0), (.2, .5), (.1, 2.5)], graph, (0, 0, .7))
    lathe("bel", [(.56, 0), (.44, .08), (.28, .3), (.22, .5)], graph, (0, 0, .34))
    cyl("bellr", (0, 0, .35), .58, .05, ch)
    link("neckt", (0, 0, 3.2), (0, 0, 3.5), .08, ch)
    link("mouthp", (0, 0, 3.5), (0, 0, 4.0), .07, P("char"))
    cyl("col", (0, 0, 3.2), .12, .08, ch)
    for i in range(8):
        z, r = .98 + i * .27, .15 - .007 * i
        y = -.2 + .012 * i
        cyl("cupb", (0, y, z), r, .06, led, axis="y")
        cyl("cupc", (0, y - .04, z), r * .64, .04, graph, axis="y")
    for s in (-1, 1):
        link("rod", (s * .2, -.08, .9), (s * .13, -.06, 3.0), .02, ch)
        for q in (1.2, 2.0, 2.8):
            link("postk", (0, 0, q + s * .08), (s * .36, -.08, q + s * .08), .024, ch)
    box("jack", (.16, -.36, .6), (.17, .1, .15), P("char"))
    for i in range(3):
        a = rad(90 + 120 * i)
        link("leg", (0, 0, .4), (.5 * math.cos(a), .4 * math.sin(a), .04), .035, ch)


def sax_arena():  # Big Avenue: a baritone with a loop, the bell lit
    navy, ch, led = P("navy"), chrome(), glow("violet")
    horn(1.16, navy, ch, P("cream"), P("char"), led, 7, 1.1, lit=led, band=ch, tall=1.0)
    z = .42 + 3.42 * 1.16
    ring("loop", (.06, 0, z + .42), .34, .085, navy, (90, 0, 0))
    ring("loopr", (.06, 0, z + .42), .43, .03, ch, (90, 0, 0))
    link("tie", (-.37, 0, z - .3), (-.22, 0, z + .3), .09, navy)
    sax_stand(ch)


def sax_headliner():  # Grand Marquee: two bells, gold and pearl
    g, dg, w, pearl, led = gold(), dgold(), P("white"), M("pearlw", "#F6EFE6"), glow("warm")
    k, z0 = 1.2, .42
    Z = lambda z: z0 + z * k
    tube("bodyt", [(0, 0, Z(3.0)), (0, 0, Z(1.6)), (0, 0, Z(.4))], [.1 * k, .14 * k, .2 * k], g, curve=False)
    for s in (-1, 1):
        tube("bodyt", [(0, 0, Z(.5)), (s * .16, 0, Z(.1)), (s * .42, 0, Z(.1)), (s * .56, 0, Z(.4))], .2 * k, g, curve=False)
        with under(group("bellg", (s * .56 * k, 0, Z(.4)), (6, s * 8, 0), k)):
            cyl("band", (0, 0, .06), .27, .08, pearl)
            lathe("bel", [(.22, 0), (.25, .6), (.32, .98), (.42, 1.22)], g)
            cyl("bellr", (0, 0, 1.24), .45, .05, dg)
            cyl("belli", (0, 0, 1.27), .39, .03, pearl)
        cups([(s * .56 * k, Z(.62))], .14 * k, dg, pearl, -.3 * k)
        for q in (2.5, 1.9, 1.3):
            link("postk", (0, 0, Z(q)), (s * .26 * k, -.1, Z(q - .06 * s)), .028, w)
    tube("neckt", [(0, 0, Z(3.0)), (0, 0, Z(3.2)), (-.16, 0, Z(3.38)), (-.5, 0, Z(3.3))], [.085 * k, .08 * k, .07 * k], g, curve=False)
    link("mouthp", (-.48 * k * .86, 0, Z(3.32)), (-.86 * k * .86, 0, Z(3.18)), .08 * k, P("wal"))
    for q in (2.94, .92):
        cyl("col", (0, 0, Z(q)), .15 * k, .09, pearl)
    cups([(0, Z(2.66 - .3 * i)) for i in range(6)], .1 * k, dg, pearl, -.17 * k)
    lathe("gem", [(.06, 0), (.15, .04), (.02, .14)], led, (0, -.26, Z(.2)), (90, 0, 0))
    box("jack", (.56 * k, -.34 * k, Z(1.2)), (.17, .08, .15), w)
    sax_stand(dg)
