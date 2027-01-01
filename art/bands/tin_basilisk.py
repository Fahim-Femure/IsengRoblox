"""Tin Basilisk: a metal band, literally. Stage, armour and crown came out of the recycling; the king of the snakes is made of
cans."""
from people import *
from pieces import *
from instruments import *
from stands import plinth

TIN, TIN2, TIN3 = Paint("#BFC1CA"), Paint("#8F919E"), Paint("#63646F")
DARK, DARK2, RED, RED2 = Paint("#2B2A2E"), Paint("#1F1E22"), Paint("#A6452F"), Paint("#74301F")
LABEL, BONE_ = Paint("#E9C24A"), Paint("#FAF6EF")


def can(r, h, label=None, tab=True):
    """Standing on the origin."""
    cyl(0, h / 2, 0, r, h, TIN)
    if label:
        cyl(0, h / 2, 0, r + 0.012, h * 0.62, label)
    for v in (0.03, h - 0.03):
        cyl(0, v, 0, r + 0.035, 0.07, TIN2)
    if tab:
        egg(0, h + 0.03, r * 0.3, r * 0.5, 0.05, r * 0.8, TIN3)


def lid(r, paint=TIN):
    """The top of a can, seen from the front."""
    cyl(0, 0, 0, r, 0.05, paint, "f")
    cyl(0, 0, 0.02, r * 0.74, 0.05, TIN2, "f")


def vex():
    """Sings. The crown has edges, so nobody borrows it."""
    b = Body(hip=2.16, hips=0.38, knee=1.12, waist=2.38, shoulder=3.56, wide=1.18, elbow=2.84, wrist=2.16, neck=3.86, head=(1.46, 1.48, 1.34), skin="fair")
    hair = Paint("#2A2228")
    with Model("Vex") as m:
        skull(b, back=False, ears=False)
        cap(b, hair, front=0.36, back=-0.5, lift=0.08, round_=0)
        eyes(b, apart=0.35, size=(0.24, 0.34), y=-0.05, every=4.1)
        brows(b, hair, tilt=14, y=0.22, w=0.4, h=0.1)
        nose(b, w=0.18, h=0.18, y=-0.28)
        mouth(b, "grin", y=-0.5, w=0.58, tint=Paint("#4A1A1A"))
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                egg(s * 0.35, y - 0.05, f - 0.03, 0.5, 0.5, 0.06, Paint("#6B4A4F"))  # smoke round the eyes
                spike((s * 0.66, y + 0.5, 0.1), (s * 1.3, y - 1.3, 0.2), 1.0, 0.5, hair)
                spike((s * 0.7, y + 0.66, -0.1), (s * 1.56, y - 0.2, -0.1), 0.8, 0.5, hair)
            box(0, y - 0.4, -0.76, 1.5, 1.6, 0.3, hair)
            cyl(0, y + 0.68, 0, 0.92, 0.3, TIN)  # the crown
            cyl(0, y + 0.6, 0, 0.95, 0.07, TIN2)
            for k in range(7):
                a = -90 + 30 * k
                with place(0, y + 0.8, 0, (0, a, 0)):
                    high = 0.9 if a == 0 else 0.56 + 0.1 * (k % 2)
                    triangle((-0.24, 0, 0.9), (0.24, 0, 0.9), (0, high, 1.02), 0.07, TIN if k % 2 else TIN2)
            with place(0, y + 0.72, 0.94):
                lid(0.2, RED)
        trunk(b, DARK, chest=1.68, belt=1.14, deep=0.88, belt_paint=TIN2)
        with limb("UpperTorso"):
            plate([(-0.3, 1.34), (0.3, 1.34), (0, 0.4)], 0.05, b.skin, 0, b.waist, 0.45)
            for s in (1, -1):  # cans for shoulders
                with place(s * 1.08, 3.66, 0, (0, 0, -s * 62)):
                    with place(0, 0.1, 0):
                        can(0.52, 0.62, RED)

                box(s * 0.44, 2.9, 0.47, 0.1, 1.2, 0.05, TIN2, (0, 0, s * -18))
        with limb("LowerTorso"):
            with place(0, b.waist - 0.08, 0.5):
                lid(0.26)
        for s in (1, -1):
            arm(b, s, b.skin, up=(0.52, 0.48), low=(0.46, 0.48))
            x = s * b.wide
            with limb(side(s) + "LowerArm"):
                cyl(x, 2.42, 0, 0.36, 0.42, TIN)
                cyl(x, 2.42, 0, 0.375, 0.2, DARK)
            leg(b, s, DARK, up=(0.66, 0.52), low=(0.5, 1.0), hem=RED)
            boot(b, s, TIN2, high=0.3, size=1.0, sole=DARK2, lift=0.08)
        m.rig = b.rig()
    return m


