"""Ember Turbine: four mechanics who tune their amplifiers until they run as hot as a jet engine. Everything they wear has
either turned, or cooled something that did."""
from people import *
from pieces import *
from stands import plinth

RED, RED2 = Paint("#9E4631"), Paint("#6F2E22")
DARK, LEAD, CHROME = Paint("#2B2A2E"), Paint("#56535D"), Paint("#C3C0C9")
GOLD, HIDE, HIDE2, WOOL = Paint("#F2A33A"), Paint("#7A4B2C"), Paint("#553320"), Paint("#EFE3CC")
HOT, FLAME = Paint("#FFAE3D", "n"), Paint("#E8622E")


def fan(r, blades=7, speed=420, housing=CHROME, glow=True):
    """An engine from the front: its blades turn round the origin."""
    cyl(0, 0, -0.06, r, 0.34, housing, "f")
    cyl(0, 0, 0.1, r * 0.88, 0.06, DARK, "f")
    if glow:
        with live("glow 1.7 0.45"):
            cyl(0, 0, 0.12, r * 0.5, 0.05, HOT, "f")
    with live(f"spin 0 0 0  0 0 1  {speed}"):
        for k in range(blades):
            with place(0, 0, 0.17, (0, 0, 360 * k / blades)):
                box(0, r * 0.52, 0, r * 0.3, r * 0.64, 0.04, LEAD, (0, 26, 0))
    cyl(0, 0, 0.24, r * 0.24, 0.16, housing, "f")


def kade():
    """Sings. Two engines over the shoulders, for the high notes."""
    b = Body(hip=2.02, hips=0.41, knee=1.04, waist=2.24, shoulder=3.5, wide=1.18, elbow=2.78, wrist=2.08, neck=3.84, head=(1.48, 1.48, 1.34), skin="tan")
    with Model("Kade") as m:
        skull(b, neck=0, back=False, ears=False)
        cap(b, HIDE, front=0.36, back=-0.5, lift=0.1, round_=0.42)
        eyes(b, apart=0.34, size=(0.2, 0.3), y=-0.05, every=4.2)
        brows(b, HIDE2, tilt=12, y=0.22, w=0.4, h=0.12)
        nose(b, w=0.22, h=0.2, y=-0.26)
        mouth(b, "grin", y=-0.5, w=0.56)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):  # a flying cap, and goggles
                box(s * 0.78, y - 0.26, 0.06, 0.14, 0.86, 0.62, HIDE)
                box(s * 0.8, y - 0.62, 0.08, 0.12, 0.3, 0.3, HIDE2)
                cyl(s * 0.36, y + 0.54, f + 0.04, 0.31, 0.24, CHROME, "f")
                cyl(s * 0.36, y + 0.54, f + 0.14, 0.24, 0.08, GOLD, "f")
                box(s * 0.36 - 0.07, y + 0.6, f + 0.19, 0.06, 0.18, 0.02, WHITE, (0, 0, -30))
            box(0, y + 0.54, 0, 1.66, 0.16, 1.5, HIDE2)
        trunk(b, HIDE, chest=1.92, belt=1.3, deep=0.94, belt_paint=DARK)
        with limb("UpperTorso"):
            soft(0, 3.78, 0.02, 1.6, 0.34, 1.34, 0.5, WOOL)
            box(0, 2.9, 0.48, 0.1, 1.3, 0.05, CHROME)
            for s in (1, -1):
                with mirrored(s < 0):
                    plate([(0.06, 1.3), (0.66, 1.36), (0.74, 1.0), (0.1, 0.72)], 0.1, WOOL, 0, b.waist, 0.49)
                box(s * 0.46, 2.72, 0.5, 0.44, 0.1, 0.06, HIDE2)
                # the engines
                with place(s * 1.3, 4.34, -0.42, (-6, s * 8, 0)):
                    fan(0.62, 7, s * 420)
                    cyl(0, 0, -0.66, 0.52, 0.9, RED, "f")
                    cyl(0, 0, -1.16, 0.4, 0.2, LEAD, "f")
                    with live("glow 1.3 0.4"):
                        cyl(0, 0, -1.26, 0.31, 0.06, HOT, "f")
                bar((s * 1.1, 4.0, -0.6), (s * 0.5, 3.3, -0.5), 0.26, 0.14, LEAD)
            box(0, 3.0, -0.56, 1.1, 1.1, 0.24, LEAD)
        with limb("LowerTorso"):
            box(0, b.waist - 0.08, 0.5, 0.34, 0.26, 0.08, CHROME)
        for s in (1, -1):
            arm(b, s, HIDE, hand=DARK, up=(0.64, 0.6), low=(0.58, 0.64), cuff=WOOL)
            leg(b, s, DARK, up=(0.74, 0.64), low=(0.62, 0.68))
            with limb(side(s) + "LowerLeg"):
                box(s * b.hips, 1.0, 0.32, 0.5, 0.42, 0.12, RED)
            boot(b, s, HIDE2, high=0.52, size=1.06, toe=CHROME)
        m.rig = b.rig()
    return m


