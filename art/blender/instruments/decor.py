"""Decor for the studios, sold in the Music Store (D72): what hangs on a wall, lies on the floor or stands on it.

Studs; x to the right as seen from the front, the front is -Y, the floor (or the lower edge on a wall) z = 0. Around the
middle in depth. Nothing glows. Same palette and helpers as the instruments beside this file.
"""
from lib import *
from strings import P, chrome, dgold, gold, inset, slab, smooth

NAMES = ("setlist", "clock", "roadcase", "pick", "plant", "gigs", "keys", "disc", "shelf", "sofa", "spot", "rack")


# ------------------------------------------------------------------ on a wall
def decor_setlist():  # Set List: a slate board, chalk lines, half of them ticked off
    slate, oak, chalk = P("char"), P("oak"), P("white")
    box("slate", (0, .04, 1.7), (2.8, .12, 3.2), slate)
    for s in (-1, 1):
        box("fr", (s * 1.46, 0, 1.7), (.16, .26, 3.4), oak)
        box("fr", (0, 0, 1.7 + s * 1.62), (3.08, .26, .16), oak)
    box("head", (-.2, -.03, 2.92), (1.5, .03, .14), P("mar"))
    for i, w in enumerate((1.5, 1.1, 1.7, 1.3, .9, 1.5)):
        z = 2.52 - i * .38
        box("line", (-.72 + w / 2, -.03, z), (w, .03, .07), chalk)
        if i < 3:  # played already
            link("tick", (-1.16, -.04, z), (-1.08, -.04, z - .08), .022, P("teal"))
            link("tick", (-1.08, -.04, z - .08), (-.92, -.04, z + .12), .022, P("teal"))
        else:
            box("dot", (-1.04, -.03, z), (.09, .03, .09), chalk)
    box("tray", (0, -.12, .1), (1.6, .16, .07), oak)
    cyl("chalk", (-.3, -.12, .17), .035, .36, chalk, axis="x")
    cyl("chalk", (.25, -.12, .17), .035, .24, P("tom"), axis="x")


def decor_clock():  # Tempo Clock: a metronome for a wall that tells the time
    wal, dwal, cream, brass, char = P("wal"), P("dwal"), P("cream"), dgold(), P("char")
    slab([(-1.1, 0), (1.1, 0), (.62, 3.3), (-.62, 3.3)], .5, wal)
    slab([(-.9, .42), (.9, .42), (.54, 3.06), (-.54, 3.06)], .06, dwal, -.27)
    box("base", (0, 0, .1), (2.4, .6, .2), dwal)
    slab([(-.62, 3.3), (.62, 3.3), (.3, 3.56), (-.3, 3.56)], .5, dwal)
    cyl("dialr", (0, -.3, 1.24), .74, .06, brass, axis="y")
    cyl("dial", (0, -.33, 1.24), .65, .06, cream, axis="y")
    for i in range(12):
        a = rad(30 * i)
        box("mark", (.52 * math.sin(a), -.36, 1.24 + .52 * math.cos(a)), (.045, .02, .12 if i % 3 == 0 else .07), char, (0, 30 * i, 0))
    link("hand", (0, -.38, 1.24), (.2, -.38, 1.5), .03, char)
    link("hand", (0, -.39, 1.24), (-.3, -.39, 1.54), .022, P("tom"))
    link("arm", (0, -.34, 1.94), (.34, -.34, 3.0), .028, brass)
    box("weight", (.2, -.36, 2.56), (.26, .1, .2), brass, (0, 18, 0))


