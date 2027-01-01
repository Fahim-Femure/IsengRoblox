"""Static Porch: a talk show that goes out at midnight from somebody's front porch. The host has not left his rocking chair in
years, the neighbour brings the lantern, and the one who always calls in has come over."""
from people import *
from stands import plinth

WOOD, WOOD2, PLANK = Paint("#8A5A34"), Paint("#6A4226"), Paint("#B9844F")
KNIT, KNIT2 = Paint("#D98A34"), Paint("#A8612A")
LINEN, LINEN2 = Paint("#F3E7D1"), Paint("#D9C8A8")
IRON, DARK = Paint("#45434A"), Paint("#2B2A2E")
GLOW, BULB = Paint("#FFC46B", "n"), Paint("#FFE3B0", "n")
WHITE_HAIR = Paint("#F1ECE4")
DENIM, DENIM2 = Paint("#4F6278"), Paint("#3A4A5E")


def gus():
    """Talks. He wears his chair, and the radio he talks into and out of."""
    b = Body(hip=1.66, hips=0.46, knee=0.88, waist=1.86, shoulder=3.06, wide=1.28, elbow=2.4, wrist=1.74, neck=3.34, head=(1.62, 1.46, 1.44), skin="fair")
    with Model("Gus") as m:
        skull(b, neck=0, ears=False, back=True, bald=True)
        eyes(b, apart=0.36, size=(0.18, 0.28), y=0.04, lid=0.3, every=5.0)
        brows(b, WHITE_HAIR, tilt=-10, y=0.34, w=0.44, h=0.16)
        nose(b, w=0.34, h=0.32, d=0.4, y=-0.16, tint=Paint("#E79A7C"))
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):  # a moustache over the whole mouth, tufts at the back
                with mirrored(s < 0):
                    plate([(0, 0), (0.34, 0.04), (0.62, -0.28), (0.44, -0.46), (0.06, -0.34)], 0.24, WHITE_HAIR, 0, y - 0.3, f + 0.04)
                egg(s * 0.78, y + 0.08, -0.36, 0.4, 0.84, 0.8, WHITE_HAIR)
                ring(s * 0.36, y + 0.02, f + 0.1, 0.25, 0.035, IRON, "f", 7)  # half-moon glasses would fall off
            box(0, y + 0.06, f + 0.1, 0.24, 0.05, 0.05, IRON)
            # head phones out of wood
            ring(0, y + 0.08, 0.0, 1.0, 0.09, WOOD2, "f", 6, arc=(0, 180))
            for s in (1, -1):
                cyl(s * 0.94, y + 0.0, 0.0, 0.44, 0.3, WOOD, "u")
                cyl(s * 1.12, y + 0.0, 0.0, 0.3, 0.08, KNIT, "u")
            rod((1.06, y + 0.3, 0), (1.5, y + 1.76, -0.1), 0.035, IRON)
            with live("window 1.6 0.5 0"):
                ball(1.52, y + 1.82, -0.1, 0.12, GLOW)
        # cardigan over pyjamas
        trunk(b, KNIT, chest=1.96, belt=1.9, deep=1.24, belt_paint=KNIT2)
        with limb("UpperTorso"):
            box(0, 2.6, 0.6, 0.72, 1.36, 0.1, LINEN)
            for u in (-0.2, 0, 0.2):
                box(u, 2.9, 0.66, 0.07, 0.8, 0.02, DENIM)
            # the radio
            box(0, 2.2, 0.92, 1.42, 0.92, 0.42, WOOD)
            box(0, 2.68, 0.92, 1.5, 0.1, 0.48, WOOD2)
            box(0, 2.2, 1.14, 1.28, 0.78, 0.04, PLANK)
            cyl(-0.3, 2.2, 1.17, 0.3, 0.05, LINEN2, "f")
            for k in (-1, 1):
                box(-0.3, 2.2 + 0.1 * k, 1.2, 0.5, 0.06, 0.03, WOOD2)
            with live("glow 2.7 0.25"):
                box(0.34, 2.38, 1.17, 0.46, 0.26, 0.05, GLOW)
            with live("swing 0.34 2.24 1.2  0 0 1  34 3.1"):
                box(0.34, 2.38, 1.21, 0.035, 0.26, 0.03, Paint("#C8402F"))
            for s in (1, -1):
                cyl(0.34 + s * 0.13, 2.0, 1.2, 0.085, 0.1, WOOD2, "f")
                bar((s * 0.66, 2.66, 0.92), (s * 0.72, 3.3, 0.5), 0.12, 0.06, WOOD2, up=(0, 0.5, 1))
            # the back of his chair goes where he goes
            for s in (1, -1):
                box(s * 1.02, 3.0, -0.86, 0.2, 3.6, 0.2, WOOD, (3, 0, 0))
                ball(s * 1.02, 4.9, -0.96, 0.19, WOOD)
            box(0, 4.56, -0.94, 2.0, 0.44, 0.14, WOOD)
            box(0, 1.9, -0.8, 2.0, 0.26, 0.14, WOOD)
            for k in range(3):
                box(-0.6 + 0.6 * k, 3.2, -0.87, 0.26, 2.5, 0.1, PLANK, (3, 0, 0))
            box(0.66, 4.4, -0.8, 0.8, 0.9, 0.16, DENIM, (3, 0, 0))  # a blanket over it
        for s in (1, -1):
            arm(b, s, KNIT, up=(0.78, 0.74), low=(0.72, 0.74), cuff=KNIT2)
            leg(b, s, LINEN, up=(0.82, 0.76), low=(0.76, 0.84))
            x = s * b.hips
            with limb(side(s) + "LowerLeg"):
                box(x, 0.66, 0, 0.07, 0.6, 0.9, DENIM)
            with limb(side(s) + "Foot"):  # slippers with ears
                toecap(x, 0.06, 0.14, 0.72, 0.12, 1.14, DARK)
                egg(x, 0.26, 0.18, 0.74, 0.5, 1.16, WHITE_HAIR)
                for q in (1, -1):
                    egg(x + q * 0.16, 0.62, 0.42, 0.16, 0.6, 0.1, WHITE_HAIR, (-20, 0, q * -14))
                    ball(x + q * 0.14, 0.36, 0.68, 0.045, DARK)
                ball(x, 0.28, 0.76, 0.06, Paint("#E58F8F"))
        with limb("LeftHand"):  # his tea
            with live(f"hang {b.wide} {b.wrist - 0.1:.2f} 0.5"):
                cyl(b.wide, b.wrist - 0.1, 0.5, 0.22, 0.42, DENIM)
                cyl(b.wide, b.wrist + 0.12, 0.5, 0.18, 0.02, WOOD2)
        m.rig = b.rig()
    return m


