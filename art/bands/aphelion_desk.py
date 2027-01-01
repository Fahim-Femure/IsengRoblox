"""Aphelion Desk: four people from an observatory that nobody can find any more. Flight suits of the seventies with stripes,
and each of them wears a body of the sky: a ringed planet, the sun, the moon and a comet."""
from people import *
from stands import plinth

SUIT, SUIT2 = Paint("#F3E7D1"), Paint("#D9C7A4")
NIGHT, INKY = Paint("#37335F"), Paint("#211E3B")
GOLD, FLAME, SUNNY = Paint("#F2A33A"), Paint("#DE5A3E"), Paint("#FFC95C")
VIOLET, STAR = Paint("#A07CFF", "n"), Paint("#FFE3B0", "n")
STRIPES = (GOLD, FLAME, NIGHT)


def suit(b, chest=1.66, belt=1.24, deep=0.88, paint=SUIT, console=True):
    """The suit they share: three stripes across the chest, a metal collar, a little desk of knobs."""
    trunk(b, paint, chest=chest, belt=belt, deep=deep, belt_paint=NIGHT)
    low, high = b.waist, b.shoulder + 0.22
    with limb("UpperTorso"):
        for k, tint in enumerate(STRIPES):
            v = high - 0.3 - 0.15 * k
            w = belt + (chest - belt) * (v - low) / (high - low)
            box(0, v, 0, w + 0.03, 0.13, deep + 0.03, tint)
        cyl(0, high + 0.02, 0, 0.62, 0.2, SLATE)
        cyl(0, high + 0.02, 0, 0.65, 0.07, SILVER)
        if console:
            v = low + 0.52
            box(0, v, deep / 2 + 0.05, 0.74, 0.46, 0.14, NIGHT)
            with live("glow 2.2 0.35"):
                box(-0.16, v + 0.07, deep / 2 + 0.13, 0.28, 0.16, 0.04, VIOLET)
            for k, tint in enumerate((GOLD, FLAME)):
                cyl(0.12 + 0.17 * k, v + 0.08, deep / 2 + 0.14, 0.06, 0.06, tint, "f")
            box(0, v - 0.12, deep / 2 + 0.13, 0.56, 0.05, 0.04, SILVER)


def sleeves(b, s, paint=SUIT, up=(0.6, 0.56), low=(0.54, 0.62), hand=None, cuff=NIGHT):
    arm(b, s, paint, hand=hand, up=up, low=low, cuff=cuff)
    with limb(side(s) + "UpperArm"):
        box(s * b.wide, b.shoulder - 0.3, 0, up[0] + 0.02, 0.1, up[0] + 0.02, GOLD)
        box(s * b.wide, b.shoulder - 0.42, 0, up[0] + 0.01, 0.1, up[0] + 0.01, FLAME)


def orla():
    """Plays the synth. Her hair is a planet, and its ring goes round her."""
    b = Body(hip=1.9, hips=0.4, waist=2.1, shoulder=3.32, wide=1.1, elbow=2.62, wrist=1.96, neck=3.64, head=(1.5, 1.46, 1.36), skin="dark")
    with Model("Orla") as m:
        skull(b, neck=0)
        cap(b, Paint("#DD9B52"), front=0.38, back=-0.3, lift=0.1, sides=False, round_=0)
        eyes(b, apart=0.36, size=(0.24, 0.38), y=-0.08, every=3.8)
        nose(b, w=0.18, h=0.15, y=-0.3)
        mouth(b, "smile", y=-0.5, w=0.42, tint=Paint("#3A1717"))
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                box(s * 0.36, y + 0.15, f + 0.0, 0.34, 0.09, 0.1, GOLD, (0, 0, s * -10))  # gold over her eyes
                ball(s * 0.8, y - 0.44, 0.08, 0.12, SUNNY)
            c, R, lean = (0, y + 0.7, -0.72), 1.3, (-15, 0, -14)
            ball(*c, R, Paint("#DD9B52"))
            with place(*c, lean):
                for h, t, tint in ((-0.62, 0.22, "#B96A3C"), (-0.24, 0.16, "#F0CD93"), (0.14, 0.26, "#C67C44"), (0.56, 0.2, "#F0CD93"), (0.9, 0.16, "#B96A3C")):
                    cyl(0, h, 0, math.sqrt(R * R - (abs(h) - t / 2) ** 2) + 0.005, t, Paint(tint))
            ring(*c, 1.92, 0.2, SUIT, "y", 16, lean, flat=0.06)
            ring(*c, 2.24, 0.06, GOLD, "y", 16, lean, flat=0.05)
            axis = apply(turn(lean), (0, 1, 0))
            with live(f"spin {c[0]} {c[1]:.3f} {c[2]}  {axis[0]:.3f} {axis[1]:.3f} {axis[2]:.3f}  38"):
                with place(*c, lean):
                    ball(-1.9, 0.14, 1.06, 0.25, SILVER)  # its moon
        suit(b)
        for s in (1, -1):
            sleeves(b, s)
            leg(b, s, SUIT, up=(0.72, 0.6), low=(0.6, 0.98), hem=FLAME)
            boot(b, s, GOLD, high=0.3, size=1.0, sole=NIGHT, lift=0.08)
        m.rig = b.rig()
    return m