def decor_gigs():  # Gig Posters: three prints in a row, pinned to a rail
    rail, white = P("wal"), P("white")
    box("rail", (0, .02, 2.72), (5.0, .16, .12), rail)
    prints = ((-1.68, P("tom"), P("cream")), (0, P("navy"), P("mar")), (1.68, P("teal"), P("cream")))
    for k, (x, back, ink) in enumerate(prints):
        box("sheet", (x, .02, 1.3), (1.5, .08, 2.6), white)
        box("print", (x, -.03, 1.36), (1.34, .04, 2.3), back)
        if k == 0:  # a record
            cyl("art", (x, -.06, 1.56), .5, .03, P("char"), axis="y")
            cyl("art", (x, -.08, 1.56), .18, .03, ink, axis="y")
        elif k == 1:  # the sun over a wave
            cyl("art", (x, -.06, 1.72), .42, .03, ink, axis="y")
            for i in range(5):
                h = (.3, .6, .9, .5, .24)[i]
                box("bar", (x - .44 + i * .22, -.09, .56 + h / 2), (.13, .03, h), P("cream"))
        else:  # a pick
            slab([(x - .5, 2.0), (x + .5, 2.0), (x + .4, 1.5), (x, .94), (x - .4, 1.5)], .03, ink, -.065)
        for i in range(2):
            box("words", (x, -.06, .42 - i * .13), (1.0 - i * .3, .03, .06), ink)
        for s in (-1, 1):
            box("clip", (x + s * .5, -.06, 2.62), (.16, .14, .22), chrome())


def decor_disc():  # Gold Record: in a deep frame, with its plate
    char, cream, g, dg = P("char"), P("cream"), gold(), dgold()
    box("back", (0, .08, 1.6), (2.5, .1, 3.0), cream)
    for s in (-1, 1):
        box("fr", (s * 1.22, 0, 1.6), (.2, .32, 3.2), char)
        box("fr", (0, 0, 1.6 + s * 1.5), (2.24, .32, .2), char)
    cyl("disc", (0, .0, 1.92), .94, .06, g, axis="y")
    for r in (.8, .62):
        ring("groove", (0, -.03, 1.92), r, .014, dg, (90, 0, 0), seg=14)
    cyl("label", (0, -.03, 1.92), .34, .05, P("tom"), axis="y")
    cyl("hole", (0, -.06, 1.92), .05, .03, char, axis="y")
    box("plate", (0, .0, .56), (1.2, .05, .36), dg)
    for i in range(2):
        box("words", (0, -.035, .62 - i * .12), (.9 - i * .3, .02, .04), char)


def decor_shelf():  # Record Shelf: two boards of sleeves, one turned to the room
    oak, wal = P("oak"), P("wal")
    for z in (.08, 1.62):
        box("board", (0, 0, z), (4.6, 1.0, .14), oak)
        for s in (-1, 1):
            box("brac", (s * 1.9, .3, z - .16), (.12, .36, .24), wal)
    tints = [P(k) for k in ("tom", "cream", "teal", "navy", "mar", "brick", "tan", "graph", "rose")]
    x = -2.1
    for i in range(11):
        w, h = .1 + (i * 7 % 3) * .03, 1.12 + (i * 5 % 4) * .04
        box("sl", (x, .02, .15 + h / 2), (w, .86, h), tints[i % len(tints)], (0, 0 if i < 10 else 9, 0))
        x += w + .07
    box("front", (1.2, -.2, .78), (1.24, .06, 1.24), P("navy"), (-8, 0, 0))
    cyl("frontc", (1.2, -.245, .78), .42, .03, P("mar"), axis="y")
    x = -.1
    for i in range(10):
        w, h = .1 + (i * 5 % 3) * .03, 1.1 + (i * 3 % 4) * .05
        box("sl", (x, .02, 1.69 + h / 2), (w, .86, h), tints[(i * 2 + 3) % len(tints)])
        x += w + .07
    cyl("pot", (-1.5, 0, 1.9), .28, .42, P("brick"))
    for i in range(5):
        a = rad(72 * i)
        ball("leaf", (-1.5 + .2 * math.cos(a), .2 * math.sin(a), 2.32 + (i % 2) * .16), .2, M("leaf", "#66825A"), scale=(1, 1, 1.3))


# ------------------------------------------------------------------ on the floor, under everything
def decor_pick():  # Pick Rug
    out = smooth([(-2.7, 2.2), (0, 2.55), (2.7, 2.2), (2.75, 1.2), (1.5, -1.3), (.45, -2.5), (-.45, -2.5), (-1.5, -1.3), (-2.75, 1.2)], 1)
    for k, (by, h, mat) in enumerate(((0, .1, P("wal")), (.22, .13, P("mar")), (.75, .16, P("tom")), (.95, .18, P("cream")))):
        prism("rug", inset(out, by) if by else out, h, mat, (0, 0, h / 2), (-90, 0, 0))


