"""Cobalt Tea Room: a string trio from a tea house so narrow that they had to wear the china. One pot to every song."""
from people import *
from pieces import *
from instruments import acoustic, on_stand
from stands import plinth

COBALT, COBALT2, SKY = Paint("#33519A"), Paint("#223766"), Paint("#8FA8D8")
CHINA, SAND_, GOLD = Paint("#F7F2E8"), Paint("#D8C09C"), Paint("#D9A54E")
TEA, WOOD, NIGHT = Paint("#A65E2E"), Paint("#6F4429"), Paint("#2E2B45")


def flowers(points, r, paint=COBALT, heart=SKY):
    """The pattern on the china: dots round a dot, seen from the front."""
    for u, y, f in points:
        cyl(u, y, f, r, 0.05, paint, "f")
        cyl(u, y, f + 0.02, r * 0.42, 0.05, heart, "f")


def zoltan():
    """Plays the lead guitar. When his hat whistles the solo is over."""
    b = Body(hip=1.92, hips=0.42, knee=1.0, waist=2.16, shoulder=3.36, wide=1.2, elbow=2.68, wrist=2.0, neck=3.66, head=(1.5, 1.46, 1.36), skin="olive")
    hair = Paint("#2C2426")
    with Model("Zoltan") as m:
        skull(b, neck=0)
        cap(b, hair, front=0.4, back=-0.34, lift=0.0, round_=0)
        eyes(b, apart=0.35, size=(0.21, 0.31), y=-0.03, every=4.6)
        brows(b, hair, tilt=8, y=0.25, w=0.42, h=0.13, lift=0.05)
        nose(b, w=0.26, h=0.24, d=0.32, y=-0.22)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):  # a moustache you could hang cups on
                spike((s * 0.0, y - 0.38, f + 0.09), (s * 0.66, y - 0.44, f + 0.05), 0.24, 0.16, hair)
                spike((s * 0.58, y - 0.46, f + 0.06), (s * 0.8, y - 0.14, f + 0.02), 0.16, 0.12, hair)
            box(0, y - 0.6, f - 0.02, 0.3, 0.06, 0.1, Paint("#5B2A2A"))
            # the pot
            cyl(0, y + 0.52, 0, 0.94, 0.1, COBALT)
            egg(0, y + 1.0, 0, 2.2, 1.24, 2.1, CHINA)
            cyl(0, y + 1.0, 0, 1.11, 0.1, COBALT)
            cyl(0, y + 1.52, 0, 0.56, 0.12, COBALT)
            egg(0, y + 1.6, 0, 0.94, 0.3, 0.94, CHINA)
            ball(0, y + 1.82, 0, 0.14, GOLD)
            flowers(((-0.42, y + 1.2, 0.94), (0.42, y + 1.2, 0.94), (0, y + 1.26, 1.0)), 0.14)
            hose([(-0.9, y + 0.8, 0.1), (-1.36, y + 1.0, 0.14), (-1.56, y + 1.46, 0.18)], [0.22, 0.17, 0.12], CHINA)
            with live("smoke 7"):
                rod((-1.55, y + 1.42, 0.18), (-1.6, y + 1.56, 0.18), 0.1, COBALT)
            hose([(1.0, y + 1.36, 0), (1.44, y + 1.3, 0), (1.5, y + 0.9, 0), (1.0, y + 0.72, 0)], 0.09, COBALT)
        trunk(b, CHINA, chest=1.78, belt=1.34, deep=0.94, belt_paint=TEA)
        with limb("UpperTorso"):
            for s in (1, -1):
                with mirrored(s < 0):
                    plate([(0.26, 1.38), (0.84, 1.34), (0.7, 0.0), (0.1, 0.0), (0.1, 0.6)], 0.1, COBALT, 0, b.waist, 0.48)
                box(s * 0.78, 2.8, 0, 0.28, 1.2, 1.0, COBALT, (0, 0, s * -6))
                cyl(s * 0.24, 2.44, 0.54, 0.06, 0.05, GOLD, "f")
            box(0, 2.8, -0.47, 1.5, 1.2, 0.1, COBALT2)
            triangle((-0.28, 3.5, 0.5), (0.28, 3.5, 0.5), (0.0, 2.96, 0.56), 0.1, TEA)
        with limb("LowerTorso"):
            box(0.44, 1.78, 0.46, 0.34, 0.7, 0.1, TEA, (0, 0, 6))  # the end of his sash
        for s in (1, -1):
            arm(b, s, CHINA, up=(0.62, 0.66), low=(0.68, 0.6), cuff=COBALT)
            leg(b, s, NIGHT, up=(0.74, 0.7), low=(0.66, 0.64))
            boot(b, s, WOOD, high=0.6, size=1.04, sole=NIGHT)
        m.rig = b.rig()
    return m


