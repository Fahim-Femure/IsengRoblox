"""Penthouse Curfew: the band from the roof. Shoulders of the eighties, and the city itself on their clothes: its windows go out
one after the other, and the last song ends with the last of them."""
from people import *
from stands import plinth

NIGHT, DUSK, ROOF = Paint("#232746"), Paint("#3A3F6B"), Paint("#151833")
CORAL, ROSE, SEA, SEA2 = Paint("#E8654A"), Paint("#F2917B"), Paint("#2E8C86"), Paint("#1F6763")
PAPER, PAPER2 = Paint("#FAF6EF"), Paint("#DED6CA")
LIT, PINK = Paint("#FFD98A", "n"), Paint("#FF6FB5", "n")
SUNSET = (Paint("#F2A33A"), Paint("#EC6A4F"), Paint("#B8478A"))


def skyline(towers, floor, f, start=0, deep=0.16, tints=(NIGHT, DUSK, ROOF)):
    """Houses side by side, from `floor` up: (middle, width, height, windows as (column, row)). They go dark one by one."""
    k = start
    for i, (u, w, h, windows) in enumerate(towers):
        box(u, floor + h / 2, f + 0.02 * (i % 2), w, h, deep, tints[i % len(tints)])
        for col, row in windows:
            with live(f"window 11 0.72 {k * 0.37 % 1:.2f}"):
                box(u + col * w * 0.26, floor + 0.14 + row * 0.2, f + 0.02 * (i % 2) + deep / 2 + 0.01, 0.1, 0.12, 0.04, LIT)
            k += 1


def coral():
    """Sings. Hair like a wave about to break, and a skirt that is the whole town."""
    b = Body(hip=2.06, hips=0.36, knee=1.08, waist=2.36, shoulder=3.5, wide=1.28, elbow=2.8, wrist=2.14, neck=3.78, head=(1.48, 1.48, 1.36), skin="fair")
    with Model("Coral") as m:
        skull(b, neck=0.26, back=False)
        cap(b, CORAL, front=0.44, back=-0.6, lift=0.1, sides=False, round_=0)
        eyes(b, apart=0.36, size=(0.23, 0.36), y=-0.06, every=3.6)
        nose(b, w=0.15, h=0.14, y=-0.29)
        mouth(b, "grin", y=-0.47, w=0.44, tint=Paint("#B13A4E"))
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                box(s * 0.37, y + 0.17, f + 0.0, 0.36, 0.14, 0.1, SEA.light(0.25), (0, 0, s * -12))  # eye shadow, and a lot of it
                box(s * 0.56, y + 0.06, f + 0.02, 0.16, 0.05, 0.08, INK, (0, 0, s * 30))
                triangle((s * 0.92, y - 0.3, 0.1), (s * 0.72, y - 0.78, 0.1), (s * 1.12, y - 0.78, 0.1), 0.08, PINK)
            # the wave
            for u, v, g, w, h, d, tint in (
                    (-0.42, 0.84, 0.04, 1.3, 0.96, 1.5, CORAL), (0.34, 1.14, 0.04, 1.66, 1.2, 1.56, CORAL), (1.12, 0.8, -0.02, 1.3, 1.5, 1.4, CORAL),
                    (1.28, -0.06, -0.06, 1.0, 1.5, 1.1, CORAL), (1.18, -1.0, -0.08, 0.84, 1.1, 0.96, CORAL), (-0.86, 0.1, -0.2, 0.5, 1.3, 1.0, CORAL),
                    (0.1, 0.2, -0.72, 2.0, 2.1, 1.0, CORAL), (0.5, 1.36, 0.4, 1.1, 0.5, 0.94, ROSE), (1.46, 0.4, 0.34, 0.4, 1.1, 0.56, ROSE)):
                egg(u, y + v, g, w, h, d, tint)
            for a, b_, w in (((1.14, -1.2, 0), (1.74, -1.72, 0.1), 0.56), ((-0.84, -0.3, -0.1), (-1.28, -0.66, 0), 0.5)):
                spike((a[0], y + a[1], a[2]), (b_[0], y + b_[1], b_[2]), w, 0.4, CORAL)
            plate([(-0.66, 0.0), (0.1, 0.24), (0.7, 0.2), (0.74, -0.2), (0.2, -0.04)], 0.14, CORAL, 0, y + 0.42, f + 0.06)
        # the jacket
        trunk(b, PAPER, chest=1.9, belt=1.06, deep=0.86, belt_paint=SEA)
        with limb("UpperTorso"):
            plate([(-0.3, 1.34), (0.3, 1.34), (0.0, 0.34)], 0.08, SEA, 0, b.waist, 0.42)
            for s in (1, -1):
                with mirrored(s < 0):
                    plate([(0.26, 1.36), (0.62, 1.16), (0.5, 0.96), (0.04, 0.3)], 0.1, PAPER2, 0, b.waist, 0.47)
        with limb("LowerTorso"):
            box(0, 2.36, 0.02, 1.16, 0.3, 0.96, SEA)
            box(0.0, 2.36, 0.52, 0.3, 0.34, 0.06, PINK)
            box(0, 1.84, 0, 1.3, 0.84, 0.9, NIGHT)
            skyline([(-0.66, 0.3, 0.72, [(1, 1)]), (-0.38, 0.3, 1.04, [(-1, 2), (1, 3)]), (-0.06, 0.36, 0.78, [(-1, 1), (1, 2)]), (0.28, 0.32, 1.16, [(-1, 1), (1, 3)]), (0.62, 0.36, 0.86, [(0, 2)])],
                    1.24, 0.52)
            skyline([(-0.5, 0.5, 0.9, []), (0.0, 0.5, 1.1, [(0, 2)]), (0.5, 0.5, 0.76, [])], 1.24, -0.6, start=8)
            for s in (1, -1):
                box(s * 0.72, 1.72, 0.1, 0.16, 0.96, 0.5, DUSK if s > 0 else ROOF)
                box(s * 0.72, 1.6, -0.34, 0.16, 0.72, 0.4, ROOF if s > 0 else DUSK)
        for s in (1, -1):
            arm(b, s, PAPER, up=(0.68, 0.6), low=(0.5, 0.44), bare=True, glove=0.9)
            with limb(side(s) + "UpperArm"):  # shoulders like shelves
                taper(s * (b.wide + 0.02), b.shoulder + 0.32, 0, 0.24, (1.16, 1.02), (0.96, 1.02), PAPER)
                box(s * b.wide, b.elbow + 0.1, 0, 0.72, 0.24, 0.8, SEA)
            with limb(side(s) + "LowerArm"):
                box(s * b.wide, b.wrist + 0.16, 0, 0.5, 0.1, 0.56, PINK if s > 0 else CORAL)
            leg(b, s, DUSK, up=(0.56, 0.48), low=(0.48, 0.42))
            boot(b, s, CORAL, high=0.66, size=0.92, sole=ROOF, lift=0.06)
        m.rig = b.rig()
    return m


