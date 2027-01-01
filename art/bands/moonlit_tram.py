"""Moonlit Tram: two people who only play in the last tram of the night. She has become its car, lit windows and all; he is
the conductor, with the stop, its moon, and more tickets than there are passengers."""
from people import *
from pieces import *
from stands import plinth

SEA, SEA2, NIGHT = Paint("#2E8C86"), Paint("#1E5F63"), Paint("#1F2E45")
SAND_, PAPER, STEEL = Paint("#E2CDA6"), Paint("#FAF6EF"), Paint("#BDB8B1")
WOOD, GOLD = Paint("#8A5A36"), Paint("#D9A54E")
LAMP, SPARK = Paint("#FFDD9A", "n"), Paint("#4FE3E0", "n")


def pantograph(w, h):
    """The arms a tram reaches up to its wire with, from the origin up. Where they touch it, there are sparks."""
    for s in (1, -1):
        rod((s * 0.16, 0, 0), (s * w, h * 0.5, 0), 0.045, STEEL)
        rod((s * w, h * 0.5, 0), (s * 0.12, h, 0), 0.045, STEEL)
        ball(s * w, h * 0.5, 0, 0.07, STEEL)
    box(0, h * 0.5, 0, 2 * w, 0.04, 0.05, STEEL)
    with live("window 0.9 0.8 0"):
        box(0, h + 0.04, 0, 1.3, 0.1, 0.12, SPARK)
    with live("spark 5 4FE3E0"):
        box(0, h + 0.1, 0, 0.8, 0.03, 0.05, STEEL)