def maude():
    """Talks. From next door, in her dressing gown and with her hair in rollers; the moths come with the lantern."""
    b = Body(hip=1.3, hips=0.4, knee=0.74, waist=1.96, shoulder=2.94, wide=1.14, elbow=2.32, wrist=1.7, neck=3.16, head=(1.54, 1.44, 1.4), skin="deep")
    hair, roller = Paint("#A59BB8"), Paint("#E58F8F")
    with Model("Maude") as m:
        skull(b, neck=0)
        cap(b, hair, front=0.42, back=-0.4, lift=0.1, round_=0)
        eyes(b, apart=0.37, size=(0.22, 0.34), y=-0.06, every=4.2)
        nose(b, w=0.22, h=0.2, y=-0.26)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            egg(0, y - 0.5, f, 0.34, 0.14, 0.1, Paint("#C8402F"))
            for s in (1, -1):  # glasses with wings
                with mirrored(s < 0):
                    plate([(0.1, 0.13), (0.62, 0.2), (0.8, 0.4), (0.72, 0.1), (0.62, 0.06), (0.12, 0.03)], 0.08, KNIT, 0, y + 0.04, f + 0.08)
                    bar((0.12, y + 0.1, f + 0.08), (0.16, y - 0.24, f + 0.08), 0.05, 0.05, KNIT)
                    bar((0.16, y - 0.24, f + 0.08), (0.56, y - 0.24, f + 0.08), 0.05, 0.05, KNIT)
                    bar((0.56, y - 0.24, f + 0.08), (0.66, y + 0.14, f + 0.08), 0.05, 0.05, KNIT)
                ball(s * 0.84, y - 0.4, 0.06, 0.1, KNIT)
            # the tower of hair, and its rollers
            egg(0, y + 0.84, -0.06, 1.66, 0.96, 1.5, hair)
            egg(0, y + 1.32, -0.06, 1.24, 0.9, 1.16, hair.light(0.12))
            egg(0, y + 1.7, -0.06, 0.74, 0.6, 0.72, hair)
            for u, v, g, turned, r in ((-0.42, 0.72, 0.56, 0, 0.22), (0.42, 0.72, 0.56, 0, 0.22), (0, 1.16, 0.5, 0, 0.21), (-0.86, 0.62, -0.1, 90, 0.22), (0.86, 0.62, -0.1, 90, 0.22)):
                with place(u, y + v, g, (0, turned, 0)):
                    cyl(0, 0, 0, r, 0.66, roller if u or v > 1 else KNIT, "u")
                    cyl(0, 0, 0, r * 0.56, 0.7, roller.dark(0.35), "u")
        with limb("UpperTorso"):
            taper(0, 2.52, 0, 1.24, (1.5, 1.0), (1.4, 0.9), LINEN)
            # a knitted shawl, pinned in front
            for s in (1, -1):
                with mirrored(s < 0):
                    plate([(0, 0.0), (0.84, 0.34), (0.96, -0.3), (0.1, -0.86)], 0.14, KNIT, 0, 2.96, 0.52)
                    plate([(0.06, -0.72), (0.96, -0.16), (0.96, -0.3), (0.06, -0.94)], 0.16, KNIT2, 0, 2.96, 0.54)
            box(0, 2.86, -0.5, 1.9, 0.9, 0.14, KNIT)
            plate([(-0.95, 0), (0.95, 0), (0, -0.86)], 0.14, KNIT, 0, 2.44, -0.5)
            ball(0, 2.86, 0.64, 0.12, Paint("#C8402F"))
        with limb("LowerTorso"):  # down to the floor, with a hem
            taper(0, 1.18, 0, 1.8, (2.06, 1.6), (1.36, 1.0), LINEN)
            box(0, 0.36, 0, 2.1, 0.2, 1.64, LINEN2)
            box(0, 2.0, 0, 1.44, 0.16, 1.08, KNIT2)
        for s in (1, -1):
            arm(b, s, LINEN, up=(0.66, 0.62), low=(0.6, 0.72), cuff=LINEN2, cap=True)
            with limb(side(s) + "UpperArm"):
                box(s * b.wide, b.shoulder + 0.1, 0, 0.78, 0.56, 0.92, KNIT)
            with limb(side(s) + "Foot"):
                egg(s * b.hips, 0.16, 0.44, 0.56, 0.34, 1.0, roller)
        with limb("RightHand"):  # the lantern
            u, v, g = -b.wide, b.wrist - 0.66, 0.3
            with live(f"hang {u} {b.wrist - 0.2:.2f} {g}"):
                ring(u, v + 0.36, g, 0.2, 0.03, IRON, "f", 6, arc=(0, 180))
                cyl(u, v + 0.3, g, 0.3, 0.1, IRON)
                cyl(u, v + 0.4, g, 0.2, 0.12, IRON)
                cyl(u, v - 0.34, g, 0.32, 0.12, IRON)
                with live("glow 1.5 0.25"):
                    egg(u, v - 0.02, g, 0.36, 0.52, 0.36, BULB)
                for a in range(45, 405, 90):
                    box(u + 0.27 * math.cos(math.radians(a)), v - 0.02, g + 0.27 * math.sin(math.radians(a)), 0.05, 0.6, 0.05, IRON)
                for k, (R, lift, speed) in enumerate(((0.5, 0.2, 150), (0.58, -0.16, -110))):  # moths
                    with live(f"spin {u:.2f} {v + lift:.2f} {g}  {0.2 - 0.3 * k:.1f} 1 0  {speed}"):
                        with place(u - R, v + lift, g, (0, 90 * (1 if speed > 0 else -1), 0)):
                            for s in (1, -1):
                                box(s * 0.11, 0.05, 0, 0.2, 0.03, 0.22, Paint("#E9C7A0"), (0, 0, s * 24))
                            egg(0, 0, 0, 0.07, 0.07, 0.22, WOOD)
        m.rig = b.rig()
    return m