def bram():
    """Plays the guitar. The bucket was full once, which explains the handle."""
    b = Body(hip=1.96, hips=0.45, knee=1.0, waist=2.18, shoulder=3.5, wide=1.4, elbow=2.76, wrist=2.02, neck=3.8, head=(1.5, 1.44, 1.38), skin="tan")
    beard = Paint("#8A4A2A")
    with Model("Bram") as m:
        skull(b, neck=0)
        eyes(b, apart=0.35, size=(0.2, 0.28), y=0.0, every=5.0)
        brows(b, beard, tilt=12, y=0.24, w=0.42, h=0.13)
        nose(b, w=0.28, h=0.22, d=0.3, y=-0.2)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            plate([(-0.74, 0.1), (0.74, 0.1), (0.6, -0.5), (0.24, -0.9), (-0.24, -0.9), (-0.6, -0.5)], 0.34, beard, 0, y - 0.46, f - 0.12)
            box(0, y - 0.42, f + 0.06, 0.5, 0.08, 0.06, Paint("#4A1A1A"))
            for s in (1, -1):
                box(s * 0.74, y - 0.34, 0.14, 0.16, 0.5, 0.74, beard)
            for k, (v, r) in enumerate(((0.56, 1.02), (0.84, 0.96), (1.1, 0.9))):  # the bucket
                cyl(0, y + v, 0, r, 0.3, TIN)
            cyl(0, y + 0.44, 0, 1.08, 0.1, TIN2)
            cyl(0, y + 0.86, 0, 0.985, 0.1, RED)
            cyl(0, y + 1.26, 0, 0.84, 0.06, TIN2)
            for s in (1, -1):
                cyl(s * 1.02, y + 0.6, 0, 0.13, 0.1, TIN3, "u")
            hose([(-1.04, y + 0.6, 0), (-0.96, y - 0.5, 0.36), (-0.5, y - 1.08, 0.6), (0.5, y - 1.08, 0.6), (0.96, y - 0.5, 0.36), (1.04, y + 0.6, 0)], 0.045, TIN3, False)
        trunk(b, DARK, chest=2.16, belt=1.6, deep=1.04, belt_paint=RED2)
        with limb("UpperTorso"):
            for k in range(2):  # studs in rows
                for u in (-0.7, -0.35, 0, 0.35, 0.7):
                    cyl(u, 3.3 - 0.9 * k, 0.54, 0.08, 0.08, TIN, "f")
            box(0, 2.86, 0.54, 0.9, 0.5, 0.06, RED)
            for s in (1, -1):  # fangs on it
                triangle((s * 0.12, 2.98, 0.58), (s * 0.34, 2.98, 0.58), (s * 0.2, 2.68, 0.58), 0.05, BONE_)
        for s in (1, -1):
            arm(b, s, b.skin, up=(0.76, 0.7), low=(0.64, 0.6), glove=1.1)
            x = s * b.wide
            with limb(side(s) + "LowerArm"):
                box(x, 2.3, 0, 0.74, 0.34, 0.74, DARK)
                for g in (-0.2, 0.2):
                    spike((x + s * 0.36, 2.3, g), (x + s * 0.72, 2.3, g), 0.2, 0.18, TIN)
            leg(b, s, DARK2, up=(0.8, 0.72), low=(0.7, 0.72))
            boot(b, s, TIN3, high=0.56, size=1.14, toe=TIN)
        m.rig = b.rig()
    return m