def finned(trim=True):
    """Rivo's guitar, the middle of its body at the origin: three cooling fins on the side of the low strings."""
    line = [(-0.5, 0.54), (-0.14, 0.62), (0.12, 0.42), (0.28, 0.4), (0.62, 0.6), (0.6, 0.18), (0.76, -0.28), (0.52, -0.72), (0.0, -0.84), (-0.52, -0.72), (-0.78, -0.28), (-0.6, 0.14)]
    plate(line, 0.16, GOLD, f=0.08)
    plate([(p[0] * 1.04, p[1] * 1.04) for p in line], 0.15, RED, f=-0.07)
    cyl(0, -0.2, 0.15, 0.5, 0.02, FLAME, "f")
    for k in range(3):
        with place(-0.62, 0.34 - 0.2 * k, 0.0, (0, 0, 42)):
            box(-0.2, 0, 0, 0.66, 0.08, 0.34, CHROME)
            with live(f"glow {1.6 + 0.3 * k:.1f} 0.45"):
                box(-0.54, 0, 0, 0.07, 0.1, 0.36, HOT)
    box(0.02, 1.3, 0.04, 0.24, 1.8, 0.18, HIDE2)
    box(0.02, 1.24, 0.14, 0.2, 1.9, 0.04, DARK)
    with place(0.02, 2.18, 0.04):
        plate([(-0.14, 0), (0.14, 0), (0.28, 0.6), (0.0, 0.46), (-0.28, 0.6)], 0.13, DARK)
    for v in (0.22, -0.14):
        box(0.02, v, 0.19, 0.5, 0.17, 0.06, CHROME)
    box(0.02, -0.42, 0.19, 0.5, 0.07, 0.08, CHROME)
    for k in range(6):
        box(0.02, 0.58 + 0.25 * k, 0.17, 0.2, 0.018, 0.02, CHROME)
    for u in (-0.04, 0.02, 0.08):
        box(u, 0.88, 0.2, 0.012, 2.6, 0.012, WOOL)
    for s in (1, -1):
        for k in range(2):
            cyl(0.02 + s * 0.17, 2.34 + 0.16 * k, 0.13, 0.035, 0.08, CHROME, "f")
    for u, v in ((0.44, -0.4), (0.34, -0.58)):
        cyl(u, v, 0.18, 0.065, 0.08, WOOL, "f")


