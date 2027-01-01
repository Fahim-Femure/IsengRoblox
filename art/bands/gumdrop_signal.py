"""Gumdrop Signal: three voices out of a sweet shop, where their song has been on since it opened. Their hair came out of the
jars: a gumdrop, two wrapped toffees, and a lollipop."""
from people import *
from pieces import *
from stands import plinth

RED, RED2, PINK = Paint("#DE5A3E"), Paint("#B04330"), Paint("#F2A08E")
MILK, MINT, MINT2 = Paint("#FBF4EA"), Paint("#4FB3A4"), Paint("#2E8C86")
LEMON, LEMON2, COCOA = Paint("#EFCB54"), Paint("#CFA332"), Paint("#5B3526")


def sugar(points, r=0.05, paint=MILK):
    for p in points:
        box(*p, r * 2, r * 2, r * 2, paint, (35, 45, 0))


def wrapped(r, paint, stripe, paper, turned=0, ends=(1, -1)):
    """A toffee in its paper, along u."""
    with place(0, 0, 0, (0, 0, turned)):
        ball(0, 0, 0, r, paint)
        for k in (-1, 1):
            cyl(k * r * 0.4, 0, 0, r * 0.94, r * 0.16, stripe, "u")
        cyl(0, 0, 0, r * 1.02, r * 0.18, stripe, "u")
        for s in ends:
            triangle((s * r * 0.86, 0, 0), (s * r * 1.9, r * 0.8, 0), (s * r * 1.9, -r * 0.8, 0), r * 0.5, paper)


def lolly(r, a, b, t=0.2, n=14):
    cyl(0, 0, 0, r, t, a, "f")
    cyl(0, 0, 0, r * 1.07, t * 0.6, b, "f")
    swirl(r * 0.94, r * 0.2, b, 1.75, n, t * 1.3)


def candy_legs(b, a, c, shoe):
    """Striped like a stick of rock."""
    for s in (1, -1):
        leg(b, s, a, up=(0.5, 0.5), low=(0.43, 0.43))
        x = s * b.hips
        with limb(side(s) + "LowerLeg"):
            for k in range(2):
                box(x, 0.5 + 0.28 * k, 0, 0.47, 0.12, 0.47, c)
        boot(b, s, shoe, high=0.3, size=0.92, sole=MILK)


def cleo():
    """Sings in front, and has never once combed it."""
    b = Body(hip=1.96, hips=0.34, knee=1.02, waist=2.22, shoulder=3.3, wide=1.0, elbow=2.64, wrist=2.02, neck=3.58, head=(1.54, 1.48, 1.38), skin="dark")
    with Model("Cleo") as m:
        skull(b, neck=0.27, back=False)
        eyes(b, apart=0.37, size=(0.27, 0.43), y=-0.1, every=3.6)
        nose(b, w=0.18, h=0.14, y=-0.34)
        mouth(b, "grin", y=-0.52, w=0.5)
        cheeks(b, Paint("#B4574A"), y=-0.34)
        y, f = b.face_y, b.face_f
        with limb("Head"):  # a gumdrop, sugar and all
            cyl(0, y + 0.66, -0.14, 1.06, 0.66, RED)
            egg(0, y + 1.08, -0.14, 2.3, 3.5, 2.24, RED)  # as high as it was worn that year
            soft(0, y - 0.1, -0.5, 1.84, 0.9, 0.8, 0.36, RED)
            points = []
            for k in range(18):
                a, h = math.radians(137.5 * k + 20), 0.06 + 0.05 * k
                n = math.sqrt(1 - h ** 2)
                points.append((1.16 * n * math.sin(a), y + 1.08 + 1.76 * h, -0.14 + 1.13 * n * math.cos(a)))
            sugar(points[0::2], 0.05, PINK)
            sugar(points[1::2], 0.05)
            # a ribbon round it, with its bow at the side
            cyl(0, y + 0.66, -0.14, 1.165, 0.22, MINT)
            with place(0.62, y + 0.68, 0.9, (0, 32, 0)):
                for s in (1, -1):
                    triangle((0, 0, 0), (s * 0.44, 0.26, 0), (s * 0.44, -0.26, 0), 0.14, MINT2)
                ball(0, 0, 0.03, 0.12, MINT)
            for s in (1, -1):
                for v, r in ((0.24, 0.16), (0.0, 0.12)):  # and what got away from it
                    ball(s * 0.74, y + v, f - 0.16, r, RED)
                ball(s * 0.84, y - 0.44, 0.1, 0.13, LEMON)
        trunk(b, MINT, chest=1.42, belt=1.04, deep=0.8, belt_paint=MILK)
        with limb("UpperTorso"):
            for s in (1, -1):
                egg(s * 0.3, 3.44, 0.3, 0.6, 0.22, 0.46, MILK, (16, 0, s * -16))
            for k in range(3):
                ball(0, 3.08 - 0.25 * k, 0.42, 0.09, (RED, LEMON, RED)[k])
        skirt(b, 1.3, 2.18, 1.34, 0.58, MINT, n=6, hem=MILK, squash=0.92, other=MINT2, start=30)
        for s in (1, -1):
            arm(b, s, b.skin, hand=MILK, up=(0.46, 0.44), low=(0.42, 0.42), cuff=MILK)
            with limb(side(s) + "UpperArm"):
                egg(s * b.wide, b.shoulder, 0, 0.76, 0.58, 0.76, MINT)
        candy_legs(b, MILK, RED, RED)
        m.rig = b.rig()
    return m


