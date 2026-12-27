"""The four instruments that are sold in one city only (D71): an organ, a vibraphone, a theremin and a keytar.

Studs; x to the right as seen from the front, the front is -Y, the floor z = 0. Same palette and helpers as the
instruments of D57 beside this file.
"""
from keys import dial, plug, row, side
from lib import *
from strings import P, chrome, dgold, glow, slab, smooth


def organ_city():  # Night Shift: two rows of keys, drawbars, and a cabinet whose horn turns
    wal, dwal, w, char, ch = P("wal"), P("dwal"), P("white"), P("char"), chrome()
    warm, brass = glow("warm"), dgold()
    # The console on turned legs.
    box("body", (0, .1, 2.34), (4.2, 1.5, .5), wal)
    box("trimb", (0, .1, 2.08), (4.3, 1.6, .06), dwal)
    row(3.6, .52, -.36, 2.62, 17)
    box("step", (0, .22, 2.78), (3.9, .62, .34), wal)
    row(3.6, .48, .12, 2.98, 17)
    for s in (-1, 1):
        side([(-.7, 2.06), (.86, 2.06), (.86, 3.66), (.52, 3.66), (.2, 3.12), (-.64, 2.74)], s * 2.06, .16, dwal)
        for y in (-.44, .66):
            cyl("leg", (s * 1.84, y, 1.04), .1, 2.0, wal)
            cyl("legr", (s * 1.84, y, 1.5), .15, .1, brass)
            cyl("legr", (s * 1.84, y, .1), .14, .16, brass)
    link("bar", (-1.84, .66, .5), (1.84, .66, .5), .05, brass)
    # Drawbars, pulled out unevenly.
    with under(group("panel", (0, .56, 3.36), (58, 0, 0))):
        box("panel", (0, 0, 0), (3.9, .8, .1), char)
        colors = [P("brick"), P("brick"), w, w, P("grey"), w, P("grey"), P("grey"), w]
        for i in range(9):
            long = .16 + (i * 5 % 7) * .04
            box("rod", (-.98 + i * .2, .08 - long / 2, .1), (.05, long, .05), ch)
            box("draw", (-.98 + i * .2, .1 - long, .13), (.15, .13, .12), colors[i])
        for i in range(4):
            box("tab", (1.12 + i * .2, .06, .08), (.15, .34, .08), [P("teal"), P("mar"), P("tom"), P("cream")][i], (10, 0, 0))
        dial(-1.55, .05, .08, .16, .1, ch)
    # The horn behind slats, on top.
    box("cab", (0, .7, 3.98), (3.4, .7, .62), wal)
    box("cabt", (0, .7, 4.32), (3.56, .84, .07), dwal)
    box("cabi", (0, .38, 3.98), (3.0, .08, .44), char)
    link("horn", (-.95, .34, 3.98), (.95, .34, 3.98), .09, brass)
    for s in (-1, 1):
        cyl("bell", (s * 1.08, .34, 3.98), .17, .14, brass, axis="x")
    for i in range(3):
        box("slat", (0, .32, 3.84 + i * .14), (3.0, .05, .035), dwal)
    box("lit", (0, .345, 4.23), (2.9, .03, .03), warm)
    # Pedals.
    for i in range(9):
        box("ped", (-1.2 + i * .3, .1, .16), (.16, 1.0, .07), w if i % 3 else char, (6, 0, 0))
    box("pedb", (0, .62, .16), (2.9, .16, .3), dwal)
    plug(1.5, -.67, 2.32, ch)


