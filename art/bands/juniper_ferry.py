"""Juniper Ferry: two people who play every Sunday on the boat between the islands. She is the shore it leaves, green with
juniper, and wears the boat itself for a hat; he is the captain, wheel, lantern and all."""
from people import *
from pieces import *
from stands import plinth

OAK_, OAK2, SAND_ = Paint("#B9844F"), Paint("#86592F"), Paint("#DCC7A0")
LEAF, LEAF2, LEAF3 = Paint("#2E8C76"), Paint("#1F6455"), Paint("#5DAE8C")
FOAM, NAVY, RED, BERRY = Paint("#FAF6EF"), Paint("#26405A"), Paint("#D2573C"), Paint("#4C5FA8")
GOLD, WARM = Paint("#D9A54E"), Paint("#FFD992", "n")



def wren():
    """Sings and plays the guitar. The boat on her head leaves on time."""
    b = Body(hip=1.94, hips=0.37, knee=1.02, waist=2.18, shoulder=3.3, wide=1.08, elbow=2.64, wrist=2.0, neck=3.58, head=(1.52, 1.48, 1.36), skin="tan")
    hair = Paint("#B65A30")
    with Model("Wren") as m:
        skull(b, neck=0.27)
        cap(b, hair, front=0.38, back=-0.5, lift=0.06, round_=0)
        eyes(b, apart=0.36, size=(0.24, 0.37), y=-0.07, tint=Paint("#2F4A3E"), every=4.0)
        brows(b, hair.dark(0.25), tilt=-5, y=0.24, w=0.36, h=0.09)
        nose(b, w=0.18, h=0.15, y=-0.3)
        mouth(b, "open", y=-0.5, w=0.4)
        cheeks(b, Paint("#E08A68"), y=-0.3)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):

                braid([(s * 0.82, y - 0.34, 0.3), (s * 0.88, y - 0.72, 0.46), (s * 0.86, y - 1.1, 0.56)], 0.24, 0.19, hair, hair.light(0.12), BERRY)
            triangle((-0.7, y + 0.5, f - 0.02), (0.72, y + 0.5, f - 0.04), (-0.5, y + 0.14, f + 0.03), 0.14, hair)
            # the sea is the brim
            cyl(0, y + 0.62, 0, 1.24, 0.14, LEAF2)
            for k in range(8):
                a = math.tau * k / 8
                with live(f"bob 0 0.045 0  2.6 {1.6 * k:.1f}"):
                    egg(1.1 * math.sin(a), y + 0.72, 1.1 * math.cos(a), 0.78, 0.24, 0.44, LEAF if k % 2 else FOAM, (0, math.degrees(a), 0))
            # and on it the ferry
            with live(f"swing 0 {y + 0.7:.2f} 0  0 0 1  4 3.1"):
                with place(0, y + 0.72, 0):
                    taper(0, 0.2, 0, 0.44, (1.3, 0.56), (1.78, 0.78), OAK_)
                    box(0, 0.4, 0, 1.82, 0.09, 0.8, FOAM)
                    box(-0.06, 0.62, 0, 1.24, 0.36, 0.6, FOAM)
                    with live("glow 3.0 0.2"):
                        for k in range(3):
                            box(-0.46 + 0.38 * k, 0.64, 0.0, 0.22, 0.17, 0.63, WARM)
                    box(-0.06, 0.82, 0, 1.32, 0.06, 0.68, OAK2)
                    box(0.34, 0.98, 0, 0.42, 0.28, 0.44, FOAM)
                    box(0.34, 1.0, 0, 0.44, 0.1, 0.46, NAVY)
                    cyl(-0.3, 1.06, 0, 0.17, 0.5, RED)
                    cyl(-0.3, 1.24, 0, 0.18, 0.12, NAVY)
                    with live("smoke 7"):
                        cyl(-0.3, 1.32, 0, 0.13, 0.04, INK)
        trunk(b, SAND_, chest=1.56, belt=1.14, deep=0.88, belt_paint=OAK2)
        # a cape of juniper
        with limb("UpperTorso"):
            soft(0, 3.5, 0.02, 1.3, 0.26, 1.14, 0.46, LEAF2)
            for row, (r, v, n, long, tint) in enumerate(((0.98, 3.18, 9, 0.84, LEAF), (0.72, 3.5, 8, 0.8, LEAF3))):
                for k in range(n):
                    a = 360 * (k + 0.5 * row) / n
                    with place(0, v, 0, (0, a, 0)):
                        with place(0, 0, r * 0.74, (-24, 0, 0)):
                            triangle((-0.33, -0.1, 0), (0.33, -0.1, 0), (0, -long, 0), 0.1, tint if k % 2 else LEAF2)
            for s in (1, -1):
                ball(s * 0.12, 3.34, 0.74, 0.11, BERRY)
        with limb("LowerTorso"):
            taper(0, 1.62, 0, 1.0, (1.86, 1.5), (1.24, 0.94), SAND_)
            box(0, 1.2, 0.0, 1.84, 0.12, 1.5, OAK_)
            box(0.5, 1.62, 0.64, 0.4, 0.34, 0.1, OAK_, (-14, 0, 0))
        for s in (1, -1):
            arm(b, s, SAND_, up=(0.58, 0.56), low=(0.54, 0.64), cuff=OAK_)
            leg(b, s, LEAF2, up=(0.58, 0.5), low=(0.48, 0.5))
            x = s * b.hips
            with limb(side(s) + "LowerLeg"):
                box(x, 0.72, 0, 0.62, 0.6, 0.64, RED)
            boot(b, s, RED, high=0.46, size=1.0, sole=FOAM)
        m.rig = b.rig()
    return m


