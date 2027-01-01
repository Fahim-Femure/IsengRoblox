"""Brittle Coil: a garage band whose amplifiers are all borrowed. What breaks is taped, and they have a lot of tape."""
from people import *
from pieces import *
from instruments import *
from stands import plinth

GREY, GREY2, RUST = Paint("#56535D"), Paint("#3B3941"), Paint("#8C4236")
WOOD, TAPE, TAPE2, BONE_ = Paint("#6F4429"), Paint("#C2BCB0"), Paint("#A09A8F"), Paint("#FAF6EF")
JEAN, JEAN2 = Paint("#5C7390"), Paint("#465A73")


def cross(r, w=0.14, t=0.04, paint=TAPE):
    """Two strips of tape over each other."""
    for a in (38, -44):
        box(0, 0, 0, 2 * r, w, t, paint, (0, 0, a))


def jeans(b, torn=True, paint=JEAN):
    for s in (1, -1):
        leg(b, s, paint, up=(0.74, 0.66), low=(0.64, 0.74))
        x = s * b.hips
        if torn and s > 0:  # one knee looks out
            with limb(side(s) + "LowerLeg"):
                box(x, b.knee - 0.1, 0.365, 0.44, 0.3, 0.04, b.skin)
                box(x, b.knee - 0.1, 0.38, 0.46, 0.04, 0.04, BONE_)
        boot(b, s, GREY2, high=0.5, size=1.06, sole=INK, toe=GREY)


def grit():
    """Sings. There is a face behind the hair, on good days."""
    b = Body(hip=2.02, hips=0.38, knee=1.04, waist=2.26, shoulder=3.44, wide=1.1, elbow=2.72, wrist=2.02, neck=3.74, head=(1.46, 1.48, 1.34), skin="fair")
    hair = Paint("#C79A52")
    with Model("Grit") as m:
        skull(b, back=False, ears=False)
        cap(b, hair, front=0.36, back=-0.5, lift=0.1, round_=0.3)
        eyes(b, apart=0.34, size=(0.2, 0.3), y=-0.06, lid=0.45, every=6.0)
        nose(b, w=0.2, h=0.18, y=-0.28)
        mouth(b, "open", y=-0.5, w=0.42)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            triangle((-0.8, y + 0.8, f - 0.04), (0.3, y + 0.86, f + 0.0), (-0.66, y - 0.66, f + 0.06), 0.18, hair)
            triangle((0.1, y + 0.86, f - 0.02), (0.82, y + 0.76, f - 0.06), (0.84, y - 0.9, f - 0.04), 0.16, hair.dark(0.1))
            for s in (1, -1):
                spike((s * 0.78, y + 0.3, 0.1), (s * 0.94, y - 1.5, 0.34), 0.8, 0.34, hair if s > 0 else hair.dark(0.1))
            box(0, y - 0.5, -0.72, 1.4, 1.5, 0.24, hair)
        trunk(b, BONE_, chest=1.66, belt=1.3, deep=0.9, belt_paint=GREY2)
        with limb("UpperTorso"):
            with place(0.0, 2.96, 0.47):
                cross(0.34)
            for s in (1, -1):  # a shirt of somebody larger
                box(s * 0.76, 2.94, 0, 0.44, 1.36, 1.04, RUST, (0, 0, s * -5))
                for k in range(2):
                    box(s * 0.76, 3.2 - 0.56 * k, 0, 0.47, 0.08, 1.07, GREY2, (0, 0, s * -5))
                box(s * 0.76, 2.94, 0.53, 0.08, 1.36, 0.02, GREY2, (0, 0, s * -5))
            box(0, 2.94, -0.48, 1.5, 1.36, 0.1, RUST)
        with limb("LowerTorso"):
            for s in (1, -1):
                box(s * 0.72, 1.9, 0, 0.42, 0.6, 1.08, RUST)
        for s in (1, -1):
            arm(b, s, RUST, up=(0.62, 0.62), low=(0.62, 0.74), cuff=GREY2)
            with limb(side(s) + "UpperArm"):
                box(s * b.wide, 3.0, 0, 0.66, 0.08, 0.66, GREY2)
        jeans(b)
        m.rig = b.rig()
    return m


