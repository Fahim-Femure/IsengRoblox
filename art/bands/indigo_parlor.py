"""Indigo Parlor: the small orchestra of a hotel ballroom that closed long ago. They never left: evening dress of the forties,
no feet, and hats that do not quite touch their heads."""
from people import *
from stands import plinth

PALE, SHADE = Paint("#BCB0EA"), Paint("#9A8BD2")
NIGHT, CLOTH, LILAC = Paint("#2C2947"), Paint("#45407A"), Paint("#7D74BE")
IVORY, BRASS, PLUM = Paint("#F6ECDA"), Paint("#E0AE52"), Paint("#8A3566")
VIOLET, SOFT = Paint("#A07CFF", "n"), Paint("#D5C4FF", "n")
DEEP = Paint("#2A2350")


def opal():
    """Sings. An hourglass: a gown in tiers that fade before they reach the floor."""
    b = Body(waist=2.56, shoulder=3.62, wide=0.94, elbow=2.94, wrist=2.3, neck=3.86, head=(1.46, 1.48, 1.34), skin=PALE, floats=0.35)
    with Model("Opal") as m:
        skull(b, back=False, ears=False, neck=0.24)
        cap(b, NIGHT, front=0.46, back=-0.5, lift=0.06, sides=False, round_=0)
        eyes(b, apart=0.34, size=(0.22, 0.34), y=-0.06, tint=DEEP, every=4.6)
        brows(b, NIGHT, tilt=-8, y=0.25, w=0.34, h=0.06)
        nose(b, w=0.14, h=0.13, y=-0.29)
        cheeks(b, Paint("#C39BDD"), y=-0.28)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):  # lashes, and a painted mouth
                box(s * 0.5, y + 0.1, f + 0.02, 0.2, 0.06, 0.08, DEEP, (0, 0, s * 28))
                egg(s * 0.07, y - 0.49, f + 0.0, 0.18, 0.12, 0.1, PLUM, (0, 0, s * -14))
            egg(0, y - 0.54, f - 0.0, 0.22, 0.1, 0.1, PLUM)
            # hair of 1944: one large roll over the forehead and a small one beside it, a page-boy curl in the neck
            for u, v, r in ((-0.26, 0.86, 0.56), (0.5, 0.72, 0.38)):
                cyl(u, y + v, 0.3, r, 1.1, NIGHT, "f")
                cyl(u, y + v, 0.86, r * 0.72, 0.06, CLOTH, "f")
                cyl(u + 0.07, y + v - 0.05, 0.89, r * 0.5, 0.06, NIGHT, "f")
                cyl(u + 0.1, y + v - 0.08, 0.92, r * 0.24, 0.06, CLOTH, "f")
            for s in (1, -1):
                egg(s * 0.78, y - 0.1, -0.1, 0.42, 1.2, 0.86, NIGHT)
                cyl(s * 0.9, y - 0.56, -0.42, 0.22, 0.06, LILAC, "u")
            cyl(0, y - 0.56, -0.42, 0.36, 1.78, NIGHT, "u")
            # a gardenia with a light in it
            with place(0.88, y + 0.3, 0.52, (0, 40, 0)):
                for k in range(5):
                    with place(0, 0, 0, (0, 0, 72 * k)):
                        egg(0, 0.2, 0, 0.28, 0.34, 0.12, IVORY)
                with live("glow 3.4 0.25"):
                    ball(0, 0, 0.08, 0.13, VIOLET)
            for s in (1, -1):
                with live(f"bob 0 0.02 0  2.2 {s}"):
                    egg(s * 0.76, y - 0.66, 0.3, 0.14, 0.26, 0.14, IVORY)  # pearl drops
        with limb("UpperTorso"):
            taper(0, 3.08, 0, 1.06, (0.84, 0.72), (1.3, 0.72), CLOTH)
            plate([(-0.5, 0.24), (0, 0.02), (0.5, 0.24), (0.3, 0.52), (-0.3, 0.52)], 0.1, LILAC, 0, 3.12, 0.38)  # a wide collar
            with live("glow 2.6 0.3"):
                ball(0, 3.2, 0.46, 0.1, VIOLET)
            box(0, 3.66, 0, 1.0, 0.24, 0.56, PALE)
            cyl(0, 3.84, 0.0, 0.36, 0.1, IVORY)  # pearls
            # a white stole that slid off her shoulders
            for k, (u, v, g, w) in enumerate(((-1.02, 2.96, 0.3, 0.5), (-1.24, 3.2, -0.1, 0.54), (-0.8, 3.26, -0.5, 0.58), (0, 3.2, -0.58, 0.64), (0.8, 3.26, -0.5, 0.58), (1.24, 3.2, -0.1, 0.54), (1.02, 2.96, 0.3, 0.5))):
                egg(u, v, g, w * 1.2, w, w, IVORY if k % 2 else IVORY.dark(0.06))
        tiers(b, [(0.5, 2.66, 2.3, 0), (0.68, 2.34, 1.96, 0), (0.86, 2.0, 1.6, 0.0), (1.04, 1.64, 1.22, 0.25), (1.2, 1.26, 0.84, 0.5), (1.34, 0.88, 0.5, 0.74)], CLOTH, LILAC)
        with limb("LowerTorso"):  # a bow at her waist
            for s in (1, -1):
                triangle((0.16, 2.54, 0.5), (0.16 + s * 0.46, 2.76, 0.5), (0.16 + s * 0.46, 2.34, 0.5), 0.12, LILAC)
            box(0.16, 2.54, 0.53, 0.16, 0.2, 0.14, IVORY)
        for s in (1, -1):  # gloves past the elbow
            arm(b, s, PALE, hand=IVORY, up=(0.44, 0.4), low=(0.42, 0.4), glove=0.86)
            with limb(side(s) + "LowerArm"):
                box(s * b.wide, 2.62, 0, 0.45, 0.66, 0.5, IVORY)
                box(s * b.wide, 2.94, 0, 0.52, 0.1, 0.56, LILAC)
        m.rig = b.rig()
    return m