def dorian():
    """Plays the keyboard. All edges: a suit with a crease, a quiff, and the sunset in his glasses."""
    b = Body(hip=2.1, hips=0.4, knee=1.1, waist=2.34, shoulder=3.6, wide=1.24, elbow=2.88, wrist=2.2, neck=3.9, head=(1.44, 1.52, 1.34), skin="olive")
    with Model("Dorian") as m:
        skull(b, neck=0.28)
        cap(b, ROOF, front=0.44, back=-0.34, lift=0.08, round_=0)
        brows(b, ROOF, tilt=8, y=0.32, w=0.42, h=0.1)
        nose(b, w=0.2, h=0.24, y=-0.24)
        mouth(b, "side", y=-0.5, w=0.48)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            # the quiff: a roll that leans forward, with one lock out of place
            cyl(0, y + 0.94, 0.34, 0.46, 1.4, ROOF, "u")
            box(0, y + 0.98, -0.16, 1.4, 0.56, 1.0, ROOF, (-14, 0, 0))
            box(0, y + 1.1, 0.5, 1.1, 0.1, 0.3, DUSK, (-30, 0, 0))
            spike((0.3, y + 0.7, f + 0.04), (0.52, y + 0.28, f + 0.12), 0.24, 0.1, ROOF)
            # glasses: one band, three colours of evening
            box(0, y + 0.04, f + 0.04, 1.5, 0.46, 0.12, ROOF)
            for k, tint in enumerate(SUNSET):
                box(0, y + 0.16 - 0.12 * k, f + 0.1, 1.38, 0.12, 0.06, tint)
            box(-0.42, y + 0.06, f + 0.14, 0.07, 0.34, 0.02, WHITE, (0, 0, -28))
            box(-0.28, y + 0.06, f + 0.14, 0.03, 0.34, 0.02, WHITE, (0, 0, -28))
            for s in (1, -1):
                box(s * 0.76, y + 0.04, 0.16, 0.08, 0.14, 0.96, ROOF)
        trunk(b, SEA, chest=2.02, belt=1.3, deep=0.9, belt_paint=PAPER)
        with limb("UpperTorso"):
            plate([(-0.36, 1.46), (0.36, 1.46), (0.16, 0), (-0.16, 0)], 0.08, PAPER, 0, b.waist, 0.43)
            for s in (1, -1):
                with mirrored(s < 0):
                    plate([(0.3, 1.5), (0.72, 1.24), (0.66, 1.0), (0.14, 0.06)], 0.1, SEA2, 0, b.waist, 0.48)
            cyl(0.7, 3.18, 0.52, 0.19, 0.06, PINK, "f")  # the moon on his lapel
            cyl(0.77, 3.23, 0.54, 0.15, 0.06, SEA, "f")
            for k in range(3):  # and a skyline for a pocket square
                box(-0.84 + 0.14 * k, 3.1 + 0.07 * (k % 2), 0.49, 0.12, 0.26 + 0.14 * (k % 2), 0.06, NIGHT if k % 2 else DUSK)
            with live("window 7 0.6 0.2"):
                box(-0.7, 3.18, 0.53, 0.05, 0.07, 0.03, LIT)
        with limb("LowerTorso"):
            box(0, 2.22, 0.0, 1.38, 0.14, 0.98, ROOF)
            for s in (1, -1):
                taper(s * 0.44, 2.02, 0.0, 0.46, (0.66, 1.0), (0.56, 0.94), SEA)
        for s in (1, -1):
            arm(b, s, SEA, up=(0.72, 0.64), low=(0.5, 0.46), bare=True)
            with limb(side(s) + "UpperArm"):
                taper(s * (b.wide + 0.02), b.shoulder + 0.32, 0, 0.22, (1.0, 1.0), (0.84, 1.0), SEA)
                box(s * b.wide, b.elbow + 0.1, 0, 0.74, 0.26, 0.8, PAPER)
            leg(b, s, PAPER, up=(0.84, 0.72), low=(0.68, 0.48))
            boot(b, s, CORAL, high=0.3, size=1.0, sole=ROOF)
        with limb("RightLowerArm"):
            box(-b.wide, b.wrist + 0.12, 0, 0.52, 0.16, 0.56, Paint("#F2A33A"))
        m.rig = b.rig()
    return m


