"""Brine Fins: a beach band that practises in the shed where the boards are kept. None of them has been quite dry for years."""
from people import *
from pieces import *
from instruments import *
from stands import plinth

SEA, SEA2, MINT = Paint("#2E8C86"), Paint("#1F6669"), Paint("#8FCDBF")
FOAM, SAND_, SAND2 = Paint("#FAF6EF"), Paint("#DCC59C"), Paint("#B8975F")
CORAL, CORAL2, SLATE_, STRAW = Paint("#E8765C"), Paint("#B9503C"), Paint("#45434A"), Paint("#E6C67A")


def board(high, w, paint, stripe, fin, t=0.12):
    """A surfboard that stands on the origin, its deck to the front."""
    egg(0, high / 2, 0, w, high, t, paint)
    egg(0, high / 2, 0, w * 0.34, high * 0.94, t * 1.3, stripe)  # through to its other side
    egg(0, high / 2, 0, w * 0.1, high * 0.9, t * 1.5, paint)
    for s in (1, -1):
        egg(s * w * 0.3, high * 0.62, 0, w * 0.1, high * 0.5, t * 1.24, stripe, (0, 0, s * 3))
    triangle((0, high * 0.16, -0.04), (0, high * 0.05, -0.04), (0, high * 0.06, -0.44), 0.06, fin)


def bare_legs(b, trunks, hem, foot=None):
    for s in (1, -1):
        leg(b, s, b.skin, up=(0.58, 0.52), low=(0.5, 0.46))
        x = s * b.hips
        with limb(side(s) + "UpperLeg"):
            box(x, b.hip - 0.28, 0, 0.8, 0.72, 0.86, trunks)
            box(x, b.hip - 0.62, 0, 0.83, 0.12, 0.89, hem)
        if foot:
            with limb(side(s) + "Foot"):
                toecap(x, 0.06, 0.14, 0.72, 0.12, 1.14, foot)
                toecap(x, 0.22, 0.14, 0.52, 0.22, 0.98, b.skin)
                bar((x - 0.28, 0.16, 0.2), (x + 0.28, 0.16, 0.2), 0.12, 0.3, hem, up=(0, 1, 0))


def kai():
    """Plays the guitar. The board stays on, in case the sea comes closer."""
    b = Body(hip=2.1, hips=0.4, knee=1.08, waist=2.32, shoulder=3.48, wide=1.14, elbow=2.76, wrist=2.08, neck=3.78, head=(1.46, 1.48, 1.34), skin="tan")
    hair = Paint("#F0CF86")
    with Model("Kai") as m:
        skull(b, neck=0.3)
        cap(b, hair, front=0.4, back=-0.5, lift=0.12, round_=0.4)
        eyes(b, apart=0.35, size=(0.22, 0.34), y=-0.05, tint=Paint("#1D4E56"), every=4.2)
        brows(b, hair.dark(0.3), tilt=-5, y=0.24, w=0.36, h=0.09)
        nose(b, w=0.2, h=0.16, y=-0.27, tint=FOAM)  # zinc
        mouth(b, "grin", y=-0.48, w=0.56)
        y, f = b.face_y, b.face_f
        with limb("Head"):  # hair the wind has combed
            for u, tip, w in ((-0.6, (-1.3, 0.9), 0.5), (-0.2, (-0.9, 1.36), 0.56), (0.3, (-0.2, 1.46), 0.56), (0.66, (0.5, 1.2), 0.46)):
                spike((u, y + 0.62, 0.3), (tip[0], y + tip[1], 0.5), w, 0.5, hair)
            for u, d in ((-0.4, 0.2), (0.1, 0.3), (0.5, 0.18)):
                triangle((u - 0.3, y + 0.48, f + 0.04), (u + 0.3, y + 0.48, f + 0.04), (u - 0.24, y + 0.48 - d - 0.1, f + 0.06), 0.12, hair)
        trunk(b, b.skin, chest=1.7, belt=1.24, deep=0.9, belt_paint=SEA2)
        with limb("UpperTorso"):  # a shirt with flowers, open
            for s in (1, -1):
                box(s * 0.74, 2.94, 0, 0.5, 1.4, 1.02, SEA, (0, 0, s * -5))
                triangle((s * 0.2, 3.66, 0.46), (s * 0.86, 3.62, 0.46), (s * 0.6, 3.2, 0.54), 0.08, MINT)
                v = 2.9 if s > 0 else 2.56
                cyl(s * 0.76, v, 0.52, 0.17, 0.04, FOAM, "f")
                cyl(s * 0.76, v, 0.54, 0.07, 0.04, CORAL, "f")
            box(0, 2.94, -0.48, 1.5, 1.4, 0.1, SEA)
            for k in range(3):
                ball(-0.14 + 0.14 * k, 3.5 - 0.07 * (k != 1) + 0.07, 0.47, 0.07, FOAM if k != 1 else CORAL)
            with place(-0.3, 0.9, -0.74, (0, 180, 15)):
                board(6.0, 1.9, FOAM, CORAL, SEA2)
            bar((0.72, 3.66, 0.3), (-0.5, 2.5, 0.5), 0.12, 0.06, SLATE_)
        for s in (1, -1):
            arm(b, s, SEA, up=(0.6, 0.66), low=(0.46, 0.44), bare=True)
        bare_legs(b, CORAL, FOAM, SAND2)
        m.rig = b.rig()
    return m


