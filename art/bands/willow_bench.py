"""Willow Bench: a singer who has always sat on the same bench in the park, and the friend who kept the place beside him. The tree
over it has more or less adopted them."""
from people import *
from pieces import *
from instruments import acoustic, on_stand
from stands import plinth

LEAF, LEAF2, LEAF3 = Paint("#4E9A6E"), Paint("#2E7460"), Paint("#8CC07E")
OAK_, OAK2, CORD = Paint("#B9844F"), Paint("#8A5E36"), Paint("#A86B3C")
PAPER, SAND_, DENIM = Paint("#FAF6EF"), Paint("#D8C09C"), Paint("#5F7C98")
SUNNY, ROBIN = Paint("#EBC455"), Paint("#D8683F")


def strand(u, y, f, long, n, beat, late, lean=0.0, size=0.5):
    """A branch that hangs down with its leaves. It moves from where it grows, and its lower half once more."""
    def leaves(ks):
        for k in ks:
            t = (k + 0.4) / n
            s = 0 if k == n - 1 else 1 if k % 2 else -1
            egg(u + lean * t + s * size * 0.3, y - long * t - size * 0.36, f, size * 0.36, size, 0.09, (LEAF, LEAF3)[k % 2], (0, 0, s * 36))
    half = (u + lean * 0.5, y - long * 0.5, f)
    axis = f"{-0.5 if f > 0 else 0.5} 0 1"
    with live(f"swing {u:.2f} {y:.2f} {f:.2f}  {axis}  5 {beat} {late}"):
        bar((u, y, f), half, 0.06, 0.06, LEAF2, up=(0, 0, 1))
        leaves(range(n // 2))
        with live(f"swing {half[0]:.2f} {half[1]:.2f} {f:.2f}  {axis}  8 {beat} {late - 0.8:.1f}"):
            bar(half, (u + lean, y - long * 0.94, f), 0.05, 0.05, LEAF2, up=(0, 0, 1))
            leaves(range(n // 2, n))


def bird(paint=ROBIN, back=CORD):
    """Sitting on the origin, its beak to +u."""
    egg(0, 0.17, 0, 0.42, 0.34, 0.32, back)
    egg(0.07, 0.14, 0, 0.3, 0.26, 0.3, paint)
    ball(0.16, 0.36, 0, 0.14, back)
    egg(0.32, 0.35, 0, 0.2, 0.08, 0.08, SUNNY)
    spike((-0.14, 0.2, 0), (-0.46, 0.3, 0), 0.06, 0.16, back)


def hollis():
    """Sings and plays the guitar. Sat down in spring, and has been growing since."""
    b = Body(hip=2.06, hips=0.39, knee=1.06, waist=2.3, shoulder=3.5, wide=1.12, elbow=2.78, wrist=2.08, neck=3.8, head=(1.48, 1.48, 1.34), skin="tan")
    hair = Paint("#7A4A2C")
    with Model("Hollis") as m:
        skull(b, back=False, ears=False)
        cap(b, hair, front=0.4, back=-0.5, lift=0.08, round_=0.3)
        eyes(b, apart=0.34, size=(0.21, 0.31), y=-0.03, every=5.7)
        brows(b, hair, tilt=-6, y=0.24, w=0.38, h=0.1)
        nose(b, w=0.22, h=0.2, y=-0.24)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):  # long hair, and a beard that is serious about it
                triangle((s * 0.02, y + 0.84, f - 0.02), (s * 0.82, y + 0.72, f - 0.06), (s * 0.8, y - 1.2, f - 0.02), 0.16, hair)
                box(s * 0.79, y - 0.5, -0.1, 0.16, 1.5, 0.9, hair)
                spike((s * 0.0, y - 0.38, f + 0.06), (s * 0.5, y - 0.44, f + 0.01), 0.18, 0.12, hair.light(0.12))
            box(0, y - 0.56, f - 0.12, 1.3, 0.3, 0.3, hair.light(0.06))
            triangle((-0.65, y - 0.7, f - 0.12), (0.65, y - 0.7, f - 0.12), (0, y - 1.34, f - 0.12), 0.3, hair.light(0.06))
            box(0, y - 0.6, -0.7, 1.4, 1.7, 0.2, hair)
            # the crown: what the willow has to say about it
            ring(0, y + 0.66, 0, 1.0, 0.11, OAK2, "y", 8, squash=0.94)
            for k, a in enumerate((-66, 66, 138, -138)):
                u, g = 1.04 * math.sin(math.radians(a)), 0.98 * math.cos(math.radians(a))
                strand(u, y + 0.66, g, 2.3 if abs(a) > 90 else 1.9, 5, 3.0 + 0.2 * k, 1.1 * k, 0.16 * (1 if u > 0 else -1))
            with place(-0.3, y + 0.74, 0.52, (0, 24, 0)):
                with live("swing 0 0 0  0 0 1  8 1.4"):
                    bird()
        trunk(b, PAPER, chest=1.4, belt=1.4, deep=0.9, belt_paint=OAK2)
        with limb("UpperTorso"):
            for s in (1, -1):  # corduroy, the colour of the path
                box(s * 0.74, 2.96, 0, 0.5, 1.4, 1.04, SAND_, (0, 0, s * -5))
                triangle((s * 0.22, 3.66, 0.5), (s * 0.86, 3.6, 0.48), (s * 0.44, 2.9, 0.56), 0.09, OAK_)
            box(0, 2.96, -0.48, 1.5, 1.4, 0.1, SAND_)
        for s in (1, -1):
            arm(b, s, SAND_, up=(0.6, 0.6), low=(0.58, 0.58), cuff=OAK_)
            with limb(side(s) + "LowerArm"):
                box(s * (b.wide + 0.29), 2.72, 0, 0.06, 0.34, 0.34, OAK_)
            leg(b, s, DENIM, up=(0.7, 0.56), low=(0.56, 1.0), hem=PAPER)
            boot(b, s, OAK2, high=0.3, size=1.02, sole=INK)
        m.rig = b.rig()
    return m


def bea():
    """Sings the second voice. Brought the sandwiches, and the weather."""
    b = Body(hip=1.84, hips=0.35, knee=0.98, waist=2.1, shoulder=3.14, wide=1.0, elbow=2.5, wrist=1.92, neck=3.4, head=(1.52, 1.48, 1.36), skin="deep")
    hair = Paint("#33241F")
    with Model("Bea") as m:
        skull(b, neck=0.27)
        cap(b, hair, front=0.36, back=-0.5, lift=0.02, round_=0)
        eyes(b, apart=0.36, size=(0.25, 0.39), y=-0.08, every=3.5)
        brows(b, hair, tilt=-6, y=0.22, w=0.34, h=0.08)
        nose(b, w=0.18, h=0.15, y=-0.31)
        mouth(b, "smile", y=-0.5, w=0.5)
        cheeks(b, Paint("#B4604A"), y=-0.31)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                ball(s * 0.84, y - 0.3, -0.16, 0.42, hair)
                ball(s * 0.94, y - 0.72, -0.1, 0.34, hair)
            # a hat like an upturned flower, and it is one: six petals and a middle
            for k in range(6):
                with place(0, y + 0.66, 0, (0, 60 * k + 30, 0)):
                    with place(0, 0, 0.7, (11, 0, 0)):
                        box(0, 0, 0.36, 1.02, 0.1, 0.8, PAPER)
                        cyl(0, 0, 0.74, 0.51, 0.1, PAPER)
            cyl(0, y + 0.72, 0, 0.94, 0.2, LEAF2)
            cyl(0, y + 0.9, 0, 0.86, 0.3, SUNNY)
            egg(0, y + 1.04, 0, 1.72, 0.5, 1.72, SUNNY)
            with live(f"swing 0 {y + 1.24:.2f} 0  0 0 1  12 1.3"):
                egg(0.26, y + 1.46, 0, 0.2, 0.66, 0.08, LEAF, (0, 0, -40))
                egg(-0.16, y + 1.4, 0, 0.16, 0.48, 0.08, LEAF3, (0, 0, 32))
        trunk(b, LEAF2, chest=1.42, belt=1.04, deep=0.8, belt_paint=OAK2)
        with limb("UpperTorso"):
            for s in (1, -1):
                box(s * 0.34, 2.96, 0.42, 0.2, 0.9, 0.05, PAPER)
                triangle((s * 0.02, 3.34, 0.44), (s * 0.5, 3.3, 0.42), (s * 0.26, 3.02, 0.46), 0.06, PAPER)
            for u, v in ((-0.06, 2.74), (0.06, 2.4)):
                ball(u, v, 0.42, 0.06, SUNNY)
        skirt(b, 0.96, 2.04, 1.2, 0.58, PAPER, n=6, hem=LEAF2, squash=0.92, other=LEAF3, start=30)
        for s in (1, -1):
            arm(b, s, b.skin, up=(0.45, 0.45), low=(0.41, 0.41))
            with limb(side(s) + "UpperArm"):
                egg(s * b.wide, b.shoulder, 0, 0.74, 0.56, 0.74, PAPER)
            leg(b, s, b.skin, up=(0.46, 0.46), low=(0.41, 0.41))
            boot(b, s, OAK_, high=0.34, size=0.92, sole=OAK2)
        with limb("LeftLowerArm"):  # the basket, over her arm
            u, v = b.wide + 0.1, 2.34
            with live(f"hang {u:.2f} {v:.2f} 0"):
                with live(f"swing {u:.2f} {v:.2f} 0  0 0 1  6 2.3"):
                    u += 0.52
                    hose([(u - 0.42, v - 0.56, 0.06), (u - 0.6, v, 0.06), (u - 0.1, v + 0.12, 0.06), (u + 0.36, v - 0.1, 0.06), (u + 0.42, v - 0.56, 0.06)], 0.055, OAK2, False)
                    box(u, v - 0.84, 0.06, 0.94, 0.52, 0.78, OAK_)
                    box(u, v - 0.84, 0.06, 0.98, 0.1, 0.82, CORD)
                    box(u, v - 0.58, 0.06, 1.0, 0.1, 0.84, OAK2)
                    box(u + 0.16, v - 0.52, 0.1, 0.62, 0.12, 0.7, ROBIN, (0, 0, 6))
                    box(u + 0.3, v - 0.72, 0.5, 0.34, 0.34, 0.05, ROBIN, (0, 0, 4))
                    cyl(u - 0.24, v - 0.36, 0.0, 0.1, 0.5, LEAF2)
        m.rig = b.rig()
    return m


def leafed():
    acoustic(OAK2, OAK_, CORD, SAND_, LEAF2)
    for k in range(8):  # willow leaves round the hole
        a = math.tau * k / 8
        with place(0.22 * math.sin(a), 0.06 + 0.22 * math.cos(a), 0.2, (0, 0, -math.degrees(a) - 24)):
            triangle((-0.05, 0.06, 0), (0.05, 0.06, 0), (0, 0.28, 0), 0.03, LEAF if k % 2 else LEAF3)


def guitar():
    """What they sell."""
    on_stand(leafed, 1.04)


def display():
    plinth(LEAF2, OAK2, LEAF, "rare")
    # the bench
    for s in (1, -1):
        box(s * 0.92, 1.1, 0.1, 0.12, 0.56, 0.1, INK)
        box(s * 0.92, 1.5, -0.5, 0.12, 1.4, 0.1, INK, (-8, 0, 0))
        box(s * 0.92, 1.38, -0.16, 0.12, 0.1, 0.8, INK)
    for k in range(3):
        box(0, 1.46, 0.14 - 0.24 * k, 2.1, 0.08, 0.2, OAK_ if k % 2 else CORD)
    for k in range(3):
        box(0, 1.74 + 0.24 * k, -0.52 - 0.035 * k, 2.1, 0.2, 0.08, CORD if k % 2 else OAK_, (-8, 0, 0))
    # and its tree
    rod((1.06, 0.84, -0.7), (1.14, 3.4, -0.74), 0.16, OAK2)
    hose([(1.14, 3.3, -0.74), (0.86, 4.2, -0.6), (0.1, 4.56, -0.3), (-0.8, 4.4, -0.2)], [0.15, 0.12, 0.09, 0.05], OAK2)
    rod((0.96, 3.9, -0.64), (1.26, 4.0, -0.3), 0.06, OAK2)
    for k, (u, v, g, long) in enumerate(((-0.86, 4.38, -0.1, 2.1), (-0.3, 4.52, -0.56, 1.7), (1.22, 3.98, -0.3, 2.3))):
        strand(u, v, g, long, 6, 3.0 + 0.2 * k, 1.2 * k, 0.1, 0.34)
    with place(0.2, 2.22, -0.02, (-14, -6, 9), 0.82):
        leafed()
    with place(-0.78, 2.32, -0.58, (0, -20, 0)):
        bird()


ITEM = ("SM_Guitar_Rare_WillowBench", guitar)
MEMBERS = (hollis, bea)