def decor_keys():  # Piano Key Rug: an octave and a half to walk on
    box("rug", (0, 0, .05), (8.4, 3.2, .1), P("char"))
    for i in range(11):
        box("wk", (-3.75 + i * .75, 0, .07), (.69, 2.9, .12), P("white"))
    for i in range(10):
        if i % 7 not in (2, 6):
            box("bk", (-3.375 + i * .75, .55, .09), (.42, 1.8, .14), P("char"))
    for s in (-1, 1):
        box("hem", (s * 4.26, 0, .06), (.12, 3.2, .12), P("tom"))


# ------------------------------------------------------------------ standing
def decor_roadcase():  # Road Case: lid, ball corners, latches, stickers from the tour
    black, al, char = P("graph"), M("alu", "#C4BEB6", .3, .8), P("char")
    box("case", (0, 0, 1.4), (3.1, 2.1, 2.1), black)
    for z in (.36, 1.74, 1.84, 2.44):
        for s in (-1, 1):
            box("edge", (0, s * 1.06, z), (3.2, .08, .08), al)
            box("edge", (s * 1.56, 0, z), (.08, 2.16, .08), al)
    for x in (-1, 1):
        for y in (-1, 1):
            box("edge", (x * 1.56, y * 1.06, 1.4), (.1, .1, 2.1), al)
            cyl("wheel", (x * 1.2, y * .7, .17), .17, .14, char, axis="x")
    for x in (-.9, .9):
        box("latch", (x, -1.1, 1.78), (.34, .08, .42), al)
    box("grip", (0, -1.1, 1.0), (.8, .1, .3), al)
    box("stick", (-1.0, -1.08, .86), (.62, .04, .42), P("tom"), (0, 12, 0))
    box("stick", (1.02, -1.08, 1.12), (.5, .04, .5), P("mar"), (0, -9, 0))
    cyl("stick", (.96, -1.08, .66), .22, .04, P("teal"), axis="y")
    box("tape", (-.1, 0, 2.46), (1.5, .3, .03), P("cream"))


def decor_plant():  # Drum Planter: a fan palm in an old floor tom
    maple, ch, leaf, dark = M("maple2", "#B9793F"), chrome(), M("leaf", "#66825A"), M("leaf2", "#8BA06C")
    cyl("shell", (0, 0, 1.05), .92, 1.4, maple)
    for z in (.38, 1.74):
        cyl("hoop", (0, 0, z), .99, .12, ch)
    cyl("soil", (0, 0, 1.76), .86, .1, P("dwal"))
    for i in range(6):
        a = rad(60 * i + 15)
        box("lug", (.97 * math.cos(a), .97 * math.sin(a), 1.06), (.09, .09, .9), ch, (0, 0, 60 * i + 15))
    for i in range(3):
        a = rad(90 + 120 * i)
        link("leg", (.95 * math.cos(a), .95 * math.sin(a), 1.0), (1.05 * math.cos(a), 1.05 * math.sin(a), .05), .045, ch)
    for i in range(9):
        a, out, high = rad(40 * i), .5 + .42 * (i % 3) / 2, 4.7 - .75 * (i % 3)
        tip = (out * 1.15 * math.cos(a), out * 1.15 * math.sin(a), high)
        link("stem", (.12 * math.cos(a), .12 * math.sin(a), 1.8), tip, .035, dark)
        ball("leafb", (tip[0], tip[1], tip[2] - .1), .5, leaf if i % 2 else dark, scale=(.95, .34, 1.15), rot=(18 * math.sin(a), -18 * math.cos(a), 40 * i))


def decor_sofa():  # Lounge Sofa: walnut frame, three cushions, one of them a pick
    seat, side, wal = P("teal"), M("teal2", "#24706B"), P("wal")
    box("frame", (0, .05, .52), (6.2, 2.7, .22), wal)
    for x in (-1, 1):
        for y in (-1, 1):
            link("leg", (x * 2.8, y * 1.05, .5), (x * 2.95, y * 1.16, .03), .09, wal)
        box("arm", (x * 2.86, 0, 1.25), (.5, 2.6, 1.3), side)
        cyl("armr", (x * 2.86, 0, 1.92), .27, 2.6, side, axis="y")
    for i in range(3):
        x = -1.74 + i * 1.74
        box("cush", (x, -.2, .96), (1.68, 2.1, .62), seat)
        box("backc", (x, .92, 1.86), (1.68, .62, 1.5), seat, (-9, 0, 0))
    box("back", (0, 1.24, 1.5), (5.6, .24, 1.9), side)
    box("pil", (-1.95, .3, 1.66), (.95, .3, .95), P("mar"), (-20, 0, 10))
    with under(group("pickp", (1.95, .28, 1.62), (-20, 0, -8))):
        slab([(-.5, .4), (.5, .4), (.42, -.05), (0, -.5), (-.42, -.05)], .26, P("tom"))


