"""Synths, beat controllers, keyboards and pianos that are sold for Cash (D57).

Design: Figma, page "Alat Musik Cash". Studs; x to the right as seen from the front, the front is -Y, the floor z = 0. The
player stands behind (+Y) in the game, but the keys look at the street like the ones the game already has.
"""
from lib import *
from strings import C, P, chrome, dgold, edge, glow, gold, slab


def row(wide, deep, y, z, whites, mat=None, black=None, lit=None, rot=0):
    """A row of keys: one white bar, gaps, and the black ones. `lit`: which whites glow, and in what."""
    white, blk = mat or P("white"), black or P("char")
    k = wide / whites
    with under(group("rowg", (0, y, z), (rot, 0, 0))):
        box("wk", (0, 0, 0), (wide, deep, .12), white)
        for i in range(1, whites):
            box("gap", (-wide / 2 + k * i, 0, .055), (.022, deep, .02), P("grey"))
        for i in range(whites - 1):
            if i % 7 not in (2, 6):
                box("bk", (-wide / 2 + k * (i + 1), deep * .19, .1), (k * .56, deep * .62, .12), blk)
        for i in lit[0] if lit else ():
            box("lk", (-wide / 2 + k * (i + .5), -.01, .03), (k * .86, deep, .09), lit[1])


def dial(x, y, z, r, h, mat, cap=None, rot=(0, 0, 0)):
    with under(group("dialg", (x, y, z), rot)):
        cyl("knob", (0, 0, h / 2), r, h, mat)
        if cap:
            box("cap", (0, r * .4, h + .01), (r * .36, r, .02), cap)


def side(pts, x, wide, mat):
    """A side panel: outline in y and z."""
    prism("side", [(-y, z) for y, z in pts], wide, mat, (x, 0, 0), (0, 0, -90))


def plug(x, y, z, mat=None):
    box("jack", (x, y, z), (.5, .05, .16), mat or P("grey"))


# ------------------------------------------------------------------ synths
def synth_club():  # Weekender: small, wooden ends, eight knobs
    cream, oak, dark = P("cream"), P("oak"), P("char")
    box("body", (0, 0, 2.3), (2.9, 1.1, .34), cream)
    with under(group("panel", (0, .3, 2.56), (24, 0, 0))):
        box("panel", (0, 0, 0), (2.9, .56, .1), cream)
        for i in range(8):
            cyl("knob", (-1.18 + i * .337, 0, .1), .075, .12, P("tom") if i < 4 else P("teal"))
    row(2.8, .54, -.26, 2.5, 14)
    for s in (-1, 1):
        side([(-.6, 2.1), (.6, 2.1), (.6, 2.86), (.3, 2.86), (-.4, 2.62), (-.6, 2.5)], s * 1.51, .13, oak)
    plug(.7, -.56, 2.3)
    for y in (-.2, .2):
        for s in (-1, 1):
            link("leg", (-s * .74, y * s, .08), (s * .74, y * s, 2.12), .045, dark)
    for s in (-1, 1):
        link("foot", (s * .74, -.42, .06), (s * .74, .42, .06), .055, dark)
        link("foot", (s * .74, -.42, 2.1), (s * .74, .42, 2.1), .04, dark)


def synth_stage():  # Switchboard: a slanted board full of switches
    char, graph, wal, ch, w, tom = P("char"), P("graph"), P("wal"), chrome(), P("white"), P("tom")
    box("body", (0, 0, 2.08), (3.3, 1.2, .3), char)
    row(3.1, .56, -.28, 2.28, 16)
    with under(group("panel", (0, .3, 2.72), (62, 0, 0))):
        box("panel", (0, 0, 0), (3.2, 1.02, .1), graph)
        for j in range(2):
            for i in range(9):
                x = -1.4 + i * .35 + (.08 if j else 0)
                box("sw", (x, -.24 + j * .46, .07), (.17, .2, .06), w)
                box("swt", (x, -.2 + j * .46 + (.05 if (i * 3 + j) % 4 else -.06), .12), (.08, .08, .1), tom if (i * 5 + j * 3) % 7 == 0 else ch)
    for s in (-1, 1):
        side([(-.6, 1.92), (.66, 1.92), (.7, 3.24), (.44, 3.24), (.1, 2.5), (-.56, 2.4)], s * 1.7, .12, wal)
        for y in (-1, 1):
            link("leg", (s * 1.4, y * .3, 1.94), (s * 1.52, y * .62, .04), .05, ch)
        link("bar", (s * 1.48, -.5, .62), (s * 1.48, .5, .62), .03, ch)
    link("bar", (-1.48, 0, .62), (1.48, 0, .62), .035, ch)
    box("tip", (0, .56, 3.22), (3.3, .1, .08), ch)
    plug(.9, -.62, 2.08, ch)