def ash():
    """Plays the bass. One scale for every concert."""
    b = Body(hip=2.1, hips=0.37, knee=1.08, waist=2.32, shoulder=3.4, wide=1.06, elbow=2.72, wrist=2.06, neck=3.68, head=(1.44, 1.48, 1.32), skin="brown")
    hair = Paint("#D9D5DE")
    with Model("Ash") as m:
        skull(b, back=False, ears=False)
        cap(b, hair, front=0.4, back=-0.5, lift=0.1, round_=0.3)
        eyes(b, apart=0.32, size=(0.22, 0.34), y=-0.05, every=5.5)
        nose(b, w=0.19, h=0.17, y=-0.28)
        mouth(b, "flat", y=-0.5, w=0.38)
        y, f = b.face_y, b.face_f
        with limb("Head"):  # a curtain of hair, parted
            triangle((-0.02, y + 0.86, f + 0.0), (-0.84, y + 0.72, f - 0.06), (-0.84, y - 1.5, f + 0.0), 0.18, hair)
            triangle((0.02, y + 0.86, f + 0.0), (0.84, y + 0.72, f - 0.06), (0.9, y - 1.6, f - 0.02), 0.18, hair)
            box(0, y - 0.7, -0.72, 1.4, 2.0, 0.22, hair)
            for s in (1, -1):
                box(s * 0.78, y - 0.5, -0.1, 0.16, 1.7, 0.9, hair)
        trunk(b, DARK, chest=1.52, belt=1.14, deep=0.86, belt_paint=RED2)
        with limb("UpperTorso"):  # a coat of lids, each over the next
            for r, (v, n, w) in enumerate(((2.62, 3, 0.42), (2.9, 4, 0.42), (3.18, 3, 0.44), (3.44, 4, 0.42))):
                for k in range(n):
                    with place((k - (n - 1) / 2) * w, v, 0.46 + 0.02 * r, (-14, 0, 0)):
                        lid(0.25, TIN if (k + r) % 2 else TIN2.light(0.14))
            box(0, 3.0, -0.44, 1.5, 1.2, 0.1, TIN2)
        with limb("LowerTorso"):
            for s in (1, -1):
                with live(f"swing {s * 0.3} 2.2 0.5  1 0 0  5 2.0 {s}"):
                    with place(s * 0.34, 1.86, 0.5, (-6, 0, 0)):
                        box(0, 0, 0, 0.5, 0.7, 0.05, DARK)
                        with place(0, -0.12, 0.05):
                            lid(0.2)
        for s in (1, -1):
            arm(b, s, DARK, up=(0.52, 0.48), low=(0.44, 0.48), cuff=TIN)
            with limb(side(s) + "UpperArm"):
                with place(s * (b.wide + 0.3), 3.3, 0, (0, s * 90, 0)):
                    lid(0.28)
            leg(b, s, DARK2, up=(0.6, 0.5), low=(0.48, 0.5))
            boot(b, s, DARK, high=0.7, size=0.98, toe=TIN)
        m.rig = b.rig()
    return m