def rivo():
    """Plays the guitar. Fins on the head and a wrench as long as the night."""
    b = Body(hip=2.14, hips=0.39, knee=1.1, waist=2.34, shoulder=3.48, wide=1.06, elbow=2.78, wrist=2.1, neck=3.78, head=(1.46, 1.48, 1.34), skin="deep")
    with Model("Rivo") as m:
        skull(b)
        cap(b, DARK, front=0.44, back=-0.16, lift=0.04, round_=0.3)
        eyes(b, apart=0.35, size=(0.22, 0.34), y=-0.04, every=3.4)
        brows(b, DARK, tilt=5, y=0.27, w=0.38, h=0.1, lift=0.05)
        nose(b, w=0.22, h=0.17, y=-0.27)
        mouth(b, "side", y=-0.48, w=0.48)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            box(-0.46, y - 0.3, f + 0.0, 0.34, 0.09, 0.05, DARK, (0, 0, 20))  # oil
            # cooling fins, hot at their edges
            for k, (h, g) in enumerate(((0.56, 0.52), (0.84, 0.26), (1.0, 0.0), (0.9, -0.26), (0.62, -0.52))):
                taper(0, y + 0.8 + h / 2, g, h, (0.9, 0.12), (0.5, 0.12), CHROME)
                with live(f"glow {1.5 + 0.2 * k:.1f} 0.45"):
                    box(0, y + 0.8 + h, g, 0.54, 0.09, 0.14, HOT)
        trunk(b, RED, chest=1.66, belt=1.32, deep=0.92, belt_paint=HIDE2)
        with limb("UpperTorso"):
            plate([(-0.26, 1.26), (0.26, 1.26), (0, 0.72)], 0.06, WOOL, 0, b.waist, 0.47)
            for s in (1, -1):
                with mirrored(s < 0):
                    plate([(0.1, 1.34), (0.56, 1.3), (0.42, 0.9), (0.08, 0.68)], 0.08, RED2, 0, b.waist, 0.48)
                box(s * 0.42, 2.84, 0.48, 0.42, 0.34, 0.06, RED2)
            box(-0.42, 3.0, 0.52, 0.08, 0.34, 0.06, CHROME)
            # the wrench across his back
            with place(0.1, 3.1, -0.64, (0, 0, -38)):
                box(0, 0.1, 0, 0.34, 3.6, 0.16, CHROME)
                box(0, 0.1, 0.06, 0.14, 2.8, 0.1, LEAD)
                for v, turn_ in ((2.1, 0), (-1.9, 180)):
                    with place(0, v, 0, (0, 0, turn_)):
                        cyl(0, -0.1, 0, 0.42, 0.18, CHROME, "f")
                        for s in (1, -1):
                            box(s * 0.3, 0.3, 0, 0.24, 0.62, 0.18, CHROME, (0, 0, s * -10))
            bar((-0.7, 3.66, 0.3), (0.5, 2.4, 0.5), 0.2, 0.08, HIDE2)
        with limb("LowerTorso"):
            box(0, 2.1, 0, 1.36, 0.4, 0.96, RED)
            box(0.5, 1.94, 0.48, 0.4, 0.5, 0.1, WOOL, (0, 0, -6))  # a rag
        for s in (1, -1):
            arm(b, s, RED, up=(0.58, 0.56), low=(0.48, 0.46), bare=True, cuff=DARK)
            with limb(side(s) + "UpperArm"):
                box(s * b.wide, b.elbow + 0.08, 0, 0.68, 0.22, 0.68, RED2)
            leg(b, s, RED, up=(0.72, 0.68), low=(0.66, 0.74), hem=RED2)
            boot(b, s, DARK, high=0.4, size=1.04, toe=CHROME, sole=HIDE2)
        m.rig = b.rig()
    return m