def mira():
    """Sings. Nothing in her cup has ever been spilled."""
    b = Body(hip=2.0, hips=0.34, knee=1.04, waist=2.34, shoulder=3.4, wide=0.98, elbow=2.74, wrist=2.1, neck=3.68, head=(1.46, 1.48, 1.34), skin="fair")
    hair = Paint("#7A3F2A")
    with Model("Mira") as m:
        skull(b, neck=0.26)
        cap(b, hair, front=0.38, back=-0.5, lift=0.08, round_=0.2)
        eyes(b, apart=0.35, size=(0.24, 0.38), y=-0.07, tint=Paint("#22315A"), every=3.8)
        brows(b, hair, tilt=-6, y=0.24, w=0.32, h=0.07)
        nose(b, w=0.16, h=0.14, y=-0.3)
        mouth(b, "smile", y=-0.5, w=0.4, tint=Paint("#8E3B3B"))
        cheeks(b, Paint("#EBA08A"), y=-0.31)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                triangle((s * 0.0, y + 0.8, f - 0.02), (s * 0.78, y + 0.7, f - 0.06), (s * 0.72, y + 0.1, f - 0.02), 0.14, hair)
                ball(s * 0.78, y - 0.4, 0.04, 0.09, COBALT)
            ball(0, y + 0.3, -0.94, 0.5, hair)
            # a saucer with a cup, at the angle of somebody listening
            with live(f"swing 0 {y + 0.8:.2f} 0  0 0 1  3 2.9"):
                with place(0.1, y + 0.86, 0, (-6, 0, -9)):
                    cyl(0, 0, 0, 1.2, 0.08, CHINA)
                    cyl(0, 0.0, 0, 1.24, 0.04, COBALT)
                    cyl(0, 0.07, 0, 0.66, 0.08, CHINA)
                    for k, (r, v) in enumerate(((0.36, 0.2), (0.5, 0.38), (0.58, 0.58))):
                        cyl(0, v, 0, r, 0.2, CHINA)
                    cyl(0, 0.67, 0, 0.61, 0.05, COBALT)
                    cyl(0, 0.685, 0, 0.52, 0.04, TEA)
                    hose([(0.54, 0.6, 0), (0.86, 0.54, 0), (0.8, 0.3, 0), (0.48, 0.28, 0)], 0.06, COBALT, False)
                    rod((-0.9, 0.08, 0.5), (-0.1, 0.08, 1.0), 0.04, GOLD)  # its spoon
                    egg(-1.0, 0.09, 0.44, 0.3, 0.06, 0.2, GOLD, (0, 32, 0))
        trunk(b, COBALT, chest=1.36, belt=1.0, deep=0.78, belt_paint=CHINA)
        with limb("UpperTorso"):
            box(0, 3.46, 0.1, 1.1, 0.26, 0.78, CHINA)
            for k in range(3):
                cyl(0, 3.14 - 0.24 * k, 0.4, 0.05, 0.05, GOLD, "f")
        # a skirt like a cup the other way up
        with limb("LowerTorso"):
            cyl(0, 1.16, 0, 1.2, 0.72, CHINA)
            egg(0, 1.5, 0, 2.4, 1.42, 2.4, CHINA)
            cyl(0, 0.79, 0, 1.28, 0.1, COBALT)
            cyl(0, 1.53, 0, 1.215, 0.06, COBALT)
            cyl(0, 2.12, 0, 0.7, 0.12, COBALT)
            for k in range(7):
                a = math.radians(-96 + 32 * k)
                with place(1.2 * math.sin(a), 1.17, 1.2 * math.cos(a), (0, math.degrees(a), 0)):
                    flowers(((0, 0, 0),), 0.23 if k % 2 else 0.14)
        for s in (1, -1):
            arm(b, s, COBALT, hand=CHINA, up=(0.5, 0.44), low=(0.42, 0.44), cuff=CHINA, glove=0.94)
            with limb(side(s) + "LowerLeg"):
                box(s * b.hips, 0.6, 0, 0.4, 0.7, 0.4, CHINA)
            boot(b, s, COBALT2, high=0.34, size=0.9, sole=GOLD)
        m.rig = b.rig()
    return m