def sully():
    """Plays the bass. He is the one who brought the cable."""
    b = Body(hip=1.84, hips=0.45, knee=0.96, waist=2.08, shoulder=3.34, wide=1.34, elbow=2.62, wrist=1.92, neck=3.64, head=(1.52, 1.42, 1.38), skin="tan")
    beard = Paint("#5A3A28")
    with Model("Sully") as m:
        skull(b, neck=0.34)
        eyes(b, apart=0.35, size=(0.2, 0.28), y=-0.02, every=5.2)
        brows(b, beard, tilt=4, y=0.24, w=0.42, h=0.12)
        nose(b, w=0.28, h=0.22, d=0.3, y=-0.22)
        mouth(b, "flat", y=-0.48, w=0.44)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            box(0, y - 0.62, 0.12, 1.3, 0.2, 1.2, beard)
            for s in (1, -1):
                box(s * 0.74, y - 0.3, 0.14, 0.1, 0.6, 0.7, beard)
            soft(0, y + 0.52, 0, 1.72, 0.34, 1.56, 0.5, GREY2)  # his cap, with a hole in it
            egg(0, y + 0.72, -0.04, 1.7, 0.96, 1.56, GREY)
            with place(0.4, y + 0.86, 0.62, (-24, 20, 0)):
                cross(0.24, 0.12)
        trunk(b, JEAN2, chest=2.02, belt=1.5, deep=1.0, belt_paint=WOOD)
        with limb("UpperTorso"):
            for s in (1, -1):
                with mirrored(s < 0):
                    plate([(0.06, 1.4), (0.62, 1.44), (0.78, 1.1), (0.16, 0.84)], 0.09, JEAN, 0, b.waist, 0.52)
                box(s * 0.52, 2.82, 0.52, 0.42, 0.34, 0.05, JEAN)
            box(0, 2.7, 0.52, 0.08, 1.1, 0.04, WOOD)
            # a coil of cable over one shoulder
            with place(0.2, 3.02, 0.02, (0, -16, 34)):
                for k in range(2):
                    ring(0, 0, -0.1 + 0.2 * k, 1.28 - 0.08 * k, 0.1, INK if k else GREY2, "f", 12)
                box(0, 1.26, 0, 0.3, 0.3, 0.5, TAPE)
                box(0.9, -0.88, 0, 0.3, 0.3, 0.5, TAPE, (0, 0, 45))
            with live("swing 1.0 2.0 0.7  0 0 1  10 2.1"):
                rod((1.02, 2.1, 0.62), (1.08, 1.34, 0.66), 0.07, INK)
                cyl(1.09, 1.2, 0.66, 0.1, 0.24, STEEL)
        for s in (1, -1):
            arm(b, s, JEAN2, up=(0.74, 0.7), low=(0.66, 0.7), cuff=JEAN, glove=1.08)
        jeans(b, False, GREY)
        m.rig = b.rig()
    return m