def patty():
    """Sings. Please do not pull."""
    b = Body(hip=1.78, hips=0.34, knee=0.96, waist=2.02, shoulder=3.06, wide=0.98, elbow=2.44, wrist=1.88, neck=3.32, head=(1.58, 1.5, 1.4), skin="fair")
    hair = Paint("#E58B4A")
    with Model("Patty") as m:
        skull(b, neck=0.27)
        cap(b, hair, front=0.38, back=-0.5, lift=0.1, round_=0.4)
        eyes(b, apart=0.38, size=(0.26, 0.41), y=-0.07, every=3.0)
        brows(b, hair.dark(0.3), tilt=-7, y=0.26, w=0.32, h=0.07)
        nose(b, w=0.15, h=0.12, y=-0.31)
        mouth(b, "open", y=-0.5, w=0.44)
        cheeks(b, PINK, y=-0.31)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for u, d in ((-0.44, 0.2), (0.0, 0.26), (0.44, 0.2)):
                triangle((u - 0.28, y + 0.5, f + 0.04), (u + 0.28, y + 0.5, f + 0.04), (u, y + 0.5 - d, f + 0.06), 0.12, hair)
            for s in (1, -1):  # the toffees
                with live(f"swing {s * 0.84} {y + 0.5:.2f} -0.1  0 0 1  7 1.6 {0.5 * s}"):
                    with place(s * 1.44, y + 0.6, -0.1, (0, 0, s * 14)):
                        wrapped(0.5, hair, MINT, MILK, ends=(s,))
                    cyl(s * 0.9, y + 0.5, -0.1, 0.18, 0.16, RED, "u")
                ball(s * 0.5, y - 0.18, f - 0.02, 0.03, hair.dark(0.3))
        trunk(b, LEMON, chest=1.38, belt=1.04, deep=0.8, belt_paint=RED)
        with limb("UpperTorso"):
            cyl(0, 3.24, 0.03, 0.6, 0.24, RED)
            triangle((-0.1, 3.14, 0.52), (0.44, 3.14, 0.52), (0.3, 2.6, 0.56), 0.08, RED)
            box(-0.3, 2.56, 0.41, 0.34, 0.3, 0.04, MILK)
        skirt(b, 1.14, 1.98, 1.28, 0.58, LEMON, n=6, hem=RED, squash=0.92, other=LEMON2, start=30)
        for s in (1, -1):
            arm(b, s, LEMON, up=(0.5, 0.5), low=(0.5, 0.6), cuff=RED)
        candy_legs(b, MILK, MINT, MINT2)
        m.rig = b.rig()
    return m