def basil():
    """Plays the piano. One long upright line: tails, a stiff shirt, and a top hat that hovers."""
    b = Body(waist=2.5, shoulder=3.86, wide=0.98, elbow=3.08, wrist=2.34, neck=4.14, head=(1.24, 1.64, 1.24), skin=PALE, floats=0.45)
    with Model("Basil") as m:
        skull(b, neck=0.24, back=True, bald=True)
        eyes(b, apart=0.28, size=(0.17, 0.3), y=0.06, tint=DEEP, lid=0.3, every=5.8)
        brows(b, IVORY, tilt=-14, y=0.4, w=0.34, h=0.1, lift=0.12)
        nose(b, w=0.2, h=0.42, d=0.34, y=-0.14)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):  # a moustache with wax in it, and white hair over the ears
                horn([(s * 0.04, y - 0.38, f + 0.06), (s * 0.34, y - 0.46, f + 0.08), (s * 0.62, y - 0.36, f + 0.04), (s * 0.7, y - 0.14, f + 0.02)], 0.1, 0.03, IVORY)
                egg(s * 0.66, y + 0.2, -0.16, 0.36, 0.8, 0.84, IVORY)
            box(0, y - 0.6, f - 0.03, 0.22, 0.06, 0.1, PLUM)
            ring(0.28, y + 0.06, f + 0.1, 0.25, 0.035, BRASS, "f", 9)  # his monocle on its chain
            hose([(0.5, y - 0.06, f + 0.1), (0.66, y - 0.8, f + 0.06), (0.4, y - 1.3, 0.56)], 0.025, BRASS, joints=False)
            with live("bob 0 0.13 0  1.9 0"):
                cyl(0, y + 1.0, 0, 0.98, 0.1, NIGHT)
                cyl(0, y + 1.5, 0, 0.64, 1.0, NIGHT)
                cyl(0, y + 1.14, 0, 0.67, 0.2, LILAC)
                cyl(0, y + 2.01, 0, 0.68, 0.06, CLOTH)
                with live("glow 2.8 0.3"):
                    egg(0.44, y + 1.2, 0.56, 0.24, 0.3, 0.14, VIOLET)
        trunk(b, NIGHT, chest=1.62, belt=1.06, deep=0.84, belt_paint=NIGHT)
        with limb("UpperTorso"):
            plate([(-0.34, 1.5), (0.34, 1.5), (0.2, 0.1), (0, 0), (-0.2, 0.1)], 0.1, IVORY, 0, b.waist + 0.02, 0.42)
            for s in (1, -1):
                with mirrored(s < 0):
                    plate([(0.24, 1.52), (0.62, 1.2), (0.56, 0.98), (0.1, 0.1)], 0.1, CLOTH, 0, b.waist, 0.48)
                spike((s * 0.02, 3.9, 0.52), (s * 0.42, 3.94, 0.5), 0.3, 0.12, IVORY)
                triangle((s * 0.02, 3.9, 0.52), (s * 0.4, 4.06, 0.5), (s * 0.4, 3.74, 0.5), 0.12, IVORY)
            box(0, 3.9, 0.56, 0.14, 0.18, 0.12, LILAC)
            for k in range(3):
                ball(0, 3.5 - 0.28 * k, 0.48, 0.045, BRASS)
        with limb("LowerTorso"):
            for s in (1, -1):  # the tails of his coat
                with live(f"swing {s * 0.3} 2.5 -0.4  1 0 0  5 2.4 {s}"):
                    with mirrored(s < 0):
                        plate([(0.02, 0), (0.56, 0), (0.46, -1.5), (0.2, -1.72)], 0.12, NIGHT, 0, 2.56, -0.42, (8, 0, 0))
        mist([(0, 2.1, 0, 1.06, 0.96, 0.0), (0.03, 1.66, -0.06, 0.94, 0.9, 0.2), (0.08, 1.22, -0.16, 0.78, 0.84, 0.42), (0.02, 0.84, -0.32, 0.58, 0.7, 0.62), (-0.1, 0.56, -0.5, 0.38, 0.5, 0.78)], LILAC)
        for s in (1, -1):
            arm(b, s, NIGHT, hand=IVORY, up=(0.56, 0.5), low=(0.5, 0.5), glove=1.0)
            with limb(side(s) + "LowerArm"):
                box(s * b.wide, b.wrist + 0.06, 0, 0.56, 0.14, 0.6, IVORY)
        m.rig = b.rig()
    return m