def mina():
    """Plays the guitar too. You hear her coming by the slap of her feet."""
    b = Body(hip=1.9, hips=0.4, knee=1.0, waist=2.14, shoulder=3.24, wide=1.0, elbow=2.58, wrist=1.96, neck=3.52, head=(1.52, 1.48, 1.36), skin="olive")
    hair = Paint("#3B2A26")
    with Model("Mina") as m:
        skull(b, neck=0.27)
        cap(b, hair, front=0.38, back=-0.4, lift=0.08, round_=0.34)
        eyes(b, apart=0.36, size=(0.25, 0.39), y=-0.07, every=3.4)
        brows(b, hair, tilt=-5, y=0.23, w=0.34, h=0.08)
        nose(b, w=0.17, h=0.14, y=-0.3)
        mouth(b, "smile", y=-0.49, w=0.5)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            # mask and snorkel
            box(0, y + 0.6, f + 0.08, 1.3, 0.5, 0.26, CORAL)
            for s in (1, -1):
                box(s * 0.33, y + 0.6, f + 0.2, 0.52, 0.34, 0.06, MINT)
            box(0, y + 0.6, 0, 1.72, 0.14, 1.52, SLATE_)
            hose([(0.5, y - 0.56, f + 0.1), (0.92, y - 0.6, 0.5), (1.02, y - 0.2, 0.3), (1.02, y + 1.3, 0.2)], 0.09, FOAM, False)
            cyl(1.02, y + 1.3, 0.2, 0.12, 0.26, CORAL)
            with live(f"swing 0 {y + 0.5:.2f} -0.7  0 0 1  9 1.8"):  # a tail, dripping
                cyl(0, y + 0.66, -0.78, 0.2, 0.2, CORAL)
                spike((0, y + 0.7, -0.84), (0.1, y - 1.1, -1.3), 0.66, 0.5, hair, side=(1, 0, 0))
        trunk(b, SLATE_, chest=1.38, belt=1.06, deep=0.8, belt_paint=SLATE_)
        with limb("UpperTorso"):  # a life vest
            for s in (1, -1):
                soft(s * 0.42, 2.84, 0.06, 0.76, 1.16, 1.14, 0.24, CORAL)
                box(s * 0.44, 2.96, 0.62, 0.66, 0.12, 0.06, FOAM)
                egg(s * 0.52, 3.46, 0, 0.46, 0.34, 1.06, CORAL)
            box(0, 2.56, 0.62, 1.52, 0.12, 0.06, SLATE_)
            box(0, 2.56, 0.66, 0.24, 0.18, 0.06, STEEL)
        for s in (1, -1):
            arm(b, s, b.skin, up=(0.48, 0.44), low=(0.42, 0.42))
            with limb(side(s) + "UpperArm"):
                box(s * b.wide, 3.02, 0, 0.54, 0.5, 0.54, SLATE_)
            leg(b, s, b.skin, up=(0.54, 0.48), low=(0.46, 0.44))
            x = s * b.hips
            with limb(side(s) + "UpperLeg"):
                box(x, b.hip - 0.24, 0, 0.66, 0.62, 0.72, SLATE_)
            with limb(side(s) + "Foot"):  # flippers
                box(x, 0.24, -0.02, 0.56, 0.34, 0.74, SEA)
                with place(x, 0.09, 0.3, (0, s * 9, 0)):
                    plate([(-0.24, 0), (0.24, 0), (0.46, 1.12), (0.2, 1.26), (0, 1.14), (-0.2, 1.26), (-0.46, 1.12)], 0.1, SEA, 0, 0, 0, (90, 0, 0))
                    box(0, 0.06, 0.6, 0.07, 0.06, 1.0, SEA2)
        m.rig = b.rig()
    return m