def lua():
    """Sings and plays the guitar. Somebody is still on board: you can see them in her skirt."""
    b = Body(hip=2.02, hips=0.36, knee=1.06, waist=2.3, shoulder=3.42, wide=1.02, elbow=2.74, wrist=2.08, neck=3.7, head=(1.46, 1.48, 1.34), skin="olive")
    hair = Paint("#33262B")
    with Model("Lua") as m:
        skull(b, neck=0.27, back=False)
        eyes(b, apart=0.35, size=(0.23, 0.36), y=-0.07, every=4.7)
        brows(b, hair, tilt=-5, y=0.22, w=0.34, h=0.07)
        nose(b, w=0.17, h=0.15, y=-0.3)
        mouth(b, "smile", y=-0.5, w=0.42, tint=Paint("#8E3B3B"))
        y, f = b.face_y, b.face_f
        with limb("Head"):
            # long hair to one side
            box(0, y - 0.08, -0.72, 1.52, 1.5, 0.26, hair)
            box(-0.8, y + 0.0, -0.1, 0.16, 1.1, 1.1, hair)
            triangle((-0.56, y + 0.44, f + 0.02), (0.82, y + 0.44, f - 0.04), (0.84, y + 0.0, f - 0.04), 0.16, hair)
            with live(f"swing 0.8 {y:.2f} 0  0 0 1  3 3.1"):
                box(0.8, y - 0.1, 0.12, 0.2, 1.1, 0.8, hair)
                braid([(0.84, y - 0.7, 0.36), (0.84, y - 1.0, 0.56), (0.8, y - 1.3, 0.66), (0.74, y - 1.6, 0.7), (0.7, y - 1.88, 0.7)], 0.25, 0.16, hair, hair.light(0.1), GOLD)
            ball(-0.8, y - 0.4, 0.06, 0.09, GOLD)
            # the cap: the front of a tram
            soft(0, y + 0.62, 0.0, 1.76, 0.36, 1.6, 0.5, SEA)
            box(0, y + 0.47, 0.02, 1.8, 0.1, 1.66, PAPER)
            egg(0, y + 0.84, 0, 1.86, 0.42, 1.68, SEA2)
            cyl(0, y + 0.44, 0.46, 0.7, 0.08, NIGHT)
            cyl(0, y + 0.72, 0.78, 0.22, 0.16, STEEL, "f")
            with live("glow 3.2 0.25"):
                cyl(0, y + 0.72, 0.86, 0.17, 0.06, LAMP, "f")
            with place(0, y + 1.0, -0.06):
                pantograph(0.52, 1.0)
        trunk(b, SEA, chest=1.5, belt=1.06, deep=0.84, belt_paint=PAPER)
        with limb("UpperTorso"):
            soft(0, 3.68, 0.04, 1.34, 0.32, 1.16, 0.46, PAPER)
            box(0.4, 3.0, 0.5, 0.34, 1.3, 0.1, PAPER, (-4, 0, 7))
            box(0.46, 2.44, 0.55, 0.36, 0.1, 0.11, SEA2, (-4, 0, 7))
            for k in range(3):
                cyl(-0.18, 3.2 - 0.3 * k, 0.44, 0.06, 0.06, GOLD, "f")
        # the car
        with limb("LowerTorso"):
            soft(0, 2.02, 0, 1.9, 0.18, 1.66, 0.6, PAPER)
            soft(0, 1.62, 0, 2.3, 0.64, 2.0, 0.7, SAND_)
            soft(0, 1.02, 0, 2.5, 0.6, 2.2, 0.76, SEA)
            soft(0, 0.68, 0, 2.58, 0.12, 2.28, 0.78, STEEL)
            for k, (u, dark) in enumerate(((-0.62, False), (0.0, True), (0.62, False))):
                with live(f"glow {3.0 + 0.5 * k:.1f} 0.2"):
                    box(u, 1.64, 1.0, 0.48, 0.44, 0.05, LAMP)
                if dark:  # the last passenger
                    ball(u + 0.04, 1.62, 1.0, 0.1, NIGHT)
                    box(u + 0.04, 1.47, 1.02, 0.26, 0.12, 0.06, NIGHT)
                with live(f"glow {3.3 + 0.4 * k:.1f} 0.2"):
                    box(u * 0.9, 1.64, -1.0, 0.44, 0.44, 0.05, LAMP)
            for s in (1, -1):
                with live("glow 3.6 0.2"):
                    box(s * 1.15, 1.64, 0, 0.05, 0.44, 0.5, LAMP)
                with live("glow 3.2 0.25"):
                    cyl(s * 0.66, 1.04, 1.1, 0.14, 0.06, LAMP, "f")
            box(0, 1.04, 1.1, 0.66, 0.26, 0.05, PAPER)
            with place(0, 1.04, 1.14):
                crescent(0.1, 0.07, GOLD, -220, 40, 5, 0.03)
        for s in (1, -1):
            arm(b, s, SEA, hand=PAPER, up=(0.54, 0.5), low=(0.48, 0.52), cuff=PAPER, glove=0.94)
            with limb(side(s) + "LowerLeg"):
                box(s * b.hips, 0.56, 0, 0.42, 0.66, 0.44, NIGHT)
            boot(b, s, WOOD, high=0.34, size=0.92, sole=NIGHT)
        m.rig = b.rig()
    return m