def blaise():
    """Sings. The sun stands behind his head, and he wears his shades against it."""
    b = Body(hip=2.0, hips=0.4, knee=1.04, waist=2.2, shoulder=3.5, wide=1.2, elbow=2.78, wrist=2.1, neck=3.82, head=(1.48, 1.46, 1.34), skin="tan")
    hair = Paint("#8A3B22")
    with Model("Blaise") as m:
        skull(b, neck=0)
        cap(b, hair, front=0.4, back=-0.24, lift=0.12)
        brows(b, hair, tilt=-8, y=0.3, w=0.4, h=0.11, lift=0.06)
        nose(b, w=0.2, h=0.18, y=-0.24)
        mouth(b, "grin", y=-0.45, w=0.54)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            # the sun: squares turned over each other make its rays
            with live(f"spin 0 {y + 0.16:.2f} -0.9  0 0 1  9"):
                for k in range(3):
                    box(0, y + 0.16, -0.9, 2.46, 2.46, 0.1, GOLD, (0, 0, 30 * k))
                for k in range(3):
                    box(0, y + 0.16, -0.98, 2.14, 2.14, 0.1, FLAME, (0, 0, 15 + 30 * k))
            cyl(0, y + 0.16, -0.84, 1.14, 0.1, SUNNY, "f")
            with live("glow 3.6 0.3"):
                ring(0, y + 0.16, -0.8, 1.06, 0.04, STAR, "f", 12)
            # shades
            box(0, y + 0.02, f + 0.05, 1.44, 0.36, 0.14, INKY)
            for s in (1, -1):
                box(s * 0.37, y + 0.02, f + 0.11, 0.6, 0.26, 0.06, FLAME)
                box(s * 0.37, y - 0.05, f + 0.13, 0.6, 0.1, 0.05, GOLD)
                box(s * 0.37 - 0.14, y + 0.06, f + 0.16, 0.07, 0.2, 0.02, WHITE, (0, 0, -30))
                box(s * 0.78, y + 0.06, 0.2, 0.08, 0.1, 0.9, INKY)
            # hair blown up from his forehead
            for u, h, a in ((-0.5, 0.66, 26), (-0.12, 0.9, 12), (0.3, 0.74, -4)):
                with place(u, y + 0.66, f - 0.34, (26, 0, a)):
                    spike((0, 0, 0), (0.12, h, 0), 0.62, 0.5, hair)
        suit(b, chest=1.94, belt=1.24)
        with limb("UpperTorso"):  # a short cape, and its collar
            with live("swing 0 3.7 -0.5  1 0 0  6 2.8"):
                taper(0, 2.66, -0.6, 2.1, (2.3, 0.1), (1.6, 0.1), FLAME, (7, 0, 0))
                taper(0, 2.66, -0.53, 2.0, (2.1, 0.06), (1.46, 0.06), GOLD, (7, 0, 0))
            for s in (1, -1):
                box(s * 0.62, 3.9, -0.34, 0.12, 0.62, 0.66, FLAME, (-6, s * -28, s * -20))
        for s in (1, -1):
            sleeves(b, s, hand=GOLD.dark(0.1), up=(0.66, 0.6))
            leg(b, s, SUIT, up=(0.76, 0.64), low=(0.64, 0.9), hem=GOLD)
            boot(b, s, FLAME, high=0.3, size=1.06, sole=NIGHT, lift=0.08)
        m.rig = b.rig()
    return m