def emmet():
    """Talks. The voice that calls every night: long legs, a straw hat with an aerial, and still on the line."""
    b = Body(hip=2.24, hips=0.38, knee=1.18, waist=2.46, shoulder=3.6, wide=1.04, elbow=2.9, wrist=2.22, neck=3.88, head=(1.44, 1.5, 1.34), skin="tan")
    ginger = Paint("#C65B2A")
    with Model("Emmet") as m:
        skull(b, neck=0.28)
        cap(b, ginger, front=0.4, back=-0.3, lift=0.04, sides=False)
        eyes(b, apart=0.35, size=(0.2, 0.3), y=0.0, every=3.5)
        brows(b, ginger, tilt=-8, y=0.27, w=0.36, h=0.11, lift=0.08)
        nose(b, w=0.22, h=0.28, d=0.32, y=-0.18)
        mouth(b, "smile", y=-0.46, w=0.52)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                for k in range(2):
                    ball(s * (0.44 + 0.13 * k), y - 0.2 - 0.07 * (k % 2), f - 0.01, 0.035, ginger.dark(0.1))
                spike((s * 0.7, y + 0.4, 0.3), (s * 0.94, y - 0.12, 0.36), 0.34, 0.24, ginger)
            rod((0.2, y - 0.46, f), (0.62, y - 0.58, f + 0.34), 0.03, MUSTARD)  # a straw
            # the hat and its rabbit ears
            with place(0, y + 0.62, 0, (-7, 0, 4)):
                cyl(0, 0, 0, 1.34, 0.1, Paint("#E2BE7C"))
                cyl(0, 0.02, 0, 1.1, 0.12, Paint("#CFA65E"))
                cyl(0, 0.36, 0, 0.74, 0.64, Paint("#E2BE7C"))
                cyl(0, 0.14, 0, 0.77, 0.18, KNIT2)
                box(0, 0.74, 0, 0.44, 0.2, 0.34, DARK)
                for s in (1, -1):
                    rod((s * 0.1, 0.8, 0), (s * 0.94, 2.0, 0), 0.035, SILVER)
                    with live(f"window 1.1 0.5 {0.0 if s > 0 else 0.5}"):
                        ball(s * 0.95, 2.02, 0, 0.11, GLOW)
            # the receiver at his ear
            with place(0.96, y - 0.1, 0.16, (0, 0, -8)):
                box(0, 0, 0, 0.16, 1.1, 0.2, DARK)
                cyl(-0.1, 0.46, 0, 0.23, 0.24, DARK, "u")
                cyl(-0.1, -0.5, 0.04, 0.23, 0.24, DARK, "u")
        # dungarees over a striped vest
        with limb("UpperTorso"):
            taper(0, 3.14, 0, 1.36, (1.14, 0.8), (1.5, 0.8), LINEN)
            for k in range(3):
                v = 3.0 + 0.27 * k
                box(0, v, 0, 1.14 + 0.36 * (v - 2.46) / 1.36 + 0.02, 0.11, 0.82, KNIT)
            box(0, 2.86, 0.42, 0.86, 0.86, 0.08, DENIM)
            box(0, 2.92, 0.47, 0.44, 0.36, 0.05, DENIM2)
            for s in (1, -1):
                bar((s * 0.34, 3.24, 0.45), (s * 0.44, 3.84, 0.3), 0.18, 0.08, DENIM, up=(0, 0.3, 1))
                cyl(s * 0.34, 3.22, 0.5, 0.08, 0.05, GOLDEN, "f")
            # the cord, all the way down to the telephone on his belt
            pts = smooth([(0.92, 4.1, 0.24), (1.0, 3.5, 0.6), (0.7, 2.9, 0.72), (0.62, 2.5, 0.66)], 3)
            hose([(p[0] + (0.1 if k % 2 else -0.1), p[1], p[2] + 0.06) for k, p in enumerate(pts)], 0.05, DARK, joints=False)
        with limb("LowerTorso"):
            box(0, 2.34, 0, 1.2, 0.5, 0.86, DENIM)
            box(0.56, 2.22, 0.5, 0.62, 0.52, 0.24, Paint("#C8402F"))
            cyl(0.56, 2.2, 0.64, 0.21, 0.06, LINEN, "f")
            cyl(0.56, 2.2, 0.68, 0.09, 0.05, DARK, "f")
            box(0.56, 2.5, 0.5, 0.5, 0.08, 0.2, DARK)
        for s in (1, -1):
            arm(b, s, LINEN, up=(0.54, 0.5), low=(0.44, 0.4), bare=True)
            with limb(side(s) + "UpperArm"):
                box(s * b.wide, b.elbow + 0.12, 0, 0.58, 0.18, 0.6, KNIT)
            leg(b, s, DENIM, up=(0.64, 0.54), low=(0.54, 0.56), hem=Paint("#8FA3B8"), foot=0.5)
            with limb(side(s) + "LowerLeg"):
                box(s * b.hips, b.knee - 0.02, 0.28, 0.44, 0.4, 0.06, KNIT2)
            boot(b, s, WOOD, high=0.6, size=1.0, sole=DARK)
        m.rig = b.rig()
    return m