def thane():
    """Plays the drums. He is inside the largest one."""
    b = Body(hip=1.3, hips=0.5, knee=0.76, waist=1.6, shoulder=3.1, wide=1.56, elbow=2.38, wrist=1.72, neck=3.44, head=(1.62, 1.4, 1.46), skin="deep")
    with Model("Thane") as m:
        skull(b, neck=0)
        eyes(b, apart=0.37, size=(0.23, 0.34), y=-0.04, every=3.6)
        brows(b, INK, tilt=10, y=0.2, w=0.42, h=0.12)
        nose(b, w=0.3, h=0.2, y=-0.26)
        mouth(b, "grin", y=-0.48, w=0.66)
        y, f = b.face_y, b.face_f
        with limb("Head"):  # a saucepan, and its handle
            cyl(0, y + 0.46, 0, 1.08, 0.1, TIN2)
            cyl(0, y + 0.8, 0, 1.02, 0.64, TIN)
            cyl(0, y + 1.14, 0, 0.96, 0.08, TIN2)
            with live(f"swing 0.9 {y + 0.6:.2f} 0  0 0 1  4 0.75"):
                bar((0.96, y + 0.56, 0), (2.06, y + 0.82, 0), 0.26, 0.1, DARK, up=(0, 1, 0))
                cyl(2.04, y + 0.82, 0, 0.1, 0.12, TIN2)
            for s in (1, -1):
                box(s * 0.84, y - 0.06, 0.1, 0.1, 0.8, 0.2, RED2)
        with limb("UpperTorso"):  # the barrel
            cyl(0, 2.42, 0, 1.12, 1.9, RED)
            for v in (1.52, 2.1, 2.74, 3.34):
                cyl(0, v, 0, 1.18, 0.1, TIN2)
            cyl(0, 3.38, 0, 1.0, 0.06, DARK2)
            cyl(0, 2.42, 0.02, 1.13, 0.44, LABEL)
            with place(0, 2.42, 1.14):  # the basilisk on its label
                for s in (1, -1):
                    triangle((s * 0.04, 0.14, 0), (s * 0.3, 0.14, 0), (s * 0.12, -0.18, 0), 0.05, DARK)
            for s in (1, -1):
                bar((s * 0.7, 3.3, 0.8), (s * 0.66, 3.62, -0.2), 0.24, 0.08, DARK2)
        with limb("LowerTorso"):
            cyl(0, 1.38, 0, 0.9, 0.3, DARK)
        for s in (1, -1):
            arm(b, s, b.skin, up=(0.74, 0.66), low=(0.6, 0.56), cuff=TIN2, glove=1.1)
            leg(b, s, DARK, up=(0.84, 0.78), low=(0.74, 0.78))
            boot(b, s, TIN3, high=0.4, size=1.14, toe=TIN)
        sticks(b, TIN2, TIN, 1.1)
        m.rig = b.rig()
    return m


def fanged():
    l_style(DARK, TIN2, DARK2, TIN3, TIN)
    for s in (1, -1):
        triangle((s * 0.42, 0.42, 0.18), (s * 0.62, 0.34, 0.18), (s * 0.2, -0.3, 0.18), 0.05, TIN)
        triangle((s * 0.36, -0.66, 0.18), (s * 0.54, -0.5, 0.18), (s * 0.24, -0.2, 0.18), 0.05, TIN)


def guitar():
    """What they sell."""
    on_stand(fanged, 1.1)


def display():
    plinth(RED, DARK, TIN3, "rare")
    # the basilisk: can after can, and two can openers for teeth
    path = [(-0.94, 0.84, 0.5, 90), (-1.02, 0.84, -0.14, 60), (-0.7, 0.9, -0.72, 20), (0.0, 1.0, -0.92, 0), (0.66, 1.3, -0.84, -20), (0.96, 1.9, -0.8, -50), (0.9, 2.6, -0.78, -84), (0.56, 3.2, -0.72, -120)]
    for k, (a, c) in enumerate(zip(path, path[1:])):
        p, q = a[:3], c[:3]
        m_ = mul(add(p, q), 0.5)
        r = 0.24 + 0.02 * k
        rod(p, q, r, TIN if k % 2 else TIN2)
        rod(lerp(p, q, 0.24), lerp(p, q, 0.76), r + 0.012, (RED2, LABEL, DARK)[k % 3])
    with live("swing 0.5 3.2 -0.7  0 1 0.3  14 4.2"):
        with place(0.34, 3.5, -0.5, (0, -24, 0)):
            box(0, 0.12, 0.2, 0.84, 0.4, 1.0, TIN)
            box(0, -0.16, 0.16, 0.7, 0.12, 0.8, TIN2, (14, 0, 0))
            for s in (1, -1):
                cyl(s * 0.34, 0.32, 0.3, 0.14, 0.12, LABEL, "u")
                cyl(s * 0.38, 0.32, 0.34, 0.06, 0.1, DARK, "u")
                spike((s * 0.24, -0.04, 0.66), (s * 0.24, -0.4, 0.68), 0.14, 0.1, BONE_)
            for k in range(3):
                spike((-0.2 + 0.2 * k, 0.3, -0.1), (-0.26 + 0.26 * k, 0.72, -0.24), 0.2, 0.06, TIN2)
    with place(-0.12, 1.96, 0.2, (-8, 8, 10), 0.94):
        fanged()


ITEM = ("SM_Guitar_Rare_TinBasilisk", guitar)
MEMBERS = (vex, bram, ash, thane)