def teo():
    """Keeps the beat on whatever there is. The stop goes with him, so the tram always does as well."""
    b = Body(hip=2.3, hips=0.4, knee=1.18, waist=2.5, shoulder=3.7, wide=1.1, elbow=2.96, wrist=2.24, neck=4.0, head=(1.42, 1.5, 1.32), skin="brown")
    hair = Paint("#2A2023")
    with Model("Teo") as m:
        skull(b, neck=0.28)
        cap(b, hair, front=0.46, back=-0.3, lift=0.0, round_=0)
        eyes(b, apart=0.33, size=(0.19, 0.28), y=-0.02, every=5.6)
        brows(b, hair, tilt=-8, y=0.24, w=0.36, h=0.1)
        nose(b, w=0.24, h=0.2, d=0.3, y=-0.22)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):  # a moustache with an opinion
                spike((s * 0.0, y - 0.38, f + 0.08), (s * 0.6, y - 0.28, f + 0.04), 0.22, 0.14, hair)
                spike((s * 0.5, y - 0.33, f + 0.05), (s * 0.66, y - 0.1, f + 0.02), 0.13, 0.1, hair)
            box(0, y - 0.58, f - 0.01, 0.24, 0.05, 0.08, Paint("#5B2A2A"))
            cyl(0, y + 0.56, 0, 0.8, 0.24, SEA2)
            cyl(0, y + 0.72, -0.02, 0.94, 0.22, SEA)
            cyl(0, y + 0.5, 0.42, 0.62, 0.07, NIGHT)
            box(0, y + 0.6, 0.8, 0.52, 0.2, 0.06, GOLD)
        trunk(b, PAPER, chest=1.74, belt=1.24, deep=0.92, belt_paint=WOOD)
        with limb("UpperTorso"):
            for s in (1, -1):  # waistcoat
                with mirrored(s < 0):
                    plate([(0.28, 1.4), (0.8, 1.36), (0.66, 0.0), (0.06, 0.0), (0.06, 0.6)], 0.1, SEA, 0, b.waist, 0.47)
                box(s * 0.76, 3.08, 0, 0.26, 1.2, 0.98, SEA, (0, 0, s * -5))
            box(0, 3.04, -0.46, 1.5, 1.24, 0.1, SEA)
            for k in range(3):
                cyl(0, 3.0 - 0.24 * k, 0.53, 0.055, 0.06, GOLD, "f")
            for s in (1, -1):
                triangle((s * 0.04, 3.8, 0.5), (s * 0.34, 3.94, 0.48), (s * 0.34, 3.66, 0.48), 0.1, SEA2)
            cyl(0.5, 3.34, 0.54, 0.13, 0.05, GOLD, "f")
            # the stop: a post, a round sign, and the moon that hangs over it
            rod((-0.92, 2.1, -0.66), (-1.16, 6.6, -0.66), 0.08, STEEL)
            bar((-0.96, 2.9, -0.62), (-0.3, 2.9, -0.5), 0.2, 0.1, WOOD)
            with live("swing -1.2 6.6 -0.66  0 0 1  4 3.6"):
                with place(-1.2, 6.1, -0.62):
                    cyl(0, 0, 0, 0.84, 0.12, NIGHT, "f")
                    cyl(0, 0, -0.02, 0.92, 0.12, STEEL, "f")
                    with live("glow 3.4 0.22"):
                        moon(0.66, 0.4, LAMP, -220, 40, 6, 0.06, f=0.09)
                    for u, v in ((0.3, 0.3), (0.44, -0.12)):
                        with live(f"window {2.1 + v:.1f} 0.7 0.2"):
                            ball(u, v, 0.07, 0.06, SPARK)
            box(-1.1, 5.06, -0.6, 1.1, 0.24, 0.07, SEA, (0, 0, 3))
            box(-1.1, 5.06, -0.56, 0.84, 0.05, 0.03, PAPER, (0, 0, 3))
            # the strap of his machine
            bar((0.62, 3.84, 0.44), (-0.44, 2.5, 0.54), 0.14, 0.06, WOOD)
        with limb("LowerTorso"):
            # it prints, and prints
            box(-0.62, 2.2, 0.6, 0.66, 0.5, 0.36, STEEL)
            box(-0.62, 2.3, 0.79, 0.4, 0.16, 0.04, NIGHT)
            cyl(-1.0, 2.2, 0.6, 0.13, 0.12, GOLD, "u")
            with place(-0.62, 1.96, 0.74):
                with live("swing 0 0 0  1 0 0.4  8 2.2"):
                    box(0, -0.3, 0.04, 0.34, 0.62, 0.03, PAPER, (-8, 0, 3))
                    box(0, -0.58, 0.08, 0.35, 0.04, 0.04, SEA)
                    with place(0.02, -0.6, 0.08):
                        with live("swing 0 0 0  1 0 0.4  14 2.2 -0.9"):
                            box(0.02, -0.3, 0.06, 0.34, 0.6, 0.03, PAPER, (-14, 0, 6))
                            box(0.03, -0.56, 0.12, 0.35, 0.04, 0.04, SEA, (0, 0, 6))
                            box(0.08, -0.84, 0.18, 0.34, 0.54, 0.03, PAPER, (-20, 0, 12))
        for s in (1, -1):
            arm(b, s, PAPER, up=(0.56, 0.54), low=(0.5, 0.54), cuff=SEA2)
            with limb(side(s) + "UpperArm"):
                box(s * b.wide, 3.16, 0, 0.64, 0.1, 0.64, GOLD)
            leg(b, s, NIGHT, up=(0.68, 0.58), low=(0.56, 0.62))
            with limb(side(s) + "LowerLeg"):
                box(s * (b.hips + 0.3), 0.8, 0, 0.04, 0.9, 0.1, GOLD)
            boot(b, s, WOOD, high=0.34, size=1.0, sole=NIGHT)
        m.rig = b.rig()
    return m