def decor_spot():  # Stage Lamp: a theatre lamp on three legs, switched off
    char, wal, brass, cream = P("char"), P("wal"), dgold(), P("cream")
    for i in range(3):
        a = rad(90 + 120 * i)
        link("leg", (.1 * math.cos(a), .1 * math.sin(a), 3.5), (1.15 * math.cos(a), 1.15 * math.sin(a), .05), .075, wal)
    cyl("hub", (0, 0, 3.52), .2, .3, brass)
    ring("brace", (0, 0, 1.5), .68, .025, brass, seg=12)
    link("post", (0, 0, 3.6), (0, 0, 3.98), .06, brass)
    for s in (-1, 1):
        link("yoke", (0, 0, 3.98), (s * .78, 0, 4.2), .05, brass)
        link("yoke", (s * .78, 0, 4.2), (s * .78, 0, 4.86), .05, brass)
        cyl("knob", (s * .84, 0, 4.86), .13, .14, wal, axis="x")
    with under(group("head", (0, 0, 4.86), (-12, 0, 0))):
        cyl("can", (0, .1, 0), .66, 1.1, char, axis="y")
        cyl("capb", (0, .76, 0), .44, .3, char, axis="y")
        cyl("rimf", (0, -.48, 0), .74, .12, brass, axis="y")
        cyl("lens", (0, -.55, 0), .58, .06, cream, axis="y")
        cyl("lensc", (0, -.59, 0), .3, .04, P("white"), axis="y")
        for s in (-1, 1):  # doors that shade the light
            box("barn", (0, -.86, s * .8), (1.2, .7, .05), char, (s * 32, 0, 0))


def decor_rack():  # Guitar Rack: three to look at, on a stand of walnut
    wal, ch = P("wal"), chrome()
    for s in (-1, 1):
        box("foot", (s * 2.1, 0, .09), (.2, 2.0, .18), wal)
        link("side", (s * 2.1, .3, .15), (s * 2.1, .72, 3.1), .1, wal)
    box("bar", (0, -.2, .62), (4.3, .5, .16), wal)
    box("bar", (0, .7, 3.02), (4.3, .24, .16), wal)
    looks = ((-1.34, P("tom"), P("cream"), 0), (0, P("oak"), P("char"), 1), (1.34, P("navy"), P("white"), 2))
    shapes = (
        [(-.4, 0), (.42, .02), (.6, .4), (.46, .84), (.64, 1.36), (.3, 1.2), (-.2, 1.24), (-.56, 1.42), (-.46, .84), (-.6, .4)],
        [(-.42, 0), (.42, 0), (.66, .36), (.5, .86), (.56, 1.2), (.32, 1.46), (-.32, 1.46), (-.56, 1.2), (-.5, .86), (-.66, .36)],
        [(-.62, .1), (0, 0), (.62, .1), (.44, .7), (.6, 1.5), (.18, 1.14), (-.18, 1.14), (-.6, 1.5), (-.44, .7)],
    )
    for x, body, guard, k in looks:
        with under(group("gtr", (x, -.16, .72), (-13, 0, 0))):
            slab(shapes[k], .22, body)
            if k == 1:
                cyl("hole", (0, -.12, .92), .2, .02, guard, axis="y")
            else:
                slab([(-.3, .4), (.34, .34), (.3, .9), (-.26, 1.0)], .02, guard, -.12)
            box("bridge", (0, -.14, .36), (.36, .06, .08), ch)
            box("neck", (0, -.06, 2.1), (.18, .12, 1.9), P("tan"))
            box("headg", (0, -.04, 3.2), (.3, .1, .46), body)
            for s in (-1, 1):
                box("pegs", (s * .2, -.04, 3.2), (.08, .06, .34), ch)