def dov():
    """Plays the bass. A moon in a zoot suit: the widest shoulders in the hotel and a hat too small for him."""
    b = Body(waist=1.9, shoulder=3.1, wide=1.44, elbow=2.42, wrist=1.74, neck=3.42, head=(1.72, 1.4, 1.5), skin=PALE, floats=0.4)
    stripe = Paint("#8D84CC")
    with Model("Dov") as m:
        skull(b, neck=0)
        cap(b, NIGHT, front=0.56, back=0.0, lift=0.06, out=0.05, round_=0.4)
        eyes(b, apart=0.36, size=(0.17, 0.25), y=0.04, tint=DEEP, every=3.9)
        brows(b, NIGHT, tilt=6, y=0.34, w=0.36, h=0.1)
        nose(b, w=0.32, h=0.26, d=0.36, y=-0.16)
        mouth(b, "smile", y=-0.42, w=0.62, tint=DEEP)
        cheeks(b, Paint("#C39BDD"), apart=0.62, y=-0.22, size=0.34)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            egg(0, y - 0.62, 0.1, 1.5, 0.52, 1.2, SHADE)  # a second chin
            for s in (1, -1):  # small round glasses
                ring(s * 0.36, y + 0.04, f + 0.08, 0.24, 0.035, BRASS, "f", 8)
            box(0, y + 0.08, f + 0.08, 0.26, 0.05, 0.05, BRASS)
            with live("bob 0 0.1 0  2.3 1"):
                with place(0.16, y + 0.92, 0, (0, 0, -9)):
                    cyl(0, 0, 0, 1.0, 0.1, CLOTH)
                    cyl(0, 0.28, 0, 0.66, 0.5, CLOTH)
                    cyl(0, 0.12, 0, 0.69, 0.16, IVORY)
                    cyl(0, 0.54, 0, 0.5, 0.06, CLOTH.dark())
                    spike((-0.6, 0.2, 0.2), (-0.9, 1.0, 0.0), 0.26, 0.06, LILAC)
        # the jacket: pads like a shelf, long down to where his knees would be
        with limb("UpperTorso"):
            soft(0, 2.5, 0.06, 2.06, 1.3, 1.56, 0.46, CLOTH)
            taper(0, 3.2, 0, 0.3, (2.5, 1.06), (2.0, 1.06), CLOTH)
            box(0, 2.54, 0.86, 0.62, 1.2, 0.1, IVORY)
            for s in (1, -1):
                with mirrored(s < 0):
                    plate([(0.16, 1.24), (0.56, 1.3), (0.8, 0.86), (0.56, 0.7), (0.16, 0.0)], 0.12, NIGHT, 0, 2.0, 0.92)
                for u in (0.72, 0.96):
                    box(s * u, 2.5, 0.8 if u < 0.8 else 0.66, 0.045, 1.26, 0.1, stripe)
            plate([(-0.14, 0.9), (0.14, 0.9), (0.28, 0.16), (0, -0.06), (-0.28, 0.16)], 0.08, PLUM, 0, 2.1, 0.94)
            with live("glow 3.1 0.3"):
                plate([(0, 0.14), (0.14, 0), (0, -0.14), (-0.14, 0)], 0.06, VIOLET, 0, 2.5, 1.0)
        with limb("LowerTorso"):
            soft(0, 1.6, 0.06, 2.2, 0.62, 1.64, 0.5, CLOTH)
            box(0, 1.9, 0.1, 2.12, 0.1, 1.6, NIGHT)
            # the chain of his watch, down and up again
            hose(smooth([(0.66, 1.9, 0.94), (0.5, 1.2, 1.06), (0.1, 0.96, 1.08), (-0.3, 1.34, 1.02)], 2), 0.045, BRASS, joints=False)
            cyl(-0.3, 1.34, 1.02, 0.17, 0.08, BRASS, "f")
        mist([(0, 1.24, 0, 1.8, 0.9, 0.1), (-0.06, 0.92, -0.1, 1.46, 0.8, 0.36), (-0.02, 0.66, -0.26, 1.04, 0.62, 0.58), (0.12, 0.46, -0.46, 0.62, 0.44, 0.76)], LILAC, beat=3.3)
        for s in (1, -1):
            arm(b, s, CLOTH, hand=PALE, up=(0.86, 0.72), low=(0.68, 0.58), glove=1.2)
            with limb(side(s) + "LowerArm"):
                box(s * b.wide, b.wrist + 0.08, 0, 0.66, 0.16, 0.76, IVORY)
        m.rig = b.rig()
    return m