def box_guitar(trim=True):
    """An acoustic guitar, the middle of its body at the origin, with arms for the wire over its head."""
    for r, v in ((0.66, -0.34), (0.5, 0.36)):
        cyl(0, v, 0, r, 0.36, SEA, "f")
        cyl(0, v, 0.17, r - 0.05, 0.04, SAND_, "f")
        cyl(0, v, 0, r + 0.02, 0.06, PAPER, "f")
    box(0, 0.06, 0, 0.84, 0.5, 0.355, SEA)
    box(0, 0.06, 0.17, 0.78, 0.5, 0.042, SAND_)
    cyl(0, 0.06, 0.18, 0.2, 0.05, NIGHT, "f")
    ring(0, 0.06, 0.2, 0.24, 0.022, SEA, "f", 10)
    box(0, -0.5, 0.21, 0.46, 0.08, 0.06, WOOD)
    box(0, 1.4, 0.06, 0.2, 1.7, 0.16, WOOD)
    box(0, 1.28, 0.16, 0.18, 1.9, 0.05, NIGHT)
    for k in range(6):
        box(0, 0.72 + 0.25 * k, 0.19, 0.18, 0.018, 0.02, STEEL)
    for u in (-0.05, 0, 0.05):
        box(u, 0.9, 0.21, 0.012, 2.8, 0.012, PAPER)
    box(0, 2.46, 0.05, 0.34, 0.5, 0.13, SEA)
    for s in (1, -1):
        for k in range(2):
            cyl(s * 0.2, 2.36 + 0.2 * k, 0.05, 0.035, 0.1, STEEL, "u")
    with place(0, 2.72, 0.05):
        pantograph(0.36, 0.66)


def guitar():
    """What they sell, on its stand."""
    with place(0, 1.04, 0.0, (-7, 0, 0)):
        box_guitar()
    for s in (1, -1):
        rod((s * 0.5, 0.05, 0.3), (0, 1.4, -0.36), 0.05, NIGHT)
        rod((s * 0.34, 0.2, 0.12), (s * 0.34, 0.2, 0.46), 0.045, NIGHT)
    rod((0, 0.05, -0.8), (0, 1.4, -0.36), 0.05, NIGHT)


def display():
    plinth(SEA2, NIGHT, Paint("#4B5566"))
    for s in (1, -1):  # rails in the cobbles, and the wire over them
        box(s * 0.5, 0.86, 0, 0.09, 0.05, 2.5, STEEL)
    for k in range(6):
        box(0, 0.85, -1.0 + 0.4 * k, 0.72, 0.04, 0.16, WOOD)
    rod((-1.06, 0.84, -0.5), (-1.06, 4.5, -0.5), 0.07, NIGHT)
    hose([(-1.06, 4.3, -0.5), (-0.7, 4.5, -0.3), (0.3, 4.52, 0.0)], 0.04, NIGHT, False)
    rod((0.3, 4.52, -1.2), (0.3, 4.52, 1.2), 0.025, STEEL)
    with live("swing -1.06 4.0 -0.5  0 0 1  3 3.6"):
        with place(-0.62, 3.5, -0.56):
            with live("glow 3.4 0.22"):
                moon(0.72, 0.42, LAMP, -220, 40, 9, 0.12)
            rod((-0.3, 0.56, 0), (-0.42, 0.9, 0), 0.02, STEEL)
    with place(0.22, 1.86, 0.1, (-4, -12, -4), 0.78):
        box_guitar()
    for k, (u, v) in enumerate(((-1.0, 2.6), (0.98, 3.7), (-0.3, 2.9), (1.1, 2.3))):
        with live(f"window {2.0 + 0.4 * k:.1f} 0.66 {0.23 * k:.2f}"):
            ball(u, v, -0.6, 0.06, SPARK)


ITEM = ("SM_Guitar_Epic_MoonlitTram", guitar)
MEMBERS = (lua, teo)