def fenn():
    """Plays the second guitar, and serves. Five cups, no hands."""
    b = Body(hip=2.36, hips=0.35, knee=1.22, waist=2.58, shoulder=3.72, wide=1.02, elbow=3.0, wrist=2.3, neck=4.0, head=(1.38, 1.46, 1.3), skin="brown")
    with Model("Fenn") as m:
        skull(b, neck=0.28)
        cap(b, INK, front=0.46, back=-0.1, lift=0.02, round_=0)
        eyes(b, apart=0.33, size=(0.21, 0.32), y=-0.03, every=5.1)
        brows(b, INK, tilt=-10, y=0.28, w=0.36, h=0.1)
        nose(b, w=0.2, h=0.2, y=-0.24)
        mouth(b, "flat", y=-0.48, w=0.3)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                box(s * 0.7, y + 0.16, 0.06, 0.08, 0.4, 0.6, INK)
            cyl(0, y + 0.8, 0, 0.98, 0.09, GOLD)  # the tray
            cyl(0, y + 0.84, 0, 0.9, 0.06, CHINA)
            # and what he carries on it, not quite at rest
            high = y + 0.88
            nest = []
            for k in range(5):
                nest.append(live(f"swing 0 {high + 0.3 * k:.2f} 0  {'0 0 1' if k % 2 == 0 else '1 0 0'}  {2.2 + 0.5 * k:.1f} 2.3 {0.6 * k:.1f}"))
                nest[-1].__enter__()
                v, u = high + 0.3 * k, 0.05 * (-1) ** k
                cyl(u, v + 0.08, 0, 0.24, 0.16, CHINA)
                cyl(u, v + 0.21, 0, 0.35, 0.16, CHINA)
                cyl(u, v + 0.25, 0, 0.36, 0.045, COBALT if k % 2 == 0 else GOLD)
                box(u + (0.42 if k % 2 == 0 else -0.42), v + 0.2, 0, 0.16, 0.14, 0.06, COBALT if k % 2 == 0 else GOLD)
            for one in reversed(nest):
                one.__exit__(None, None, None)
        trunk(b, CHINA, chest=1.5, belt=1.1, deep=0.84, belt_paint=NIGHT)
        with limb("UpperTorso"):
            for s in (1, -1):
                with mirrored(s < 0):
                    plate([(0.3, 1.34), (0.72, 1.3), (0.56, 0.0), (0.08, 0.0), (0.08, 0.5)], 0.08, NIGHT, 0, b.waist, 0.43)
                triangle((s * 0.05, 3.74, 0.48), (s * 0.36, 3.9, 0.45), (s * 0.36, 3.58, 0.45), 0.1, COBALT)
            box(0, 3.24, -0.43, 1.3, 1.2, 0.08, NIGHT)
        with limb("LowerTorso"):  # his apron
            box(0, 1.72, 0.44, 1.2, 1.5, 0.07, CHINA, (-4, 0, 0))
            box(0, 1.06, 0.5, 1.21, 0.1, 0.07, COBALT, (-4, 0, 0))
            box(0.16, 1.9, 0.5, 0.44, 0.4, 0.05, SAND_, (-4, 0, 0))
        for s in (1, -1):
            arm(b, s, CHINA, hand=CHINA, up=(0.52, 0.48), low=(0.46, 0.5), cuff=COBALT, glove=0.96)
            leg(b, s, NIGHT, up=(0.58, 0.5), low=(0.48, 0.52))
            boot(b, s, NIGHT, high=0.3, size=0.96, sole=WOOD)
        with limb("LeftLowerArm"):
            box(b.wide, 2.66, 0, 0.64, 0.5, 0.66, SKY)  # a cloth, for the one day
        m.rig = b.rig()
    return m