def pim():
    """Plays the drums. The bellhop: small, square and in uniform, with the keys of all the rooms turning round him."""
    b = Body(waist=1.66, shoulder=2.7, wide=0.98, elbow=2.1, wrist=1.54, neck=2.96, head=(1.62, 1.46, 1.44), skin=PALE, floats=0.4)
    coat, edge = Paint("#8B3A63"), Paint("#5E2547")
    with Model("Pim") as m:
        skull(b, neck=0)
        cap(b, NIGHT, front=0.42, back=-0.3, lift=0.12)
        eyes(b, apart=0.38, size=(0.27, 0.42), y=-0.04, tint=DEEP, every=2.9)
        brows(b, NIGHT, tilt=-10, y=0.34, w=0.32, h=0.08, lift=0.05)
        nose(b, w=0.15, h=0.13, y=-0.28)
        mouth(b, "open", y=-0.48, w=0.34, tint=DEEP)
        cheeks(b, Paint("#C39BDD"), y=-0.3)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for k in (-1, 0, 1):
                triangle((k * 0.44 - 0.3, y + 0.5, f + 0.05), (k * 0.44 + 0.3, y + 0.5, f + 0.05), (k * 0.44 - 0.1, y + 0.24, f + 0.06), 0.12, NIGHT)
            for s in (1, -1):
                box(s * 0.79, y - 0.2, 0.28, 0.06, 1.3, 0.08, BRASS, (0, 0, s * 4))  # the strap of his hat
            with live("bob 0 0.08 0  2.7 2"):
                with place(-0.1, y + 1.08, 0.04, (0, 0, 8)):
                    cyl(0, 0, 0, 0.66, 0.5, coat)
                    cyl(0, -0.2, 0, 0.7, 0.14, BRASS)
                    cyl(0, 0.27, 0, 0.58, 0.08, edge)
                    with live("glow 2.1 0.3"):
                        ball(0, 0.36, 0, 0.13, VIOLET)
        trunk(b, coat, chest=1.5, belt=1.3, deep=0.96, belt_paint=edge, top=0.18)
        with limb("UpperTorso"):
            box(0, 2.92, 0.02, 0.98, 0.26, 0.96, edge)
            box(0, 2.28, 0.49, 0.72, 1.1, 0.06, edge)
            for k in range(3):
                for s in (1, -1):
                    ball(s * (0.36 - 0.03 * k), 2.66 - 0.34 * k, 0.53, 0.09, BRASS)
                box(0, 2.66 - 0.34 * k, 0.53, 0.5 - 0.06 * k, 0.06, 0.05, BRASS)
        mist([(0, 1.4, 0, 1.34, 0.86, 0.0), (0.05, 1.06, -0.08, 1.12, 0.78, 0.3), (0.1, 0.74, -0.24, 0.82, 0.64, 0.54), (-0.02, 0.5, -0.46, 0.5, 0.44, 0.76)], LILAC, beat=2.4)
        with limb("LowerTorso"):
            with live("spin 0 1.7 0  0 1 0  46"):  # the keys
                for k, (a, v) in enumerate(((0, 1.5), (120, 1.9), (240, 1.66))):
                    with place(0, v, 0, (0, a, 0)):
                        with place(0, 0, 1.5, (0, 0, 24 - 30 * k)):
                            cyl(0, 0.2, 0, 0.18, 0.07, BRASS, "f")
                            cyl(0, 0.2, 0, 0.08, 0.09, NIGHT, "f")
                            box(0, -0.16, 0, 0.07, 0.48, 0.07, BRASS)
                            box(0.1, -0.32, 0, 0.16, 0.08, 0.06, BRASS)
        for s in (1, -1):
            arm(b, s, coat, hand=IVORY, up=(0.56, 0.52), low=(0.52, 0.54), cuff=BRASS, glove=0.96)
            with limb(side(s) + "UpperArm"):
                cyl(s * b.wide, b.shoulder + 0.3, 0, 0.4, 0.12, BRASS)
        sticks(b, IVORY, BRASS, 0.96)
        m.rig = b.rig()
    return m