def cal():
    """Plays the bass. He floats through the slow songs."""
    b = Body(hip=1.62, hips=0.48, knee=0.9, waist=1.94, shoulder=3.24, wide=1.44, elbow=2.54, wrist=1.9, neck=3.54, head=(1.54, 1.42, 1.4), skin="brown")
    with Model("Cal") as m:
        skull(b, neck=0)
        cap(b, INK, front=0.4, back=-0.2, lift=0.02, round_=0)
        eyes(b, apart=0.36, size=(0.21, 0.3), y=0.0, lid=0.3, every=5.7)
        brows(b, INK, tilt=-5, y=0.28, w=0.42, h=0.1)
        nose(b, w=0.3, h=0.22, d=0.3, y=-0.2)
        mouth(b, "smile", y=-0.46, w=0.6)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            spike((0, y - 0.66, f + 0.02), (0, y - 0.98, f + 0.06), 0.34, 0.2, INK)
            cyl(0, y + 0.56, 0, 1.56, 0.08, STRAW)  # straw, and not new
            for k in range(5):
                a = 72 * k + 30
                with place(0, y + 0.55, 0, (0, a, 0)):
                    triangle((-0.4, 0, 1.46), (0.34, 0, 1.46), (0.1, 0, 1.84), 0.07, STRAW if k % 2 else SAND2)
            cyl(0, y + 0.68, 0, 0.94, 0.18, CORAL)
            cyl(0, y + 0.88, 0, 0.88, 0.3, STRAW)
            egg(0, y + 1.02, 0, 1.76, 0.5, 1.76, STRAW)
        trunk(b, MINT, chest=2.14, belt=1.86, deep=1.24, belt_paint=SEA2)
        with limb("UpperTorso"):
            soft(0, 3.46, 0.0, 1.5, 0.26, 1.34, 0.5, CORAL)  # a towel
            box(0.44, 2.94, 0.66, 0.46, 1.0, 0.1, CORAL)
            box(0.44, 2.6, 0.67, 0.47, 0.1, 0.1, FOAM)
            box(-0.44, 3.06, 0.66, 0.46, 0.76, 0.1, CORAL)
            box(-0.44, 2.8, 0.67, 0.47, 0.1, 0.1, FOAM)
        with limb("LowerTorso"):  # his ring
            with live("bob 0 0.05 0  2.8"):
                with live("swing 0 2.1 0  0 0 1  3 3.6"):
                    for k in range(6):
                        ring(0, 2.06, 0, 1.3, 0.34, CORAL if k % 2 else FOAM, "y", 2, arc=(60 * k, 60 * k + 60), squash=0.9)
        for s in (1, -1):
            arm(b, s, MINT, up=(0.72, 0.76), low=(0.58, 0.54), bare=True)
        bare_legs(b, SEA2, MINT, SLATE_)
        m.rig = b.rig()
    return m