GOLDEN = Paint("#E0AE52")


def microphone():
    """What they sell: a broadcast microphone on an arm, screwed to a piece of the porch rail."""
    for u in (-0.7, 0.0, 0.7):  # the rail
        box(u, 0.6, 0, 0.16, 0.96, 0.16, LINEN if u else LINEN2)
    for u in (-0.35, 0.35):
        cyl(u, 0.6, 0, 0.07, 0.9, LINEN)
        ball(u, 0.6, 0, 0.11, LINEN)
    box(0, 1.1, 0, 1.8, 0.14, 0.34, WOOD)
    box(0, 0.14, 0, 1.7, 0.1, 0.2, LINEN)
    for s in (1, -1):
        box(s * 0.78, 0.05, 0, 0.3, 0.1, 0.5, WOOD2)
    box(-0.5, 1.1, 0.02, 0.24, 0.34, 0.44, IRON)  # the clamp and the arm
    cyl(-0.5, 1.34, 0, 0.1, 0.2, IRON)
    ball(-0.5, 1.48, 0, 0.13, KNIT)
    rod((-0.5, 1.48, 0), (-0.86, 2.56, 0), 0.06, IRON)
    rod((-0.38, 1.5, 0), (-0.74, 2.58, 0), 0.03, SILVER)
    ball(-0.86, 2.56, 0, 0.14, KNIT)
    rod((-0.86, 2.56, 0), (0.46, 2.98, 0), 0.055, IRON)
    rod((-0.2, 2.78, 0), (0.46, 2.98, 0), 0.075, SILVER)
    ball(0.46, 2.98, 0, 0.12, KNIT)
    rod((0.46, 2.98, 0), (0.46, 2.66, 0), 0.05, IRON)
    with place(0.46, 2.2, 0.0, (0, 0, 0)):  # the microphone in its cradle
        ring(0, 0, 0, 0.46, 0.05, IRON, "f", 12)
        for a in (45, 135, 225, 315):
            s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
            rod((s * 0.44, c * 0.44, 0), (s * 0.28, c * 0.28, 0), 0.02, KNIT)
        cyl(0, 0, 0.1, 0.3, 0.86, KNIT, "f")
        cyl(0, 0, 0.5, 0.35, 0.34, DARK, "f")
        cyl(0, 0, 0.69, 0.29, 0.08, IRON, "f")
        cyl(0, 0, -0.16, 0.315, 0.1, SILVER, "f")
        with live("glow 1.8 0.3"):
            cyl(0, 0, 0.3, 0.315, 0.06, GLOW, "f")
    # the lantern hangs from the elbow
    u, v, g = -0.86, 2.06, 0.0
    rod((u, 2.5, g), (u, v + 0.3, g), 0.025, IRON)
    cyl(u, v + 0.26, g, 0.2, 0.08, IRON)
    cyl(u, v - 0.24, g, 0.21, 0.08, IRON)
    with live("glow 1.5 0.25"):
        egg(u, v, g, 0.28, 0.4, 0.28, BULB)
    for a in range(45, 405, 90):
        box(u + 0.18 * math.cos(math.radians(a)), v, g + 0.18 * math.sin(math.radians(a)), 0.035, 0.46, 0.035, IRON)
    with live(f"spin {u} {v + 0.1} {g}  0.2 1 0  140"):
        with place(u - 0.4, v + 0.1, g, (0, 90, 0)):
            for s in (1, -1):
                box(s * 0.08, 0.04, 0, 0.15, 0.025, 0.16, Paint("#E9C7A0"), (0, 0, s * 24))
            egg(0, 0, 0, 0.05, 0.05, 0.16, WOOD)