def microphone():
    """What they sell: a condenser microphone with a fan for a grille, and somebody in it who has not left."""
    for r, v, h, tint in ((0.72, 0.07, 0.14, NIGHT), (0.58, 0.19, 0.12, BRASS), (0.46, 0.3, 0.12, NIGHT)):
        cyl(0, v, 0, r, h, tint)
    rod((0, 0.3, 0), (0, 1.2, 0), 0.08, BRASS)
    for v in (0.62, 0.9):
        cyl(0, v, 0, 0.14, 0.07, NIGHT)
    cyl(0, 1.2, 0, 0.3, 0.14, NIGHT)
    for s in (1, -1):  # the fork that holds it
        rod((s * 0.2, 1.24, 0), (s * 0.86, 1.56, 0), 0.05, BRASS)
        rod((s * 0.86, 1.56, 0), (s * 0.86, 1.9, 0), 0.05, BRASS)
        cyl(s * 0.84, 1.9, 0, 0.12, 0.14, BRASS, "u")
    # the body: a fan that opens upwards out of a stepped foot
    box(0, 1.32, 0, 0.86, 0.12, 0.5, BRASS)
    box(0, 1.5, 0, 1.2, 0.3, 0.6, NIGHT)
    box(0, 1.66, 0, 1.5, 0.08, 0.66, BRASS)
    cyl(0, 1.84, -0.02, 0.8, 0.36, NIGHT, "f")
    with live("glow 3.0 0.35"):
        cyl(0, 1.84, 0.12, 0.66, 0.1, VIOLET, "f")
    for k in range(9):
        with place(0, 1.66, 0.2, (0, 0, 80 - 20 * k)):
            plate([(-0.03, 0.1), (0.03, 0.1), (0.13, 0.98), (-0.13, 0.98)], 0.1, IVORY if k % 2 else BRASS)
    cyl(0, 1.7, 0.27, 0.24, 0.1, BRASS, "f")
    cyl(0, 1.7, 0.33, 0.14, 0.06, NIGHT, "f")
    with live("bob 0 0.07 0  2.3 0"):  # a hat that hovers over it
        cyl(0, 2.88, 0, 0.36, 0.06, NIGHT)
        cyl(0, 3.08, 0, 0.23, 0.36, NIGHT)
        cyl(0, 2.95, 0, 0.245, 0.08, LILAC)


def display():
    plinth(CLOTH, NIGHT, Paint("#4A3350"))
    n = 4
    for i in range(n):  # the dance floor
        for k in range(n):
            if (i + k) % 2 == 0:
                box((i - 1.5) * 0.44, 0.865, (k - 1.5) * 0.44, 0.44, 0.05, 0.44, IVORY.dark(0.1))
    rod((-1.1, 4.2, -0.7), (1.1, 4.2, -0.7), 0.06, BRASS)
    for s in (1, -1):  # what is left of the curtain
        rod((s * 1.1, 0.84, -0.7), (s * 1.1, 4.3, -0.7), 0.07, BRASS)
        ball(s * 1.1, 4.4, -0.7, 0.13, BRASS)
        for k in range(3):
            cyl(s * (0.94 - 0.2 * k), 3.5 + 0.1 * k, -0.7 + 0.05 * (k % 2), 0.13, 1.3 - 0.2 * k, PLUM if k % 2 else PLUM.dark(0.15))
        cyl(s * 0.98, 1.95, -0.68, 0.16, 1.9, PLUM.dark(0.15))
        cyl(s * 0.84, 1.95, -0.62, 0.13, 1.8, PLUM)
        box(s * 0.92, 2.8, -0.64, 0.46, 0.12, 0.36, BRASS)
    with place(0, 0.88, 0.1):
        microphone()


ITEM = ("SM_Mic_Epic_IndigoParlor", microphone)
MEMBERS = (opal, basil, dov, pim)