def bix():
    """Plays the bass. Gloves for lifting engines, and two pipes that say how warm he is."""
    b = Body(hip=1.68, hips=0.52, knee=0.92, waist=1.92, shoulder=3.26, wide=1.5, elbow=2.52, wrist=1.84, neck=3.56, head=(1.6, 1.4, 1.44), skin="fair")
    hair = Paint("#C26A2C")
    with Model("Bix") as m:
        skull(b, neck=0)
        cap(b, hair, front=0.48, back=-0.1, lift=0.04, round_=0.22)
        eyes(b, apart=0.37, size=(0.21, 0.3), y=-0.0, every=5.1)
        brows(b, hair.dark(0.2), tilt=-4, y=0.28, w=0.42, h=0.12)
        nose(b, w=0.3, h=0.24, d=0.3, y=-0.2, tint=Paint("#E0906E"))
        y, f = b.face_y, b.face_f
        mouth(b, "smile", y=-0.46, w=0.56)
        with limb("Head"):
            for s in (1, -1):  # whiskers down to the jaw
                box(s * 0.78, y - 0.24, 0.16, 0.16, 0.72, 0.56, hair)

        trunk(b, DARK, chest=2.26, belt=1.92, deep=1.2, belt_paint=HIDE2)
        with limb("UpperTorso"):
            for k, (u, h, w) in enumerate(((-0.72, 0.8, 0.5), (-0.34, 1.16, 0.54), (0.06, 0.92, 0.5), (0.44, 1.24, 0.54), (0.8, 0.76, 0.42))):  # flames from his belt up
                triangle((u - w / 2, 1.98, 0.62), (u + w / 2, 1.98, 0.62), (u + 0.1, 1.98 + h, 0.62), 0.07, FLAME)
                if k % 2:
                    triangle((u - w / 4, 1.98, 0.67), (u + w / 4, 1.98, 0.67), (u + 0.05, 1.98 + h * 0.56, 0.67), 0.05, GOLD)
            ring(0, 3.5, 0.02, 0.98, 0.25, LEAD, "y", 10, (8, 0, 0))  # a tyre for a collar
            ring(0, 3.62, 0.04, 0.8, 0.07, WOOL, "y", 10, (8, 0, 0))
            for s in (1, -1):  # his pipes
                hose([(s * 0.5, 2.2, -0.8), (s * 0.62, 3.4, -0.96), (s * 0.86, 4.6, -1.0), (s * 1.16, 5.1, -1.0)], 0.2, CHROME)
                cyl(s * 0.66, 3.6, -0.97, 0.27, 0.5, RED)
                with live("smoke 6"):
                    rod((s * 1.14, 5.06, -1.0), (s * 1.24, 5.24, -1.0), 0.17, DARK)
        for s in (1, -1):
            arm(b, s, b.skin, hand=GOLD, up=(0.8, 0.72), low=(0.68, 0.62), glove=1.7)
            x = s * b.wide
            with limb(side(s) + "LowerArm"):  # the gloves
                taper(x, 2.02, 0, 0.56, (0.86, 0.86), (1.1, 1.1), RED)
                box(x, 2.3, 0, 1.16, 0.12, 1.16, RED2)
            leg(b, s, LEAD, up=(0.94, 0.86), low=(0.84, 0.9))
            boot(b, s, HIDE, high=0.44, size=1.2, toe=CHROME)
        m.rig = b.rig()
    return m