def wheel(r, spokes, paint, hub, t=0.16):
    """A ship's wheel round the origin."""
    ring(0, 0, 0, r, t * 0.6, paint, "f", 16)
    ring(0, 0, 0.02, r * 0.62, t * 0.4, hub, "f", 12)
    for k in range(spokes):
        with place(0, 0, 0, (0, 0, 360 * k / spokes)):
            rod((0, 0, 0), (0, r * 1.2, 0), t * 0.44, paint)
            egg(0, r * 1.26, 0, t * 1.2, t * 2.4, t * 1.2, paint)
    cyl(0, 0, 0.04, r * 0.2, t * 1.6, hub, "f")


def abe():
    """Sings the second voice. He has never missed a landing, or a harmony."""
    b = Body(hip=1.94, hips=0.48, knee=1.0, waist=2.2, shoulder=3.56, wide=1.4, elbow=2.78, wrist=2.02, neck=3.88, head=(1.54, 1.44, 1.38), skin="fair")
    beard = Paint("#EFE9DD")
    with Model("Abe") as m:
        skull(b, neck=0)
        cap(b, beard, front=0.44, back=-0.3, lift=0.0, round_=0)
        eyes(b, apart=0.35, size=(0.19, 0.28), y=0.02, every=5.9)
        brows(b, beard, tilt=-8, y=0.3, w=0.46, h=0.15)
        nose(b, w=0.32, h=0.26, d=0.34, y=-0.18, tint=Paint("#DE8A6A"))
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):  # a beard like a bow wave
                spike((s * 0.02, y - 0.32, f + 0.08), (s * 0.72, y - 0.38, f + 0.0), 0.24, 0.18, FOAM)
                box(s * 0.74, y - 0.22, 0.14, 0.18, 0.7, 0.78, beard)
                spike((s * 0.4, y - 0.46, f - 0.12), (s * 0.7, y - 1.24, f + 0.02), 0.7, 0.34, beard)
            spike((0, y - 0.42, f - 0.06), (0, y - 1.5, f + 0.08), 0.84, 0.4, FOAM)
            # the cap
            cyl(0, y + 0.56, 0, 0.84, 0.26, NAVY)
            cyl(0, y + 0.8, -0.04, 1.04, 0.3, FOAM)
            egg(0, y + 0.94, -0.04, 2.0, 0.3, 2.0, FOAM)
            cyl(0, y + 0.48, 0.46, 0.64, 0.08, NAVY)
            box(0, y + 0.6, 0.84, 0.4, 0.07, 0.06, GOLD)
            leaf = y + 0.9
            triangle((-0.16, leaf - 0.1, 0.86), (0.16, leaf - 0.1, 0.86), (0, leaf + 0.18, 0.92), 0.07, GOLD)
        trunk(b, LEAF2, chest=2.2, belt=1.7, deep=1.08, belt_paint=OAK2)
        with limb("UpperTorso"):
            plate([(-0.5, 1.5), (0.5, 1.5), (0.0, 0.5)], 0.06, FOAM, 0, b.waist, 0.54)
            for k in range(3):
                box(0, 3.5 - 0.24 * k, 0.56, 0.8 - 0.24 * k, 0.09, 0.05, NAVY)
            for s in (1, -1):
                with mirrored(s < 0):
                    plate([(0.1, 0.56), (0.56, 1.5), (0.94, 1.42), (0.6, 0.62)], 0.1, LEAF, 0, b.waist, 0.56)
                for k in range(2):
                    cyl(s * 0.34, 2.62 - 0.3 * k, 0.56, 0.08, 0.07, GOLD, "f")
                box(s * 1.0, 3.84, 0, 0.66, 0.1, 0.6, GOLD, (0, 0, -s * 12))
            # the wheel on his back turns with the boat
            with place(0, 3.84, -0.86):
                with live("swing 0 0 0  0 0 1  24 6.5"):
                    wheel(1.56, 8, OAK_, GOLD)

        for s in (1, -1):
            arm(b, s, LEAF2, up=(0.74, 0.7), low=(0.66, 0.7), cuff=GOLD, glove=1.1)
            leg(b, s, FOAM.dark(0.1), up=(0.82, 0.72), low=(0.7, 0.76))
            boot(b, s, NAVY, high=0.42, size=1.14, sole=OAK2)
        with limb("LeftHand"):  # a lamp for the landing
            u, v = b.wide, b.wrist - 0.3
            with live(f"hang {u} {v:.2f} 0.1"):
                with live(f"swing {u} {v:.2f} 0.1  0 0 1  8 2.4"):
                    rod((u, v, 0.1), (u, v - 0.2, 0.1), 0.03, GOLD)
                    cyl(u, v - 0.24, 0.1, 0.2, 0.08, GOLD)
                    with live("glow 2.4 0.25"):
                        cyl(u, v - 0.46, 0.1, 0.15, 0.36, WARM)
                    cyl(u, v - 0.68, 0.1, 0.22, 0.1, GOLD)
        m.rig = b.rig()
    return m