def synth_hall():  # Control Tower: a screen that folds up, a stick
    char, graph, ch, led = P("char"), P("graph"), chrome(), glow("violet")
    base = [(-1.2, -.6), (1.2, -.6), (1.6, -.24), (1.6, .3), (1.3, .6), (-1.3, .6), (-1.6, .3), (-1.6, -.24)]
    prism("body", base, .3, char, (0, 0, 2.2), (-90, 0, 0))
    tube("trim", [(x, -y, 2.36) for x, y in base], .035, ch, closed=True, curve=False)
    tube("ledf", [(x * 1.01, -y * 1.01, 2.16) for x, y in base], .035, led, closed=True, curve=False)
    row(2.36, .5, -.24, 2.4, 14)
    for i in range(4):
        dial(-1.0 + i * .3, .22, 2.36, .07, .1, ch)
    for s in (-1, 1):
        link("arm", (s * .8, .4, 2.34), (s * .8, .5, 2.8), .05, ch)
    with under(group("panel", (0, .5, 3.02), (-10, 0, 0))):
        box("panel", (0, 0, 0), (2.5, .1, .74), char)
        for z in (-.37, .37):
            box("trimb", (0, -.01, z), (2.56, .13, .05), ch)
        for i, h in enumerate((.12, .24, .18, .34, .46, .38, .26, .2, .36, .28, .16, .1)):
            box("bar", (-1.05 + i * .19, -.06, -.28 + h / 2), (.1, .03, h), led)
    cyl("stickb", (1.32, -.1, 2.4), .16, .08, ch)
    link("stick", (1.32, -.1, 2.42), (1.36, -.12, 2.74), .035, ch)
    ball("stickt", (1.36, -.12, 2.8), .1, P("tom"))
    plug(.2, -.62, 2.2, ch)
    lathe("pillar", [(.34, 0), (.24, .3), (.2, 1.5), (.3, 1.96)], graph, (0, 0, .12))
    cyl("base", (0, 0, .08), .64, .16, char)
    cyl("baser", (0, 0, .17), .5, .04, ch)


def synth_arena():  # Wall of Dials: three walls of glowing dials
    char, white, ch, led = P("char"), P("white"), chrome(), glow("pink")
    box("body", (0, 0, 2.3), (3.4, 1.1, .34), char)
    box("bodyr", (0, -.56, 2.44), (3.42, .03, .05), led)
    row(3.2, .56, -.24, 2.52, 16, lit=((2, 7, 8, 12), led))
    for cx, cy, turn, cols, wide in ((-1.62, .26, 32, 3, .98), (0, .52, 0, 4, 1.44), (1.62, .26, -32, 3, .98)):
        with under(group("wall", (cx, cy, 3.36), (-8, 0, turn))):
            box("panel", (0, 0, 0), (wide, .1, 1.32), char)
            for z in (-.66, .66):
                box("trimb", (0, 0, z), (wide, .14, .04), ch)
            for i in range(cols):
                for j in range(4):
                    x, z = (i - (cols - 1) / 2) * .32, (j - 1.5) * .3
                    cyl("dial", (x, -.09, z), .1, .1, led, axis="y")
                    if (i + j) % 3 == 0:
                        cyl("dialc", (x, -.15, z), .055, .04, white, axis="y")
    for s in (-1, 1):
        prism("legp", [(-.5, 0), (.5, 0), (.3, 2.14), (-.3, 2.14)], .12, white, (s * 1.3, 0, 0), (0, 0, 90))
        box("foot", (s * 1.3, 0, .05), (.2, 1.1, .1), ch)
    link("bar", (-1.3, 0, .9), (1.3, 0, .9), .05, ch)
    plug(.9, -.56, 2.28, ch)