def selby():
    """Plays the beat pads. The old professor: the moon leans over his shoulder, one eye is a telescope."""
    b = Body(hip=1.84, hips=0.4, knee=0.98, waist=2.06, shoulder=3.3, wide=1.08, elbow=2.62, wrist=1.96, neck=3.6, head=(1.4, 1.52, 1.32), skin="fair")
    silver, moon = Paint("#E6E3EA"), Paint("#F2EBD8")
    with Model("Selby") as m:
        skull(b, neck=0, back=True, bald=True)
        eyes(b, apart=0.34, size=(0.19, 0.3), y=-0.02, every=6.1)
        brows(b, silver, tilt=-16, y=0.3, w=0.42, h=0.15)
        nose(b, w=0.24, h=0.28, d=0.34, y=-0.2)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):  # white hair over the ears, a moustache and a beard to a point
                egg(s * 0.74, y + 0.16, -0.24, 0.42, 0.8, 0.9, silver)
                spike((s * 0.0, y - 0.38, f + 0.08), (s * 0.62, y - 0.5, f + 0.02), 0.2, 0.16, silver)
            plate([(-0.42, 0), (0.42, 0), (0.3, -0.4), (0.0, -1.0), (-0.3, -0.4)], 0.24, silver, 0, y - 0.52, f - 0.08)
            # the telescope
            box(0, y + 0.1, 0, 1.46, 0.14, 1.38, INKY)
            cyl(-0.34, y - 0.0, f + 0.12, 0.27, 0.24, INKY, "f")
            cyl(-0.34, y - 0.0, f + 0.32, 0.22, 0.24, GOLD, "f")
            cyl(-0.34, y - 0.0, f + 0.48, 0.3, 0.16, INKY, "f")
            with live("glow 4.0 0.3"):
                cyl(-0.34, y - 0.0, f + 0.55, 0.23, 0.05, VIOLET, "f")
            # the moon, and how much of it is in the dark
            with live(f"swing 0.1 {y:.2f} -0.8  0 0 1  4 5.2"):
                cyl(0.1, y + 0.36, -0.9, 1.56, 0.16, moon, "f")
                cyl(-0.2, y + 0.06, -0.84, 1.26, 0.14, INKY, "f")
                with live("glow 4.4 0.3"):
                    ring(-0.2, y + 0.06, -0.76, 1.26, 0.03, VIOLET, "f", 6, arc=(-6, 100))
                for u, v, r in ((0.62, 1.36, 0.17), (1.2, 0.9, 0.12), (1.34, 0.3, 0.15), (0.1, 1.68, 0.1)):
                    cyl(u, y + v, -0.9, r, 0.2, moon.dark(0.16), "f")  # right through: it has a back as well
                for u, v in ((-1.06, 0.5), (-0.84, -0.2)):
                    box(u, y + v, -0.76, 0.1, 0.1, 0.03, STAR, (0, 0, 45))
        suit(b, console=False)
        with limb("UpperTorso"):  # an open coat, its lining full of stars
            for s in (1, -1):
                box(s * 0.62, 2.84, 0.06, 0.56, 1.5, 1.02, NIGHT)
                with mirrored(s < 0):
                    plate([(0.34, 1.46), (0.74, 1.3), (0.62, 0.86), (0.3, 0.1)], 0.1, INKY, 0, 2.08, 0.6)
            box(0, 2.84, -0.46, 1.5, 1.5, 0.14, NIGHT)
        with limb("LowerTorso"):
            for s in (1, -1):
                taper(s * 0.66, 1.52, 0.06, 1.22, (0.72, 1.1), (0.52, 1.02), NIGHT)
            box(0, 1.52, -0.5, 1.5, 1.2, 0.12, NIGHT)
            for u, v, g, r in ((-0.72, 1.3, 0.62, 0.15), (0.78, 1.7, 0.6, 0.12), (0.62, 1.16, 0.63, 0.09), (-0.58, 1.84, 0.6, 0.08)):
                box(u, v, g, r, r, 0.04, SUNNY, (0, 0, 45))
        with limb("UpperTorso"):
            for u, v, r in ((-0.68, 2.5, 0.11), (0.7, 2.42, 0.09)):
                box(u, v, 0.59, r, r, 0.04, SUNNY, (0, 0, 45))
        for s in (1, -1):
            arm(b, s, NIGHT, up=(0.62, 0.58), low=(0.58, 0.72), cuff=SUIT)
            leg(b, s, SUIT, up=(0.7, 0.6), low=(0.6, 0.72))
            boot(b, s, INKY, high=0.36, size=1.0, sole=SLATE)
        m.rig = b.rig()
    return m