def gio():
    """Plays the bass. Curls held down by a band, and the harbour front round his jacket."""
    b = Body(hip=1.86, hips=0.42, knee=0.98, waist=2.06, shoulder=3.3, wide=1.24, elbow=2.62, wrist=1.96, neck=3.6, head=(1.52, 1.46, 1.38), skin="brown")
    hair = Paint("#33221F")
    with Model("Gio") as m:
        skull(b, neck=0)
        cap(b, hair, front=0.4, back=-0.5, lift=0.08, round_=0)
        eyes(b, apart=0.36, size=(0.21, 0.32), y=-0.02, every=4.8)
        brows(b, hair, tilt=-6, y=0.23, w=0.42, h=0.13)
        nose(b, w=0.25, h=0.22, y=-0.22)
        mouth(b, "smile", y=-0.52, w=0.44)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                spike((s * 0.02, y - 0.36, f + 0.06), (s * 0.48, y - 0.42, f + 0.02), 0.2, 0.14, hair)
            box(0, y + 0.42, 0, 1.72, 0.24, 1.58, CORAL)
            box(0, y + 0.42, 0, 1.73, 0.07, 1.59, PAPER)
            for u, v, g, r in ((-0.62, 0.84, 0.36, 0.36), (-0.1, 1.0, 0.44, 0.42), (0.5, 0.86, 0.4, 0.38), (-0.4, 1.16, -0.1, 0.44), (0.34, 1.2, -0.14, 0.46), (-0.78, 0.7, -0.3, 0.38), (0.8, 0.7, -0.3, 0.38), (0, 0.94, -0.6, 0.48),
                               (-0.6, -0.5, -0.66, 0.34), (0.6, -0.5, -0.66, 0.34), (0, -0.66, -0.76, 0.4)):
                ball(u, y + v, g, r, hair if (u * 7 + v * 5) % 2 > 0.7 else hair.light(0.1))
        trunk(b, NIGHT, chest=1.92, belt=1.74, deep=1.1, belt_paint=CORAL)
        with limb("UpperTorso"):
            skyline([(-0.66, 0.34, 0.5, [(0, 1)]), (-0.34, 0.3, 0.84, [(-1, 2), (1, 1), (0, 3)]), (0.34, 0.34, 0.66, [(0, 1), (1, 2)]), (0.68, 0.32, 0.96, [(0, 3), (-1, 1), (1, 2)])], 2.14, 0.56, tints=(DUSK, SEA2, DUSK, CORAL.dark(0.3)))
            box(0, 2.84, 0.56, 0.1, 1.3, 0.08, PAPER)
            cyl(0, 3.52, 0, 0.66, 0.24, CORAL)
            cyl(-0.5, 3.16, 0.56, 0.17, 0.06, PINK, "f")
            cyl(-0.43, 3.2, 0.58, 0.13, 0.06, NIGHT, "f")
        for s in (1, -1):
            arm(b, s, SEA, up=(0.74, 0.7), low=(0.7, 0.66), cuff=CORAL)
            with limb(side(s) + "UpperArm"):
                box(s * b.wide, b.shoulder - 0.24, 0, 0.76, 0.1, 0.77, PAPER)
            leg(b, s, Paint("#8FB0BC"), up=(0.76, 0.62), low=(0.62, 0.54), hem=Paint("#C6D8DC"))
            boot(b, s, PAPER, high=0.44, size=1.08, sole=CORAL, toe=PAPER2)
        m.rig = b.rig()
    return m