def vibes_city():  # Blue Hour: bars of golden metal over tubes that get shorter
    gm, dg, ch, navy, char, cream = M("vbar", "#D9A94E", .3, .9), dgold(), chrome(), P("navy"), P("char"), P("cream")
    n = 13
    for i in range(n):
        x = -2.1 + i * 4.2 / (n - 1)
        t = i / (n - 1)
        long, deep = 1.5 - .62 * t, 1.55 - 1.0 * t
        box("vb", (x, -.22, 2.98), (.27, long, .07), gm)
        cyl("res", (x, -.22, 2.86 - deep / 2), .11, deep, dg)
        cyl("resc", (x, -.22, 2.86 - deep), .125, .05, ch)
        if i % 7 not in (2, 6) and i < n - 1:
            box("vb", (x + .175, .74, 3.16), (.24, long * .78, .07), gm)
            cyl("res", (x + .175, .74, 3.04 - deep * .42), .1, deep * .84, dg)
    # The frame: rails that come together at the high end, like the bars.
    for a, b in (((-2.36, -.98, 2.88), (2.36, -.68, 2.88)), ((-2.36, .28, 2.88), (2.36, .22, 2.88)),
                 ((-2.36, 1.36, 3.06), (2.36, 1.1, 3.06))):
        link("rail", a, b, .055, navy)
    for s in (-1, 1):
        box("end", (s * 2.42, .18, 2.92), (.14, 2.4 if s < 0 else 1.9, .34), navy)
        link("leg", (s * 2.42, -.56, 2.8), (s * 2.42, .92, .3), .06, ch)
        link("leg", (s * 2.42, .92, 2.8), (s * 2.42, -.56, .3), .06, ch)
        box("foot", (s * 2.42, .18, .28), (.16, 1.8, .12), navy)
        for y in (-.62, .98):
            cyl("wheel", (s * 2.42, y, .14), .14, .1, char, axis="x")
    link("bar", (-2.42, .18, 1.1), (2.42, .18, 1.1), .05, ch)
    # The damper pedal, and four mallets left on the bars.
    box("ped", (0, -.62, .14), (.5, .7, .06), ch, (10, 0, 0))
    link("rod", (0, -.3, .2), (0, .18, 1.1), .025, ch)
    for x, y, a in ((-.7, -.3, 18), (-.5, -.2, 26), (.6, -.3, -20), (.84, -.16, -30)):
        link("stick", (x, y, 3.12), (x + .95 * math.sin(rad(a)), y - .95 * math.cos(rad(a)), 3.2), .02, P("tan"))
        ball("mal", (x, y, 3.13), .095, P("tom") if a > 0 else cream)
    # Its clip mic.
    link("clip", (2.2, -.7, 2.96), (1.86, -.86, 3.4), .025, char)
    cyl("mic", (1.8, -.84, 3.42), .05, .2, char, (0, 60, 0))
    box("jack", (2.42, -.86, 2.92), (.2, .3, .24), P("grey"))