def moss():
    """Plays the drums. The helmet came off a propeller plane, with the propeller."""
    b = Body(hip=1.52, hips=0.42, knee=0.86, waist=1.76, shoulder=2.9, wide=1.14, elbow=2.28, wrist=1.66, neck=3.14, head=(1.62, 1.48, 1.44), skin="olive")
    hair = Paint("#3A2A22")
    with Model("Moss") as m:
        skull(b, neck=0, back=False)
        eyes(b, apart=0.38, size=(0.26, 0.4), y=-0.08, every=2.8)
        brows(b, hair, tilt=-7, y=0.22, w=0.36, h=0.09)
        nose(b, w=0.18, h=0.15, y=-0.31)
        mouth(b, "open", y=-0.5, w=0.44)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            soft(0, y + 0.52, -0.02, 1.84, 0.46, 1.66, 0.56, RED)
            egg(0, y + 0.72, -0.02, 1.84, 0.96, 1.66, RED)
            box(0, y + 0.3, 0.02, 1.92, 0.12, 1.76, CHROME)
            box(0, y + 0.72, 0.0, 0.3, 1.04, 1.7, GOLD)
            for s in (1, -1):
                box(s * 0.84, y - 0.02, -0.06, 0.16, 0.72, 0.9, RED2)
                spike((s * 0.8, y - 0.2, 0.2), (s * 1.02, y - 1.12, 0.2), 0.42, 0.3, hair)
            box(0, y - 0.14, -0.72, 1.5, 0.9, 0.24, hair)
            # the propeller
            cyl(0, y + 1.3, 0, 0.14, 0.36, CHROME)
            with live(f"spin 0 {y + 1.42:.2f} 0  0 1 0  300"):
                for k in range(3):
                    with place(0, y + 1.42, 0, (0, 120 * k, 0)):
                        box(0, 0, 0.8, 0.34, 0.07, 1.3, CHROME, (0, 0, 16))
                        box(0, 0, 1.36, 0.35, 0.08, 0.2, GOLD, (0, 0, 16))
                egg(0, y + 1.46, 0, 0.44, 0.34, 0.44, RED)
        trunk(b, LEAD, chest=1.6, belt=1.3, deep=0.94, belt_paint=DARK)
        with limb("UpperTorso"):
            for s in (1, -1):
                with mirrored(s < 0):
                    plate([(0.2, 1.3), (0.78, 1.26), (0.66, 0.06), (0.34, 0.06)], 0.1, HIDE, 0, b.waist, 0.5)
                chain([(s * 0.86, 3.12, 0.44), (s * 0.4, 2.7, 0.62), (0.0, 2.56, 0.64)], 0.32, CHROME, DARK)
                egg(s * 1.0, 3.18, 0, 0.66, 0.34, 0.9, HIDE2, (0, 0, -s * 18))
        for s in (1, -1):
            arm(b, s, b.skin, up=(0.54, 0.5), low=(0.48, 0.5), cuff=DARK)
            leg(b, s, DARK, up=(0.8, 0.76), low=(0.7, 0.74), hem=RED)
            boot(b, s, HIDE, high=0.4, size=1.1, toe=CHROME)
        sticks(b, CHROME, HOT, 1.0)
        m.rig = b.rig()
    return m


def guitar():
    """What they sell, on its stand."""
    with place(0, 1.1, 0.0, (-7, 0, 0)):
        finned()
    for s in (1, -1):
        rod((s * 0.5, 0.05, 0.3), (0, 1.5, -0.34), 0.05, DARK)
        rod((s * 0.34, 0.26, 0.12), (s * 0.34, 0.26, 0.42), 0.045, DARK)
    rod((0, 0.05, -0.8), (0, 1.5, -0.34), 0.05, DARK)


def display():
    plinth(RED, DARK, LEAD)
    for k in range(8):  # the plate of a test stand
        a = math.radians(45 * k + 22.5)
        cyl(1.08 * math.sin(a), 0.87, 1.08 * math.cos(a), 0.08, 0.08, CHROME)
    for s in (1, -1):
        rod((s * 0.9, 0.84, -0.7), (s * 0.5, 2.2, -0.74), 0.09, DARK)
    with place(0, 2.66, -0.74):
        fan(1.3, 11, 200, CHROME)
        cyl(0, 0, -0.36, 1.1, 0.5, RED, "f")
        ring(0, 0, 0.14, 1.32, 0.08, RED2, "f", 14)
    with place(0.02, 2.04, 0.22, (-8, -8, -12), 0.9):
        finned()
    with live("spark 4 FFAE3D"):
        cyl(0, 0.86, 0, 0.8, 0.03, DARK)


ITEM = ("SM_Guitar_Epic_EmberTurbine", guitar)
MEMBERS = (kade, rivo, bix, moss)