def display():
    plinth(WOOD, WOOD2, PLANK)
    for k in range(5):  # floor boards
        box(-0.96 + 0.48 * k, 0.87, 0, 0.45, 0.06, 2.3 if k in (1, 2, 3) else 1.5, PLANK if k % 2 else PLANK.light(0.12))
    box(0.0, 0.92, 0.82, 1.3, 0.05, 0.44, KNIT2)  # the mat
    box(0.0, 0.93, 0.82, 1.06, 0.05, 0.28, LINEN2)
    cyl(0.94, 1.1, -0.5, 0.24, 0.4, Paint("#C2603A"))  # a pot with something that needs water
    for k, (u, f, h) in enumerate(((0.0, 0.0, 0.5), (0.14, 0.08, 0.36), (-0.12, 0.1, 0.4), (0.04, -0.14, 0.34))):
        egg(0.94 + u, 1.36 + h / 2, -0.5 + f, 0.22, h, 0.22, Paint("#5F8A4E") if k % 2 else Paint("#7BA35F"), (0, 0, -40 * u))
    with place(-0.02, 0.9, -0.1, (0, 16, 0), 1.16):
        microphone()


ITEM = ("SM_Mic_Epic_StaticPorch", microphone)
MEMBERS = (gus, maude, emmet)