def tess():
    """Plays the drums. A cut with one long side and the moon pinned in it."""
    b = Body(hip=1.72, hips=0.38, knee=0.98, waist=1.92, shoulder=2.98, wide=1.1, elbow=2.38, wrist=1.78, neck=3.22, head=(1.58, 1.46, 1.42), skin="dark")
    hair = Paint("#4DB8AE")
    with Model("Tess") as m:
        skull(b, neck=0.28)
        cap(b, hair, front=0.4, back=-0.5, lift=0.1, round_=0.6)
        eyes(b, apart=0.38, size=(0.26, 0.4), y=-0.06, every=3.0)
        nose(b, w=0.16, h=0.14, y=-0.3)
        mouth(b, "smile", y=-0.5, w=0.4, tint=Paint("#C4566A"))
        y, f = b.face_y, b.face_f
        with limb("Head"):
            # short on one side, down to the shoulder on the other, and a fringe cut at an angle
            plate([(-0.84, 0.5), (0.84, 0.5), (0.84, -0.06), (0.3, 0.1), (-0.84, 0.3)], 0.16, hair, 0, y + 0.1, f + 0.06)
            taper(0.84, y - 0.36, 0.02, 1.7, (0.2, 1.4), (0.3, 1.4), hair, (0, 0, -3))
            triangle((0.72, y - 1.2, 0.72), (0.72, y - 1.2, -0.68), (0.8, y - 1.7, 0.6), 0.2, hair)
            box(-0.82, y + 0.0, -0.1, 0.18, 0.7, 1.1, hair)
            egg(0.94, y - 0.5, -0.1, 0.42, 1.7, 1.1, hair)
            # the moon
            with live("glow 3.2 0.25"):
                cyl(-0.62, y + 0.5, f + 0.17, 0.3, 0.08, PINK, "f")
            cyl(-0.52, y + 0.58, f + 0.2, 0.25, 0.08, hair, "f")
            for s in (1, -1):
                egg(s * 0.54, y - 0.28, f - 0.04, 0.24, 0.12, 0.1, Paint("#B8478A"))
        trunk(b, CORAL, chest=1.72, belt=1.62, deep=1.0, belt_paint=CORAL.dark(0.25), top=0.12)
        with limb("UpperTorso"):
            box(0, 2.52, 0, 1.73, 0.3, 1.04, PAPER)
            box(0, 2.52, 0, 1.74, 0.1, 1.05, SEA)
            box(-0.3, 3.1, 0, 1.06, 0.12, 0.8, b.skin)
            box(0.5, 3.12, 0, 0.34, 0.14, 1.04, CORAL.dark(0.12))
            for k in range(3):  # a little skyline under the stripe
                h = (0.26, 0.44, 0.34)[k]
                box(0.34 + 0.18 * k, 2.02 + h / 2, 0.52, 0.16, h, 0.06, NIGHT)
                with live(f"window 9 0.66 {k * 0.31:.2f}"):
                    box(0.34 + 0.18 * k, 2.02 + h - 0.1, 0.56, 0.07, 0.08, 0.04, LIT)
        with limb("LowerTorso"):
            box(0, 1.66, 0, 1.3, 0.36, 0.92, NIGHT)
        for s in (1, -1):
            arm(b, s, CORAL, up=(0.68, 0.66), low=(0.66, 0.74), cuff=CORAL.dark(0.25), glove=0.94)
            with limb(side(s) + "UpperLeg"):
                x = s * b.hips
                box(x, 1.56, 0, 0.72, 0.36, 0.84, NIGHT)
            leg(b, s, b.skin, up=(0.54, 0.46), low=(0.44, 0.44))
            with limb(side(s) + "LowerLeg"):
                for k in range(3):  # leg warmers
                    cyl(x, 0.86 - 0.19 * k, 0, 0.35 + 0.035 * k, 0.19, PAPER if k % 2 == 0 else SEA)
            boot(b, s, PAPER, high=0.3, size=1.04, sole=Paint("#F48FBF"), toe=CORAL, lift=0.04)
        sticks(b, PAPER2, SEA, 0.94)
        m.rig = b.rig()
    return m