def gear(x, z, r, teeth, mat, hub, y=.2):
    with under(group("gearg", (x, y, z), (0, x * 40 % 30, 0))):
        cyl("gear", (0, 0, 0), r * .84, .08, mat, axis="y")
        for i in range(teeth // 2):
            box("tooth", (0, 0, 0), (2 * r, .08, r * .24), mat, (0, 180 / (teeth // 2) * i, 0))
        cyl("hub", (0, -.05, 0), r * .26, .06, hub, axis="y")


def synth_headliner():  # Grand Clockwork: brass wheels in a glass case
    navy, g, dg, led, glass, ruby = P("navy"), gold(), dgold(), glow("warm"), M("glass", "#DCE8EC", .1, 0, alpha=.25), P("tom")
    box("body", (0, 0, 2.1), (4.0, 1.4, .36), navy)
    for z in (1.93, 2.28):
        box("trimb", (0, 0, z), (4.08, 1.48, .05), g)
    row(3.7, .6, -.36, 2.34, 18)
    box("light", (0, .0, 2.33), (3.6, .1, .06), led)
    box("glass", (0, .12, 2.98), (3.3, .03, 1.24), glass)
    box("back", (0, .56, 2.98), (3.3, .05, 1.24), M("deep", "#2A2742"))
    for x, z, r, t in ((-1.2, 3.02, .46, 12), (-.46, 3.22, .34, 10), (.24, 2.84, .4, 12), (.98, 3.04, .5, 14), (-.42, 2.56, .2, 8), (1.42, 2.52, .2, 8)):
        gear(x, z, r, t, g if r > .35 else dg, ruby, .32)
    for x in (-1.72, 1.72):
        for y in (.1, .56):
            link("post", (x, y, 2.3), (x, y, 3.62), .055, g)
    for s in (-1, 1):  # the roof
        box("roof", (s * .98, .33, 3.76), (2.02, .84, .1), g, (0, s * 7, 0))
    box("eave", (0, -.06, 3.64), (3.7, .07, .1), dg)
    ball("stone", (0, -.12, 3.76), .12, led)
    for s in (-1, 1):
        for y in (-.5, .5):
            lathe("legt", [(.1, 0), (.15, .1), (.08, .2), (.07, .8), (.13, 1.0), (.08, 1.16), (.1, 1.9)], g, (s * 1.72, y, 0))
        link("bar", (s * 1.72, -.5, .5), (s * 1.72, .5, .5), .04, dg)
    link("bar", (-1.72, 0, .5), (1.72, 0, .5), .05, dg)
    plug(1.0, -.73, 2.1, g)


# ------------------------------------------------------------------ beat controllers
def beat_club():  # Pocket Grid: sixteen pads and a handle
    cream, dark = P("cream"), P("char")
    cols = [P("tan"), P("tom"), P("mar"), P("teal")]
    with under(group("top", (0, 0, 2.52), (38, 0, 0))):
        box("body", (0, 0, 0), (1.66, 1.5, .2), cream)
        for i in range(4):
            for j in range(4):
                box("pad", (-.57 + i * .38, -.52 + j * .35, .13), (.31, .28, .1), cols[(1, 2, 3, 0, 2, 3, 0, 1, 3, 0, 1, 2, 0, 1, 2, 3)[i + 4 * j]])
        link("hand", (-.5, .84, .1), (.5, .84, .1), .055, P("oak"))
        for s in (-1, 1):
            link("handp", (s * .5, .72, .02), (s * .5, .84, .1), .045, P("oak"))
        box("jack", (0, -.78, 0), (.4, .05, .14), P("grey"))
    link("post", (0, 0, .5), (0, 0, 2.5), .06, dark)
    for i in range(3):
        a = rad(-90 + 120 * i)
        link("leg", (0, 0, .62), (.62 * math.cos(a), .62 * math.sin(a), .05), .045, dark)


def beat_stage():  # Crosswalk: black and white like a crossing
    char, w, gr, ch, oak = P("char"), P("white"), P("grey"), chrome(), P("oak")
    with under(group("top", (0, 0, 2.42), (44, 0, 0))):
        box("body", (0, 0, 0), (2.3, 1.5, .18), char)
        for i in range(8):
            for j in range(4):
                box("pad", (-.98 + i * .21, -.5 + j * .27, .12), (.17, .22, .09), w if (i + j) % 2 else gr)
        for i in range(6):
            cyl("knob", (-.9 + i * .3, .62, .14), .06, .1, ch)
        for k in range(2):
            x = .78 + k * .2
            box("slot", (x, -.1, .1), (.03, .84, .02), gr)
            box("fader", (x, -.3 + k * .36, .15), (.14, .1, .1), ch)
        for s in (-1, 1):
            box("side", (s * 1.2, 0, .02), (.11, 1.6, .28), oak)
        box("jack", (0, -.78, 0), (.5, .05, .14), ch)
    for s in (-1, 1):
        link("leg", (s * .86, .1, 2.3), (s * .98, -.6, .05), .05, ch)
        link("leg", (s * .86, .2, 2.4), (s * .98, .6, .05), .05, ch)
        link("bar", (s * .98, -.6, .05), (s * .98, .6, .05), .05, ch)
    link("bar", (-.9, .32, 1.72), (.9, .32, 1.72), .04, ch)


def beat_hall():  # Revolving Door: two turntables
    teal, ch, led, char, graph = P("teal"), chrome(), glow("warm"), P("char"), P("graph")
    o = [(-1.0, -.62), (1.0, -.62), (1.24, -.38), (1.24, .38), (1.0, .62), (-1.0, .62), (-1.24, .38), (-1.24, -.38)]
    with under(group("top", (0, 0, 2.52), (24, 0, 0))):
        prism("body", o, .16, teal, (0, 0, .02), (-90, 0, 0))
        tube("trim", [(x, y, .08) for x, y in o], .04, ch, closed=True, curve=False)
        tube("ledf", [(x * 1.01, y * 1.01, -.04) for x, y in o], .045, led, closed=True, curve=False)
        for s in (-1, 1):
            cyl("plate", (s * .8, -.04, .13), .37, .06, char)
            cyl("groove", (s * .8, -.04, .165), .25, .02, graph)
            cyl("label", (s * .8, -.04, .18), .12, .02, P("steel"))
            box("fader", (s * .8, .48, .13), (.4, .05, .04), ch)
            box("fader", (s * .72, .48, .16), (.09, .13, .06), char)
        for i in range(3):
            for j in range(4):
                box("pad", (-.24 + i * .24, -.42 + j * .27, .14), (.2, .22, .08), P("white") if (i + j) % 2 else P("tan"))
        box("jack", (0, -.64, .02), (.44, .05, .12), P("grey"))
    lathe("pillar", [(.22, 0), (.17, .3), (.17, 2.2)], graph, (0, 0, .16))
    cyl("base", (0, 0, .09), .58, .18, char)
    cyl("baser", (0, 0, .19), .44, .04, ch)


def beat_arena():  # Hexhall: pads like a honeycomb on a dome
    white, led, ch, graph = P("white"), glow("violet"), chrome(), P("graph")
    hexa = [(1.24 * math.cos(rad(60 * i)), 1.24 * math.sin(rad(60 * i)) * .92) for i in range(6)]
    with under(group("top", (0, 0, 2.74), (26, 0, 0))):
        prism("body", hexa, .16, graph, (0, 0, 0), (-90, 0, 0))
        tube("trim", [(x, y, .08) for x, y in hexa], .045, ch, closed=True, curve=False)
        tube("ledf", [(x * 1.01, y * 1.01, -.06) for x, y in hexa], .05, led, closed=True, curve=False)
        for q in range(-2, 3):
            for r in range(-2, 3):
                if abs(q + r) <= 2:
                    x, y = .4 * (q + r / 2), .35 * r
                    d = x * x + y * y
                    mat = white if (q - r) % 3 == 1 and d > .01 else led
                    cyl("pad", (x, y, .2 - .1 * d), .19, .12, mat)
        box("jack", (0, -1.08, 0), (.5, .05, .13), ch)
    cyl("hub", (0, 0, 2.36), .26, .36, led)
    cyl("hubr", (0, 0, 2.2), .3, .1, ch)
    for i in range(3):
        a = rad(-90 + 120 * i)
        link("leg", (.2 * math.cos(a), .2 * math.sin(a), 2.3), (.5 * math.cos(a), .5 * math.sin(a), 1.3), .085, white)
        link("leg", (.5 * math.cos(a), .5 * math.sin(a), 1.3), (.95 * math.cos(a), .95 * math.sin(a), .08), .075, white)
        ball("foot", (.95 * math.cos(a), .95 * math.sin(a), .08), .1, ch)


def beat_headliner():  # Round Table: a ring of pads in gold and glass
    g, dg, white, led, navy = gold(), dgold(), P("white"), glow("warm"), P("navy")
    cyl("top", (0, 0, 2.72), 1.46, .22, g)
    cyl("topi", (0, 0, 2.84), 1.34, .03, dg)
    for n, r, w, d in ((12, 1.08, .46, .38), (7, .62, .44, .32)):
        for i in range(n):
            a = 2 * math.pi * i / n
            box("pad", (r * math.cos(a), r * math.sin(a), 2.88), (d, w, .09), [white, g, P("cream")][i % 3], (0, 0, math.degrees(a)))
    cyl("ringl", (0, 0, 2.89), .36, .05, led)
    lathe("gem", [(.24, 0), (.26, .1), (.1, .24)], white, (0, 0, 2.9))
    cyl("gemr", (0, 0, 2.93), .3, .06, g)
    lathe("stem", [(.76, 0), (.5, .24), (.26, .5), (.2, .9), (.24, 1.2), (.36, 1.5), (.2, 1.8), (.34, 2.46)], g, (0, 0, .16))
    cyl("band", (0, 0, 1.2), .23, .3, navy)
    for i in range(4):
        a = rad(45 + 90 * i)
        c, s = math.cos(a), math.sin(a)
        tube("strut", [(1.2 * c, 1.2 * s, 2.62), (.78 * c, .78 * s, 1.56), (.98 * c, .98 * s, .86), (.7 * c, .7 * s, .3)], .055, g, curve=False)
    cyl("base", (0, 0, .1), 1.0, .2, navy)
    cyl("baser", (0, 0, .21), .9, .05, g)
    box("jack", (0, -1.46, 2.72), (.5, .08, .16), dg)


# ------------------------------------------------------------------ keyboards
def keys_stage():  # Second Set: two rows
    char, w, wal, ch = P("char"), P("white"), P("wal"), chrome()
    box("body", (0, 0, 2.1), (3.9, 1.3, .24), char)
    row(3.7, .56, -.34, 2.28, 18)
    box("body", (0, .3, 2.42), (3.8, .7, .3), char)
    row(3.7, .5, .2, 2.62, 18)
    with under(group("panel", (0, .5, 2.86), (56, 0, 0))):
        box("panel", (0, 0, 0), (3.8, .5, .08), w)
        for i in range(9):
            cyl("knob", (-1.7 + i * .24, 0, .08), .07, .1, P("grey"))
        for i in range(5):
            box("pad", (.66 + i * .22, 0, .07), (.17, .24, .07), [P("tom"), P("mar"), P("cream"), P("tan"), P("tom")][i])
    for s in (-1, 1):
        side([(-.68, 1.96), (.66, 1.96), (.72, 3.1), (.5, 3.1), (.2, 2.7), (-.6, 2.44)], s * 1.98, .12, wal)
        link("leg", (s * 1.6, -.3, 1.98), (s * 1.6, .56, .05), .05, ch)
        link("leg", (s * 1.6, .3, 1.98), (s * 1.6, -.56, .05), .05, ch)
        link("bar", (s * 1.6, -.56, .05), (s * 1.6, .56, .05), .05, ch)
    link("bar", (-1.6, 0, 1.02), (1.6, 0, 1.02), .035, ch)
    plug(1.0, -.67, 2.1, ch)


def keys_hall():  # Drawbridge: hangs from an arch
    char, tom, ch, led = P("char"), P("tom"), chrome(), glow("warm")
    box("body", (0, 0, 2.2), (4.0, 1.0, .3), char)
    for z in (2.06, 2.34):
        box("trimb", (0, 0, z), (4.04, 1.04, .03), ch)
    row(3.8, .54, -.18, 2.4, 18)
    for i in range(8):
        cyl("knob", (-1.1 + i * .3, .32, 2.42), .06, .12, ch)
    arc = [(1.5 * math.cos(rad(a)), .42, 2.3 + 1.16 * math.sin(rad(a))) for a in range(0, 181, 18)]
    tube("frame", arc, .13, tom, curve=False)
    tube("ledf", [(x * .9, y - .04, 2.3 + (z - 2.3) * .87) for x, y, z in arc], .045, led, curve=False)
    for i in range(1, 6):
        x = -1.35 + i * .45
        link("rope", (x, .42, 2.36), (x, .42, 2.3 + 1.02 * math.sqrt(max(.01, 1 - (x / 1.36) ** 2))), .014, ch)
    for s in (-1, 1):
        tube("legf", [(s * 1.5, .36, 2.1), (s * 1.62, .4, 1.1), (s * 1.6, .42, .08)], .12, tom, curve=False)
        link("leg", (s * 1.6, -.2, 2.08), (s * 1.72, -.44, .08), .07, ch)
        box("foot", (s * 1.66, 0, .05), (.46, 1.24, .1), char)
    plug(1.1, -.52, 2.2, ch)


def keys_arena():  # Wraparound: bends towards the player
    white, graph, ch, led = P("white"), P("graph"), chrome(), glow("cyan")
    R, n, half = 4.4, 7, 33
    for i in range(n):  # pieces of a curve whose middle lies in front
        a = rad(-half + (i + .5) * 2 * half / n)
        x, y = R * math.sin(a), R * math.cos(a) - R + .5
        wide = 2 * R * math.tan(rad(half / n)) * 1.03
        with under(group("piece", (x, y, 2.3), (0, 0, -math.degrees(a)))):
            box("body", (0, 0, 0), (wide, 1.0, .26), white)
            box("ledb", (0, -.52, -.06), (wide, .05, .07), led)
            box("panel", (0, .36, .27), (wide, .3, .3), graph)
            box("ledb", (0, .2, .3), (wide, .04, .1), led)
            box("wk", (0, -.16, .17), (wide * .98, .62, .1), white)
            for k in range(3):
                q = (k - 1) * wide / 3
                box("gap", (q + wide / 6, -.16, .215), (.022, .62, .02), P("grey"))
                if (i * 3 + k) % 7 not in (2, 6):
                    box("bk", (q + wide / 6, -.04, .26), (wide / 3 * .5, .38, .12), P("char"))
            if i % 2 == 0:
                cyl("knob", (0, .36, .46), .065, .1, ch)
    for s in (-1, 1):
        tube("leg", [(s * 1.2, .3, 2.2), (s * 1.3, .36, 1.2), (s * 1.62, .1, .1)], .08, white, curve=False)
        link("leg", (s * 1.3, .36, 1.2), (s * 1.3, .56, .1), .07, white)
        for x, y in ((1.62, .1), (1.3, .56)):
            cyl("foot", (s * x, y, .05), .13, .1, ch)
    link("bar", (-1.28, .36, 1.3), (1.28, .36, 1.3), .06, white)
    plug(0, -.04, 2.24, ch)


def keys_headliner():  # Pipe Hall: a fan of golden pipes
    navy, g, dg, led = P("navy"), gold(), dgold(), glow("warm")
    box("back", (0, .52, 1.5), (4.6, .16, 2.4), navy)
    box("body", (0, 0, 2.1), (4.6, 1.2, .3), navy)
    box("trimb", (0, -.6, 1.98), (4.62, .05, .06), g)
    row(4.3, .52, -.32, 2.3, 20)
    box("body", (0, .26, 2.5), (4.6, .72, .36), navy)
    box("ledb", (0, -.11, 2.44), (4.3, .04, .06), led)
    row(4.3, .44, .16, 2.72, 20)
    box("body", (0, .46, 2.92), (4.6, .36, .44), navy)
    box("trimb", (0, .46, 3.16), (4.7, .46, .06), g)
    n = 13
    for i in range(n):
        a = -54 + 108 * i / (n - 1)
        h = .62 + .34 * math.cos(rad(a * 1.5))
        with under(group("pipeg", (1.62 * math.sin(rad(a)) * 1.12, .46, 3.12 + .1 * math.cos(rad(a))), (0, a * .62, 0))):
            cyl("pipe", (0, 0, h / 2), .1, h, g)
            cyl("pipet", (0, 0, h), .075, .03, dg)
            box("mouth", (0, -.1, .2), (.09, .02, .1), led)
    tube("band", [(2.0 * math.sin(rad(a)) * 1.0, .34, 3.2 + .42 * math.cos(rad(a))) for a in range(-54, 55, 18)], .04, g, curve=False)
    for s in (-1, 1):
        side([(-.62, 0), (.6, 0), (.6, 3.2), (.3, 3.2), (.1, 2.7), (-.62, 2.36), (-.62, 1.9), (-.36, 1.3), (-.5, .4)], s * 2.34, .12, navy)
        box("trimb", (s * 2.34, -.64, 2.16), (.16, .05, .44), g)
        box("foot", (s * 2.34, 0, .06), (.2, 1.3, .12), g)
    for x in (-1.2, 0, 1.2):  # shields on the front
        edge([(x - .28, 1.62), (x + .28, 1.62), (x + .28, 1.1), (x, .86), (x - .28, 1.1)], .05, g, .42, n="hrim")
        box("dia", (x, .43, 1.34), (.16, .04, .16), dg, (0, 45, 0))
    plug(1.3, -.62, 2.12, dg)


# ------------------------------------------------------------------ pianos
def piano_stage():  # Parlor: upright, carved panels
    wal, oak, dwal, ch = P("wal"), M("cherryw", "#8C5A34"), P("dwal"), P("steel")
    box("body", (0, .52, 2.02), (4.7, 1.0, 3.86), wal)
    box("top", (0, .5, 4.02), (4.96, 1.2, .16), dwal)
    box("plinth", (0, .5, .1), (4.9, 1.1, .2), dwal)
    for x, w in ((-1.56, 1.1), (0, 1.7), (1.56, 1.1)):
        box("panel", (x, .0, 3.22), (w, .05, 1.16), oak)
        edge([(x - w / 2, 2.64), (x + w / 2, 2.64), (x + w / 2, 3.8), (x - w / 2, 3.8)], .04, dwal, -.03, n="hrim")
    for x in (-1.56, 1.56):
        box("dia", (x, -.04, 3.22), (.36, .04, .36), dwal, (0, 45, 0))
    for i in range(7):  # a shell in the middle
        with under(group("shellg", (0, -.04, 2.96), (0, -66 + 22 * i, 0))):
            prism("shl", [(-.03, .06), (.03, .06), (.09, .5), (-.09, .5)], .05, dwal)
    for x in (-1.1, 1.1):
        box("panel", (x, .0, 1.1), (1.7, .05, 1.2), oak)
    box("bed", (0, -.36, 2.06), (4.6, .9, .26), wal)
    row(4.1, .54, -.5, 2.24, 20)
    box("fall", (0, -.08, 2.42), (4.2, .14, .24), dwal)
    for s in (-1, 1):
        box("cheek", (s * 2.22, -.38, 2.24), (.3, .94, .34), wal)
        tube("legc", [(s * 2.16, -.62, 1.96), (s * 2.16, -.5, 1.5), (s * 2.16, -.62, .8), (s * 2.16, -.62, .1)], [.17, .13, .1, .15], wal, curve=False)
        box("foot", (s * 2.16, -.3, .1), (.36, .96, .2), dwal)
    for x in (-.16, 0, .16):
        box("pedal", (x, -.12, .18), (.09, .3, .05), ch)
    plug(.9, -.83, 2.06, ch)


GRAND = [(-2.45, .0), (2.45, .0), (2.45, 1.05), (2.2, 1.7), (1.5, 2.1), (.9, 2.5), (.5, 3.1), (-.2, 3.56), (-1.2, 3.62), (-2.1, 3.3), (-2.45, 2.6)]
FRONT = -1.9  # y of the front edge


def grand(body, inner, trim, legs, lid, lit=None, keys_mat=None, strings=None, pedals=None, curved=None, posts=None, lid2=None):
    o = [(x, FRONT + .62 + y * .94) for x, y in (curved or GRAND)]
    prism("bodyg", [(x, -y) for x, y in o], .72, body, (0, 0, 2.3), (90, 0, 0))
    prism("inner", [(x * .93, -(y * .95 - .02)) for x, y in o], .03, inner, (0, 0, 2.68), (90, 0, 0))
    tube("trim", [(x, y, 2.68) for x, y in o], .05, trim, closed=True, curve=False)
    if lit:
        tube("ledf", [(x * .95, y * .955, 2.72) for x, y in o], .035, lit, closed=True, curve=False)
    box("bed", (0, FRONT + .34, 2.1), (4.9, .72, .28), body)
    row(4.3, .52, FRONT + .32, 2.32, 20, keys_mat)
    box("fall", (0, FRONT + .68, 2.44), (4.5, .1, .3), body)
    for s in (-1, 1):
        box("cheek", (s * 2.32, FRONT + .36, 2.3), (.3, .76, .36), body)
    for i in range(9):  # strings
        x = -1.9 + i * .44
        far = (2.9, 3.1, 3.1, 3.0, 2.6, 2.1, 1.7, 1.4, 1.0)[i]
        link("wire", (x, FRONT + .9, 2.74), (x + .1, FRONT + .62 + far * .94 - .16, 2.74), .02, strings or P("steel"))
    # the lid opens to the left, on a stick
    with under(group("lidg", (-2.45, 0, 2.76), (0, -34, 0))):
        prism("lid", [(x + 2.45, -y) for x, y in o], .07, lid, (0, 0, 0), (90, 0, 0))
    if lid2:
        with under(group("lidg", (-2.45, 0, 2.8), (0, -58, 0))):
            box("lid2", (.95, FRONT + 2.4, 0), (1.9, 2.0, .07), lid2)
    link("stick", (1.3, FRONT + 1.3, 2.72), (.66, FRONT + 1.5, 4.8), .045, posts or trim)
    legs()
    link("lyre", (-.12, FRONT + .9, 1.96), (-.12, FRONT + .8, .34), .035, trim)
    link("lyre", (.12, FRONT + .9, 1.96), (.12, FRONT + .8, .34), .035, trim)
    box("lyreb", (0, FRONT + .8, .3), (.56, .3, .1), pedals or trim)
    for x in (-.16, 0, .16):
        box("pedal", (x, FRONT + .56, .26), (.09, .3, .05), pedals or trim)
    box("jack", (1.0, FRONT - .04, 2.1), (.56, .06, .18), pedals or P("grey"))


LEGS = ((-2.1, FRONT + .5), (2.1, FRONT + .5), (-.9, FRONT + 3.5))


def piano_hall():  # Baby Grand: black, a line of light round the frame
    blk, ch = M("lacq", "#26252A", .2), chrome()

    def legs():
        for x, y in LEGS:
            lathe("leg", [(.12, 0), (.1, .3), (.2, 2.0)], blk, (x, y, 0))
            cyl("cap", (x, y, .08), .14, .16, ch)
    grand(blk, M("brass", "#A9824A", .4, .6), ch, legs, blk, glow("warm"), strings=gold())


def piano_arena():  # Glass Grand: clear, with strings of light
    glass, led, ch = M("glassb", "#CFE3E4", .1, 0, alpha=.45), glow("cyan"), chrome()

    def legs():
        for x, y in LEGS:
            prism("legp", [(-.28, 2.0), (.28, 2.0), (.12, 0), (-.12, 0)], .16, glass, (x, y, 0))
            box("cap", (x, y, .05), (.34, .3, .1), ch)
    grand(glass, M("deepg", "#7FD8D4", .3, 0, alpha=.6), ch, legs, glass, led, strings=led)
    box("ledb", (0, FRONT + .74, 2.6), (4.4, .05, .08), led)


def piano_headliner():  # Concert Palace: white, a lid in steps, feet of gold
    white, g, dg, navy = P("white"), gold(), dgold(), P("navy")
    curved = [(-2.45, .0), (2.45, .0), (2.45, .9), (2.3, 1.5), (1.86, 1.86), (1.5, 1.9), (1.3, 2.3), (1.0, 2.72), (.56, 2.86), (.3, 3.3), (-.3, 3.66), (-1.3, 3.7), (-2.1, 3.4), (-2.45, 2.7)]

    def legs():
        for x, y in LEGS:
            lathe("leg", [(.16, 0), (.22, .14), (.1, .34), (.1, .9), (.26, 1.4), (.14, 1.7), (.26, 1.98)], g, (x, y, 0))
    grand(white, navy, g, legs, M("lidw", "#EFE6D6"), glow("warm"), strings=g, pedals=dg, curved=curved, lid2=g)
    for i in range(3):  # a music stand like a crown
        edge([(-.86 + i * .86 - .36, 2.8), (-.86 + i * .86 + .36, 2.8), (-.86 + i * .86 + .4, 3.16), (-.86 + i * .86, 3.46), (-.86 + i * .86 - .4, 3.16)], .045, g, FRONT + .98, n="hrim")
    box("trimb", (0, FRONT - .03, 2.22), (4.94, .05, .05), g)
    for x in (-1.6, -.5, 1.9):
        box("dia", (x, FRONT - .04, 2.1), (.18, .04, .18), g, (0, 45, 0))