def theremin_city():  # First Contact: played without touching it
    wal, dwal, ch, char, cream = P("wal"), P("dwal"), chrome(), P("char"), P("cream")
    cyan, violet, brass = glow("cyan"), glow("violet"), dgold()
    # A cabinet like an old radio, on one leg.
    slab([(-1.0, 2.5), (1.0, 2.5), (1.12, 2.62), (1.12, 3.1), (.86, 3.42), (.4, 3.56), (-.4, 3.56), (-.86, 3.42), (-1.12, 3.1),
          (-1.12, 2.62)], .9, wal)
    slab([(-.92, 2.62), (.92, 2.62), (.98, 2.68), (.98, 3.06), (.78, 3.32), (.36, 3.44), (-.36, 3.44), (-.78, 3.32), (-.98, 3.06),
          (-.98, 2.68)], .05, dwal, -.46)
    ring("eye", (0, -.5, 3.06), .24, .035, brass, (90, 0, 0))
    cyl("eyeg", (0, -.49, 3.06), .21, .04, char, axis="y")
    for i, h in enumerate((.1, .2, .28, .18, .24, .12, .06)):  # the wave it plays right now
        box("wave", (-.15 + i * .05, -.52, 3.06), (.026, .02, h), cyan if i % 2 == 0 else violet)
    for i in range(4):
        cyl("knob", (-.6 + i * .4, -.52, 2.76), .075, .12, cream if i % 2 else brass, axis="y")
    for s in (-1, 1):
        for i in range(3):
            box("slot", (s * .66, -.49, 2.96 + i * .09), (.34 - i * .05, .03, .035), char)
    # The antenna for the pitch, and the loop for the volume.
    cyl("sock", (.82, 0, 3.5), .09, .2, brass)
    cyl("ant", (.82, 0, 4.55), .032, 2.0, ch)
    ball("tip", (.82, 0, 5.58), .075, cyan)
    cyl("sock", (-1.18, 0, 2.86), .09, .16, brass, axis="x")
    loop = [(-1.24, 0, 2.86), (-1.5, -.16, 2.86), (-1.96, -.24, 2.86), (-2.2, 0, 2.86), (-1.96, .24, 2.86), (-1.5, .16, 2.86)]
    tube("loop", loop, .035, ch, closed=True, curve=False)
    # The leg: a post on three feet, like a music stand.
    cyl("post", (0, 0, 1.45), .085, 2.1, ch)
    cyl("col", (0, 0, 2.44), .22, .14, brass)
    cyl("col", (0, 0, .62), .15, .2, brass)
    for i in range(3):
        x, y = .95 * math.cos(rad(90 + 120 * i)), .95 * math.sin(rad(90 + 120 * i))
        link("foot", (0, 0, .58), (x, y, .07), .06, char)
        ball("rub", (x, y, .08), .08, char)
    plug(0, .47, 2.7, ch)


def keytar_city():  # Front Row: a keyboard worn like a guitar, on a stand
    red, w, char, ch, cream, navy = P("tom"), P("white"), P("char"), chrome(), P("cream"), P("navy")
    pink = glow("pink")
    # Its keys look at the street, and it leans on its stand with the neck up.
    with under(group("tilt", (-.7, 0, 2.5), (0, -22, 0))):
        with under(group("face", (0, 0, 0), (90, 0, 0))):  # x along the neck, y up, z towards the street
            body = [(-1.5, -.55), (1.2, -.55), (1.5, -.34), (1.42, .1), (1.62, .54), (1.2, .68), (-1.3, .68), (-1.72, .5), (-1.62, 0), (-1.74, -.4)]
            body = smooth(body, 2)
            prism("body", body, .26, red, (0, 0, 0), (-90, 0, 0))
            tube("rim", [(x * 1.02, y * 1.04, .06) for x, y in body], .045, w, closed=True, curve=False)
            row(2.6, .66, -.14, .14, 15)
            for i in range(6):
                box("pad", (-1.2 + i * .24, .42, .15), (.18, .16, .06), [cream, navy][i % 2])
            for i in range(3):
                cyl("knob", (.5 + i * .24, .42, .17), .08, .12, ch)
            # The neck, with a ribbon to slide on, and a hooked end.
            box("neck", (2.45, .12, 0), (1.9, .34, .2), w)
            box("ribbon", (2.5, .12, .115), (1.5, .16, .03), char)
            for i in range(5):
                box("mark", (1.9 + i * .3, .12, .135), (.03, .16, .02), pink)
            prism("head", [(3.36, -.12), (3.7, -.3), (3.86, -.1), (3.66, .1), (3.78, .42), (3.4, .36)], .2, red, (0, 0, 0), (-90, 0, 0))
            box("jack", (-1.78, .05, 0), (.12, .24, .18), P("grey"))
    # The stand: a post on three feet and a yoke under the body.
    link("post", (-.6, .3, .4), (-.6, .3, 2.3), .07, char)
    for x, z in ((-1.5, 1.66), (.2, 2.32)):
        link("yoke", (-.6, .3, 2.0), (x, .26, z), .05, char)
        link("arm", (x, .3, z), (x, -.3, z), .05, char)
    for i in range(3):
        a = rad(90 + 120 * i)
        link("foot", (-.6, .3, .6), (-.6 + 1.0 * math.cos(a), .3 + 1.0 * math.sin(a), .06), .055, char)