def rip():
    """Plays the drums. That is not a shark. Probably."""
    b = Body(hip=1.48, hips=0.4, knee=0.84, waist=1.72, shoulder=2.84, wide=1.04, elbow=2.24, wrist=1.64, neck=3.08, head=(1.62, 1.46, 1.44), skin="fair")
    hair = Paint("#A6552E")
    grey, belly = Paint("#6F8792"), Paint("#E9EEEC")
    with Model("Rip") as m:
        skull(b, neck=0, back=False, ears=False)
        eyes(b, apart=0.37, size=(0.26, 0.4), y=-0.07, every=2.9)
        brows(b, hair, tilt=8, y=0.22, w=0.36, h=0.09)
        nose(b, w=0.18, h=0.15, y=-0.3, tint=FOAM)
        mouth(b, "grin", y=-0.49, w=0.56)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                for k in range(2):
                    ball(s * (0.5 + 0.13 * k), y - 0.25 - 0.05 * k, f - 0.02, 0.035, hair)
            # a bucket for a hat, upside down, still sandy
            cyl(0, y + 0.52, 0, 1.0, 0.12, CORAL2)
            cyl(0, y + 0.74, 0, 0.94, 0.4, CORAL)
            cyl(0, y + 1.1, 0, 0.84, 0.4, CORAL)
            cyl(0, y + 1.33, 0, 0.76, 0.1, CORAL2)
            with place(0, y + 0.86, 0.92, (-8, 0, 0)):
                scallop(0.34, 5, FOAM, MINT, 0.06, 140)
            for s in (1, -1):
                box(s * 0.8, y + 0.12, 0.06, 0.12, 0.8, 1.0, hair)
            box(0, y - 0.1, -0.7, 1.5, 1.2, 0.2, hair)
        trunk(b, grey, chest=1.54, belt=1.24, deep=0.94, belt_paint=grey)
        with limb("UpperTorso"):
            plate([(-0.46, 1.3), (0.46, 1.3), (0.36, 0.0), (-0.36, 0.0)], 0.05, belly, 0, b.waist, 0.48)
            for k in range(4):  # teeth on a string
                spike((-0.3 + 0.2 * k, 2.98 - 0.05 * (k in (1, 2)), 0.52), (-0.3 + 0.2 * k, 2.78 - 0.05 * (k in (1, 2)), 0.54), 0.12, 0.06, FOAM)
            # the fin
            triangle((0, 3.1, -0.44), (0, 2.0, -0.44), (0, 3.26, -1.5), 0.22, grey)
            triangle((0, 2.0, -0.44), (0, 2.5, -1.02), (0, 3.26, -1.5), 0.22, grey)
        with limb("LowerTorso"):
            with live("swing 0 1.6 -0.5  0 1 0  20 1.3"):
                spike((0, 1.66, -0.4), (0, 1.3, -1.3), 0.7, 0.3, grey, side=(1, 0, 0))
                triangle((0, 1.44, -1.06), (0, 1.9, -1.66), (0, 1.3, -1.3), 0.14, grey)
                triangle((0, 1.44, -1.06), (0, 0.84, -1.56), (0, 1.3, -1.3), 0.14, grey)
        for s in (1, -1):
            arm(b, s, grey, hand=b.skin, up=(0.52, 0.5), low=(0.48, 0.54), cuff=belly)
            leg(b, s, grey, up=(0.72, 0.68), low=(0.62, 0.66))
            boot(b, s, SEA, high=0.3, size=1.06, sole=FOAM, toe=SEA)
        sticks(b, SAND2, CORAL, 1.0)
        m.rig = b.rig()
    return m


def wavy():
    s_style(SEA, FOAM, OAK, SEA2, pick=SEA2)
    for v, n in ((0.01, 3), (-0.27, 2)):  # waves on the guard, between the pickups
        for i in range(n):
            u = -0.34 + 0.24 * i + (0.1 if n == 2 else 0)
            bar((u, v, 0.155), (u + 0.12, v + 0.07, 0.155), 0.05, 0.02, CORAL, up=(0, 0, 1))
            bar((u + 0.12, v + 0.07, 0.155), (u + 0.24, v, 0.155), 0.05, 0.02, CORAL, up=(0, 0, 1))


def guitar():
    """What they sell."""
    on_stand(wavy)


def display():
    plinth(SAND2, SEA2, SAND_, "rare")
    with place(-0.52, 0.8, -0.66, (-5, 8, 9)):
        board(4.0, 1.1, FOAM, CORAL, SEA2)
    with place(0.72, 0.8, -0.7, (-5, -8, -8)):
        board(3.6, 1.0, MINT, SEA, CORAL)
    for k in range(7):  # the sea has come as far as this
        a = math.radians(-84 + 28 * k)
        with live(f"bob 0 0.05 0  2.6 {1.1 * k:.1f}"):
            egg(1.28 * math.sin(a), 0.85, 1.28 * math.cos(a), 0.62, 0.22, 0.4, FOAM if k % 2 else SEA, (0, math.degrees(a), 0))
    with place(0.06, 1.9, 0.14, (-8, -6, -8), 0.9):
        wavy()
    with place(-0.78, 0.84, 0.5):  # somebody's bucket
        cyl(0, 0.2, 0, 0.22, 0.4, CORAL)
        cyl(0, 0.41, 0, 0.25, 0.06, CORAL2)
    with place(0.84, 0.88, 0.5, (-60, 20, 0)):
        scallop(0.34, 5, FOAM, MINT, 0.08, 150)


ITEM = ("SM_Guitar_Rare_BrineFins", guitar)
MEMBERS = (kai, mina, cal, rip)