def ode():
    """Plays the drums. Every stick has been broken before."""
    b = Body(hip=1.56, hips=0.4, knee=0.88, waist=1.8, shoulder=2.94, wide=1.08, elbow=2.32, wrist=1.7, neck=3.18, head=(1.6, 1.48, 1.42), skin="dark")
    hair = Paint("#33272A")
    with Model("Ode") as m:
        skull(b, neck=0.28, back=False)
        cap(b, hair, front=0.4, back=-0.5, lift=0.04, round_=0)
        eyes(b, apart=0.37, size=(0.26, 0.4), y=-0.07, every=3.2)
        brows(b, hair, tilt=-4, y=0.25, w=0.36, h=0.09)
        nose(b, w=0.2, h=0.15, y=-0.31)
        mouth(b, "grin", y=-0.5, w=0.54)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for u, v, g, r in ((-0.8, 0.66, 0.2, 0.6), (0.0, 1.0, 0.24, 0.72), (0.8, 0.66, 0.2, 0.6), (-1.0, 0.06, -0.14, 0.54), (1.0, 0.06, -0.14, 0.54), (-0.62, 0.7, -0.6, 0.66), (0.62, 0.7, -0.6, 0.66), (0, 0.1, -0.84, 0.7)):
                ball(u, y + v, g, r, hair)
            rod((0.5, y + 1.0, 0.4), (1.1, y + 1.7, 0.1), 0.06, WOOD)  # a stick kept for later
            box(0.8, y + 1.35, 0.25, 0.16, 0.2, 0.16, TAPE, (0, 0, -40))
            with place(-0.5, y - 0.2, f + 0.02):
                cross(0.13, 0.07, 0.03, BONE_)
        trunk(b, GREY2, chest=1.52, belt=1.24, deep=0.88, belt_paint=WOOD)
        with limb("UpperTorso"):
            box(0, 2.5, 0.45, 0.8, 0.3, 0.03, TAPE, (0, 0, -8))
            for s in (1, -1):
                box(s * 0.44, 3.14, 0, 0.24, 0.12, 0.96, GREY)
        for s in (1, -1):
            arm(b, s, b.skin, hand=BONE_, up=(0.52, 0.48), low=(0.46, 0.46), cuff=TAPE)
            leg(b, s, JEAN, up=(0.8, 0.78), low=(0.48, 0.46))
            x = s * b.hips
            with limb(side(s) + "LowerLeg"):
                box(x, 0.84, 0, 0.8, 0.14, 0.82, JEAN2)
                box(x, 0.66, 0, 0.52, 0.14, 0.52, BONE_ if s > 0 else RUST)  # not a pair
            boot(b, s, RUST, high=0.4, size=1.1, sole=BONE_, toe=RUST)
        sticks(b, WOOD, TAPE, 1.0)
        m.rig = b.rig()
    return m


def taped():
    s_style(GREY, GREY2, OAK, WOOD)
    with place(-0.42, -0.42, 0.15):
        cross(0.3, 0.12, 0.04)
    with place(0.5, 0.42, 0.14):
        cross(0.2, 0.1, 0.04)
    box(0, 1.9, 0.02, 0.28, 0.24, 0.24, TAPE2)


def guitar():
    """What they sell."""
    on_stand(taped)


def amp(w, h, d, skin, cloth, knobs):
    box(0, h / 2, 0, w, h, d, skin)
    box(0, h * 0.4, d / 2, w * 0.86, h * 0.64, 0.04, cloth)
    box(0, h * 0.84, d / 2, w * 0.86, h * 0.16, 0.05, INK)
    for k in range(knobs):
        cyl(w * (-0.32 + 0.64 * k / max(1, knobs - 1)), h * 0.84, d / 2 + 0.05, 0.05, 0.06, BONE, "f")


def display():
    plinth(GREY, INK, GREY2, "rare")
    with place(-0.34, 0.84, -0.4, (0, 10, 0)):  # three amplifiers, from three neighbours
        amp(1.5, 1.3, 0.8, WOOD, TAPE2, 5)
        with place(0.1, 1.3, 0, (0, -14, 0)):
            amp(1.24, 1.0, 0.7, INK, RUST, 4)
            with place(-0.02, 1.0, 0, (0, 12, 0)):
                amp(0.9, 0.74, 0.6, TAPE, JEAN2, 3)
        with place(0.5, 0.5, 0.44):
            cross(0.36, 0.14)
    with place(0.42, 1.92, 0.42, (-8, -10, -10), 0.92):
        taped()
    with place(-0.7, 0.9, 0.72):  # and the cable
        for k in range(2):
            ring(0, 0.06 * k, 0, 0.3 - 0.03 * k, 0.05, INK, "y", 8)


ITEM = ("SM_Guitar_Rare_BrittleCoil", guitar)
MEMBERS = (grit, sully, ode)