def leaf_guitar():
    """An acoustic guitar, the middle of its body at the origin. The leaf on it does not end where the guitar does."""
    for r, v in ((0.66, -0.34), (0.5, 0.36)):
        cyl(0, v, 0, r, 0.36, OAK2, "f")
        cyl(0, v, 0.17, r - 0.05, 0.04, OAK_, "f")
        cyl(0, v, 0, r + 0.02, 0.06, SAND_, "f")
    box(0, 0.06, 0, 0.84, 0.5, 0.355, OAK2)
    box(0, 0.06, 0.17, 0.78, 0.5, 0.042, OAK_)
    cyl(0, 0.06, 0.18, 0.2, 0.05, INK, "f")
    ring(0, 0.06, 0.2, 0.24, 0.022, SAND_, "f", 10)
    box(0, -0.5, 0.21, 0.46, 0.08, 0.06, OAK2)
    box(0, 1.4, 0.06, 0.2, 1.7, 0.16, OAK2)
    box(0, 1.28, 0.16, 0.18, 1.9, 0.05, INK)
    for k in range(6):
        box(0, 0.72 + 0.25 * k, 0.19, 0.18, 0.018, 0.02, SILVER)
    for u in (-0.05, 0, 0.05):
        box(u, 0.9, 0.21, 0.012, 2.8, 0.012, FOAM)
    with place(0, 2.24, 0.05):
        plate([(-0.15, 0), (0.15, 0), (0.24, 0.5), (0.0, 0.78), (-0.24, 0.5)], 0.13, LEAF2)
    for s in (1, -1):
        for k in range(2):
            cyl(s * 0.24, 2.44 + 0.2 * k, 0.05, 0.035, 0.1, SILVER, "u")
    # the leaf
    leaf = [(0.2, 0.0), (0.5, -0.02), (0.96, -0.3), (1.22, -0.82), (0.74, -0.72), (0.36, -0.5)]
    plate(leaf, 0.05, LEAF, f=0.2)
    for p, q, k in (((0.24, -0.06, 0.24), (1.14, -0.76, 0.24), 0), ((0.56, -0.3, 0.24), (0.58, -0.08, 0.24), 1), ((0.84, -0.52, 0.24), (0.92, -0.32, 0.24), 2), ((0.56, -0.32, 0.24), (0.42, -0.5, 0.24), 1)):
        with live(f"window 2.6 0.66 {1 - 0.2 * k:.2f}"):
            rod(p, q, 0.024, WARM)