def tilda():
    """Plays the small things. A comet on roller skates: her hair never quite catches up with her."""
    b = Body(hip=1.66, hips=0.36, knee=0.98, waist=1.86, shoulder=2.86, wide=0.98, elbow=2.28, wrist=1.7, neck=3.12, head=(1.6, 1.46, 1.42), skin="olive")
    ice, lilac = Paint("#F4F0FF"), Paint("#C9B6FF")
    with Model("Tilda") as m:
        skull(b, neck=0)
        cap(b, ice, front=0.4, back=-0.3, lift=0.12, round_=0.5)
        eyes(b, apart=0.38, size=(0.27, 0.42), y=-0.06, every=2.7)
        brows(b, lilac.dark(0.3), tilt=-6, y=0.28, w=0.32, h=0.08)
        nose(b, w=0.15, h=0.13, y=-0.3)
        mouth(b, "open", y=-0.48, w=0.38)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):  # freckles, and goggles pushed up
                for k in range(2):
                    ball(s * (0.5 + 0.13 * k), y - 0.26 - 0.05 * k, f - 0.02, 0.035, b.skin.dark(0.35))
                cyl(s * 0.34, y + 0.58, f + 0.02, 0.28, 0.22, NIGHT, "f")
                cyl(s * 0.34, y + 0.58, f + 0.12, 0.2, 0.06, GOLD, "f")
            box(0, y + 0.58, 0, 1.78, 0.16, 1.6, NIGHT)
            for k, (u, drop) in enumerate(((-0.46, 0.3), (0.0, 0.38), (0.46, 0.26))):
                triangle((u - 0.34, y + 0.46, f + 0.05), (u + 0.34, y + 0.46, f + 0.05), (u - 0.2, y + 0.46 - drop, f + 0.07), 0.12, ice)
            for u, h, a in ((-0.3, 0.5, 30), (0.16, 0.66, 42)):
                with place(u, y + 0.86, 0.2, (0, 0, -a)):
                    spike((0, -0.1, 0), (0, h, 0), 0.5, 0.4, ice)
            # the tail of the comet
            with live(f"swing 0.5 {y + 0.5:.2f} -0.3  0 0.3 1  7 1.9"):
                for k, (v, g, long, rise, w, tint) in enumerate((
                        (0.66, -0.3, 1.5, 0.66, 0.7, ice), (0.34, -0.42, 2.0, 0.5, 0.74, ice), (0.0, -0.44, 1.7, 0.2, 0.62, lilac),
                        (0.56, -0.56, 2.5, 0.96, 0.56, lilac), (0.2, -0.66, 2.7, 0.44, 0.5, Paint("#A07CFF", "n", 0.15)), (-0.3, -0.5, 1.3, -0.1, 0.5, ice))):
                    spike((0.5, y + v, g), (0.5 + long, y + v + rise, g - long * 0.34), w, 0.3, tint, side=(0.3, 0, 1))
        suit(b, chest=1.42, belt=1.16, deep=0.82)
        with limb("LowerTorso"):
            box(0, b.waist - 0.3, 0, 1.24, 0.3, 0.9, SUIT)
        for s in (1, -1):
            sleeves(b, s, up=(0.54, 0.5), low=(0.5, 0.56), hand=NIGHT)
            leg(b, s, SUIT, up=(0.6, 0.5), low=(0.52, 0.56), foot=0.6)
            x = s * b.hips
            with limb(side(s) + "LowerLeg"):
                box(x, b.knee, 0.24, 0.5, 0.42, 0.2, NIGHT)
                box(x, 0.94 - 0.24, 0, 0.64, 0.12, 0.68, GOLD)
            with limb(side(s) + "Foot"):
                toecap(x, 0.5, 0.12, 0.62, 0.36, 1.06, FLAME)
                toecap(x, 0.31, 0.12, 0.68, 0.08, 1.14, SUIT)
                for g in (-0.28, 0.42):
                    cyl(x, 0.16, g, 0.16, 0.66, NIGHT, "u")
                    cyl(x, 0.16, g, 0.08, 0.7, GOLD, "u")
        m.rig = b.rig()
    return m