def painted():
    acoustic(COBALT, CHINA, WOOD, GOLD, COBALT2)
    for k in range(8):  # round the hole: petals, as on the cups
        a = math.tau * k / 8
        egg(0.3 * math.sin(a), 0.06 + 0.3 * math.cos(a), 0.19, 0.11, 0.17, 0.05, COBALT, (0, 0, -math.degrees(a)))
    for s in (1, -1):
        flowers(((s * 0.36, -0.56, 0.18),), 0.1)


def guitar():
    """What they sell."""
    on_stand(painted, 1.04)


def display():
    plinth(COBALT, NIGHT, SAND_, "rare")
    # a table, cloth and all
    cyl(-0.3, 1.24, -0.2, 0.16, 0.8, WOOD)
    cyl(-0.3, 1.66, -0.2, 0.9, 0.1, WOOD)
    cyl(-0.3, 1.73, -0.2, 0.96, 0.07, CHINA)
    for k in range(8):
        a = math.tau * k / 8
        with place(-0.3 + 0.92 * math.sin(a), 1.56, -0.2 + 0.92 * math.cos(a), (0, math.degrees(a), 0)):
            triangle((-0.36, 0.17, 0), (0.36, 0.17, 0), (0, -0.34, 0), 0.06, CHINA if k % 2 else COBALT)
    # the pot, in the middle of a song
    with place(-0.5, 1.76, 0.0, (0, -24, 0)):
        egg(0, 0.4, 0, 0.96, 0.74, 0.92, CHINA)
        cyl(0, 0.4, 0, 0.485, 0.07, COBALT)
        cyl(0, 0.74, 0, 0.28, 0.08, COBALT)
        ball(0, 0.84, 0, 0.09, GOLD)
        hose([(-0.4, 0.3, 0), (-0.66, 0.44, 0), (-0.76, 0.72, 0)], [0.11, 0.09, 0.06], CHINA)
        with live("smoke 6"):
            cyl(-0.77, 0.76, 0, 0.05, 0.04, COBALT)
        hose([(0.44, 0.58, 0), (0.7, 0.52, 0), (0.66, 0.26, 0), (0.44, 0.22, 0)], 0.045, COBALT, False)
    with place(0.16, 1.78, -0.62):
        for k in range(4):
            cyl(0.03 * (-1) ** k, 0.1 + 0.2 * k, 0, 0.2, 0.16, CHINA)
            cyl(0.03 * (-1) ** k, 0.17 + 0.2 * k, 0, 0.215, 0.04, COBALT if k % 2 == 0 else GOLD)
    with place(0.78, 1.54, 0.66, (-10, -16, -9), 0.8):
        painted()


ITEM = ("SM_Guitar_Rare_CobaltTeaRoom", guitar)
MEMBERS = (zoltan, mira, fenn)