def rae():
    """Sings the low notes. It is strawberry, and it goes round."""
    b = Body(hip=2.16, hips=0.37, knee=1.12, waist=2.38, shoulder=3.46, wide=1.04, elbow=2.78, wrist=2.12, neck=3.74, head=(1.48, 1.48, 1.34), skin="olive")
    hair = COCOA
    with Model("Rae") as m:
        skull(b, neck=0.27)
        cap(b, hair, front=0.36, back=-0.4, lift=0.0, round_=0.56)
        eyes(b, apart=0.35, size=(0.23, 0.37), y=-0.06, every=4.4)
        brows(b, hair, tilt=5, y=0.24, w=0.36, h=0.08, lift=0.04)
        nose(b, w=0.18, h=0.15, y=-0.29)
        mouth(b, "side", y=-0.49, w=0.46, tint=Paint("#8E2F2F"))
        y, f = b.face_y, b.face_f
        with limb("Head"):
            triangle((-0.72, y + 0.7, f - 0.02), (0.74, y + 0.7, f - 0.06), (0.74, y + 0.06, f - 0.02), 0.14, hair)
            for s in (1, -1):
                box(s * 0.77, y - 0.24, 0.1, 0.12, 0.7, 0.5, hair)
            # the lollipop
            cyl(0.1, y + 0.9, -0.2, 0.09, 0.6, MILK)
            with live(f"swing 0.1 {y + 1.7:.2f} -0.2  0 0 1  40 3.8"):
                with place(0.1, y + 1.72, -0.2, (0, 0, 0)):
                    lolly(0.94, RED, MILK, 0.26)
            box(0, y + 0.42, 0, 1.68, 0.2, 1.54, MINT)
            ball(0.1, y + 0.98, -0.2, 0.19, MINT)
        trunk(b, MILK, chest=1.5, belt=1.12, deep=0.84, belt_paint=MINT2)
        with limb("UpperTorso"):
            for k in range(3):  # stripes at a slant
                box(0.04, 2.66 + 0.34 * k, 0.43, 1.18 + 0.1 * k, 0.14, 0.03, RED, (0, 0, 14))
            for s in (1, -1):
                box(s * 0.72, 3.0, 0, 0.2, 1.2, 0.9, MINT, (0, 0, s * -6))
        for s in (1, -1):
            arm(b, s, MILK, hand=b.skin, up=(0.5, 0.48), low=(0.48, 0.74), cuff=RED)
            leg(b, s, MINT, up=(0.66, 0.5), low=(0.5, 1.08), hem=MILK)
            boot(b, s, LEMON, high=0.3, size=1.0, sole=RED, lift=0.1)
        m.rig = b.rig()
    return m


def mic(stand=True):
    """What they sell: a microphone with rings of boiled sugar."""
    at = 2.3 if stand else 0.0
    with place(0, at, 0):
        cyl(0, 0.3, 0, 0.17, 0.62, MILK)
        for k, tint in enumerate((RED, LEMON, MINT, RED)):
            cyl(0, 0.08 + 0.15 * k, 0, 0.215, 0.1, tint)
        cyl(0, 0.66, 0, 0.3, 0.14, RED)
        ball(0, 0.98, 0, 0.42, SILVER)
        for h in (-0.16, 0.0, 0.16):
            cyl(0, 0.98 + h, 0, math.sqrt(0.42 ** 2 - h * h) + 0.008, 0.035, SLATE)
        for a in (0, 60, 120):
            cyl(0, 0.98, 0, 0.428, 0.03, SLATE, "u", (0, a, 0))
        cyl(0, 0.98, 0, 0.44, 0.1, RED)
    if stand:
        cyl(0, 0.07, 0, 0.64, 0.14, MINT2)
        cyl(0, 0.17, 0, 0.48, 0.08, MILK)
        rod((0, 0.1, 0), (0, at, 0), 0.07, SILVER)
        with place(0, 1.3, 0):
            wrapped(0.16, LEMON, RED, MILK)


def display():
    plinth(RED, RED2, MILK, "rare")
    # the jar it was kept in
    glass = Paint("#DCEFF2", "s", 0.86)
    cyl(0, 2.24, 0, 1.12, 2.7, glass)
    cyl(0, 0.94, 0, 1.16, 0.14, MINT2)
    cyl(0, 3.64, 0, 1.0, 0.16, glass)
    cyl(0, 3.82, 0, 1.06, 0.2, RED)
    cyl(0, 3.96, 0, 0.9, 0.14, MILK)
    ball(0, 4.2, 0, 0.22, RED)
    # what was in it with it
    heap = [(-0.66, 1.16, 0.3, RED), (-0.2, 1.14, 0.7, LEMON), (0.34, 1.16, 0.66, MINT), (0.74, 1.14, 0.2, RED), (0.56, 1.16, -0.5, LEMON), (-0.5, 1.16, -0.56, MINT), (0.0, 1.14, -0.76, RED), (-0.8, 1.12, -0.16, LEMON), (0.24, 1.36, 0.34, RED), (-0.36, 1.38, 0.22, MINT)]
    for u, v, g, tint in heap:
        cyl(u, v - 0.1, g, 0.22, 0.18, tint)
        egg(u, v + 0.02, g, 0.44, 0.4, 0.44, tint)
    with place(0.04, 1.2, 0, (0, 0, -7), 1.3):
        mic(False)
    with place(-1.06, 1.24, 0.72, (0, 0, 16)):
        rod((0, -0.4, 0), (0, 0.3, 0), 0.04, MILK)
        with place(0, 0.5, 0):
            lolly(0.34, MINT, MILK, 0.12, 9)


ITEM = ("SM_Mic_Rare_GumdropSignal", mic)
MEMBERS = (cleo, patty, rae)