def keyboard(legs=True):
    """What they sell: a keyboard with the town along its back edge and the moon at the end of it."""
    at = 1.56 if legs else 0.1
    box(0, at + 0.15, 0, 2.9, 0.3, 1.0, SEA)
    box(0, at + 0.02, 0, 2.98, 0.08, 1.06, ROOF)
    box(0, at + 0.1, 0.51, 2.91, 0.07, 0.02, CORAL)
    box(-0.26, at + 0.32, 0.24, 2.24, 0.06, 0.46, PAPER)
    for k in range(12):
        box(-1.28 + 0.186 * k, at + 0.325, 0.24, 0.014, 0.065, 0.47, SLATE)
        if k % 7 not in (2, 6):
            box(-1.28 + 0.186 * k, at + 0.37, 0.13, 0.1, 0.07, 0.25, ROOF)
    skyline([(-1.24, 0.34, 0.5, [(0, 1)]), (-0.9, 0.3, 0.8, [(-1, 2), (1, 1)]), (-0.56, 0.36, 0.58, [(1, 1)]), (-0.2, 0.34, 1.0, [(-1, 1), (1, 3), (-1, 3)]), (0.16, 0.34, 0.66, [(0, 2)]), (0.5, 0.3, 0.86, [(1, 1), (-1, 3)]), (0.84, 0.36, 0.5, [(0, 1)])],
            at + 0.28, -0.4, deep=0.2)
    with live("glow 3.4 0.25"):
        cyl(1.16, at + 0.86, -0.3, 0.56, 0.1, PINK, "f")
    cyl(0.96, at + 1.0, -0.26, 0.48, 0.1, NIGHT, "f")
    box(1.2, at + 0.34, 0.2, 0.42, 0.06, 0.5, ROOF)
    for k in range(4):
        cyl(1.1 + 0.2 * (k % 2), at + 0.39, 0.06 + 0.24 * (k // 2), 0.065, 0.08, (CORAL, SUNSET[0])[k % 2])
    if legs:
        for s in (1, -1):
            for g in (1, -1):
                rod((s * 1.02, 0.06, g * 0.5), (s * 0.66, at, -g * 0.3), 0.06, CORAL)
            rod((s * 1.02, 0.06, -0.62), (s * 1.02, 0.06, 0.62), 0.08, ROOF)


def display():
    plinth(NIGHT, ROOF, Paint("#6A6F8C"))
    for k in range(8):  # lit windows round the house, a railing round the roof
        if k != 0:
            with place(0, 0, 0, (0, 45 * k, 0)):
                for u in (-0.3, 0.3):
                    with live(f"window 11 0.72 {(k * 0.29 + u) % 1:.2f}"):
                        box(u, 0.46, 1.27, 0.24, 0.26, 0.04, LIT)
        with place(0, 0.86, 0, (0, 45 * k, 0)):
            if k not in (0, 1, 7):
                box(0, 0.5, 1.22, 1.04, 0.07, 0.07, PAPER)
                box(0, 0.26, 1.22, 1.04, 0.04, 0.04, PAPER)
            if k not in (0, 7):
                box(0.5, 0.26, 1.22, 0.07, 0.52, 0.07, PAPER)
    cyl(-0.78, 1.5, -0.74, 0.34, 0.7, Paint("#9A6A48"))  # the water tank
    cyl(-0.78, 1.9, -0.74, 0.37, 0.1, ROOF)
    for s, g in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
        box(-0.78 + 0.2 * s, 1.0, -0.74 + 0.2 * g, 0.06, 0.34, 0.06, ROOF)
    box(0.8, 1.02, -0.66, 0.6, 0.36, 0.5, PAPER2)
    cyl(0.8, 1.21, -0.66, 0.18, 0.04, ROOF)
    with place(0.02, 0.84, 0.12, (0, -14, 0), 0.78):
        keyboard()


ITEM = ("SM_Keyboard_Epic_PenthouseCurfew", keyboard)
MEMBERS = (coral, dorian, gio, tess)