def guitar():
    """What they sell, on its stand."""
    with place(0, 1.04, 0.0, (-7, 0, 0)):
        leaf_guitar()
    for s in (1, -1):
        rod((s * 0.5, 0.05, 0.3), (0, 1.4, -0.36), 0.05, INK)
        rod((s * 0.34, 0.2, 0.12), (s * 0.34, 0.2, 0.46), 0.045, INK)
    rod((0, 0.05, -0.8), (0, 1.4, -0.36), 0.05, INK)


def display():
    plinth(LEAF2, NAVY, OAK_)
    for k in range(5):  # the landing
        box(-0.96 + 0.48 * k, 0.86, 0, 0.44, 0.05, 2.3 if 0 < k < 4 else 1.5, OAK_ if k % 2 else SAND_)
    for s in (1, -1):  # posts, a rope, and the water under it all
        cyl(s * 1.02, 1.3, 0.5, 0.13, 0.96, OAK2)
        cyl(s * 1.02, 1.8, 0.5, 0.15, 0.08, FOAM)
        cyl(s * 1.02, 1.5, -0.6, 0.13, 1.36, OAK2)
        hose([(s * 1.02, 1.66, 0.5), (s * 1.02, 1.42, -0.05), (s * 1.02, 1.7, -0.6)], 0.045, SAND_, False)
    with place(-0.02, 3.0, -0.72):
        with live("swing 0 0 0  0 0 1  20 7"):
            wheel(1.18, 8, OAK2, GOLD)
    rod((0, 0.84, -0.8), (0, 2.9, -0.8), 0.11, OAK2)
    with place(0.06, 1.88, 0.16, (-6, -10, -10), 0.84):
        leaf_guitar()
    for k in range(7):  # foam
        a = math.radians(-78 + 26 * k)
        with live(f"bob 0 0.05 0  2.4 {1.1 * k:.1f}"):
            egg(1.3 * math.sin(a), 0.84, 1.3 * math.cos(a), 0.56, 0.2, 0.36, FOAM if k % 2 else LEAF3, (0, math.degrees(a), 0))
    with place(1.02, 2.0, 0.5):  # the lamp for the last one home
        with live("glow 2.4 0.25"):
            cyl(0, 0.08, 0, 0.12, 0.3, WARM)
        cyl(0, 0.26, 0, 0.17, 0.08, GOLD)


ITEM = ("SM_Guitar_Epic_JuniperFerry", guitar)
MEMBERS = (wren, abe)