def synth(legs=True):
    """What they sell: a synthesizer in an orbit of its own."""
    at = 1.56 if legs else 0.1
    box(0, at + 0.16, 0, 2.7, 0.32, 1.06, SUIT)
    box(0, at + 0.02, 0, 2.76, 0.08, 1.1, NIGHT)
    for k, tint in enumerate(STRIPES):
        box(0, at + 0.1 + 0.07 * k, 0.535, 2.71, 0.06, 0.02, tint)
    box(0, at + 0.34, 0.27, 2.4, 0.06, 0.46, WHITE)
    for k in range(13):
        box(-1.11 + 0.1846 * k, at + 0.345, 0.27, 0.014, 0.065, 0.47, SLATE)
        if k % 7 not in (2, 6):
            box(-1.11 + 0.1846 * (k + 0.0), at + 0.39, 0.16, 0.1, 0.07, 0.26, INKY)
    with place(0, at + 0.46, -0.3, (24, 0, 0)):  # the panel, with a planet to turn
        box(0, 0, 0, 2.66, 0.34, 0.52, NIGHT)
        for k in range(6):
            cyl(-1.1 + 0.2 * k, 0.19, 0.1, 0.06, 0.08, (GOLD, FLAME, SUIT)[k % 3])
            cyl(-1.1 + 0.2 * k, 0.19, -0.12, 0.06, 0.08, SUIT)
        box(0.42, 0.18, 0, 0.6, 0.04, 0.36, INKY)
        with live("glow 2.4 0.3"):
            for k in range(6):
                box(0.18 + 0.096 * k, 0.21, 0.1 * math.sin(k * 1.25), 0.07, 0.03, 0.07, VIOLET)
        ball(1.04, 0.26, 0, 0.2, GOLD)
        cyl(1.04, 0.26, 0, 0.205, 0.07, FLAME)
    lean = (27, 0, 9)  # down in front of the keys, up behind the panel
    ring(0, at + 0.3, 0, 1.8, 0.13, GOLD, "y", 20, lean, flat=0.05, squash=0.66)
    ring(0, at + 0.3, 0, 2.04, 0.05, FLAME, "y", 20, lean, flat=0.04, squash=0.66)
    with place(0, at + 0.3, 0, lean):
        ball(1.5, 0.12, 0.74, 0.18, SILVER)
    if legs:
        for s in (1, -1):
            for g in (1, -1):
                rod((s * 0.95, 0.06, g * 0.5), (s * 0.55, at, -g * 0.3), 0.06, SLATE)
            rod((s * 0.95, 0.06, -0.62), (s * 0.95, 0.06, 0.62), 0.08, INKY)


def display():
    plinth(NIGHT, INKY, Paint("#2A2750"))
    for k, (u, f, r) in enumerate(((0.8, 0.7, 0.12), (-0.9, 0.5, 0.1), (-0.5, -0.9, 0.12), (0.95, -0.4, 0.09), (0.1, 0.98, 0.08), (-1.0, -0.3, 0.08))):
        with live(f"glow {2.0 + 0.5 * k:.1f} 0.5"):
            box(u, 0.865, f, r, 0.03, r, STAR, (0, 45, 0))
    for R, turned in ((1.5, 20), (1.36, -52)):  # the rings of an instrument that shows the sky
        with place(0, 2.5, -0.1, (0, turned, 0)):
            ring(0, 0, 0, R, 0.06, Paint("#C99A4E"), "f", 20)
    rod((0, 0.8, -0.1), (0, 1.02, -0.1), 0.2, Paint("#C99A4E"))
    with place(0, 0.84, 0, (0, -24, 0), 0.72):
        synth()


ITEM = ("SM_Synth_Epic_AphelionDesk", synth)
MEMBERS = (blaise, orla, selby, tilda)
