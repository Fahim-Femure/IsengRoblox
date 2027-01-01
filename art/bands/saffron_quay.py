"""Saffron Quay: blues from the docks, by people whose amplifier is always wet with salt. Everything is the colour of the sun
going down behind the cranes."""
from people import *
from pieces import *
from stands import plinth

SUN, SUN2, DUSK_ = Paint("#F2A33A"), Paint("#C97A24"), Paint("#B4532E")
WOOD, WOOD2, ROPE = Paint("#7B4B2D"), Paint("#553320"), Paint("#D5B98A")
DARK, CREAM_, SEA = Paint("#2B2A2E"), Paint("#F3E7D1"), Paint("#3F6F78")
STEEL_ = Paint("#BDB8B1")


def coil(R, turns, r=0.1, tilt=0):
    """Rope, ready to be thrown."""
    for k in range(turns):
        ring(0, 0, 0.14 * (k - (turns - 1) / 2), R - 0.05 * (k % 2), r, ROPE if k % 2 else ROPE.dark(0.14), "f", 11)


def odell():
    """Sings. He has worn the coat in every weather and the weather has worn it too."""
    b = Body(hip=2.1, hips=0.4, knee=1.08, waist=2.34, shoulder=3.56, wide=1.18, elbow=2.84, wrist=2.12, neck=3.86, head=(1.46, 1.48, 1.34), skin="dark")
    beard = Paint("#CFC8BE")
    with Model("Odell") as m:
        skull(b, neck=0.3)
        eyes(b, apart=0.35, size=(0.2, 0.28), y=-0.02, lid=0.4, every=5.8)
        brows(b, beard, tilt=-7, y=0.24, w=0.42, h=0.13)
        nose(b, w=0.28, h=0.22, d=0.3, y=-0.22)
        mouth(b, "smile", y=-0.5, w=0.44)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                box(s * 0.73, y - 0.26, 0.1, 0.12, 0.7, 0.72, beard)
                spike((s * 0.02, y - 0.36, f + 0.07), (s * 0.5, y - 0.44, f + 0.02), 0.18, 0.12, beard)
            plate([(-0.74, 0.04), (-0.34, -0.14), (0.34, -0.14), (0.74, 0.04), (0.5, -0.5), (-0.5, -0.5)], 0.3, beard, 0, y - 0.46, f - 0.12)
            # a low hat, tipped
            with place(0, y + 0.56, 0, (-4, 0, -7)):
                cyl(0, 0, 0, 1.14, 0.1, WOOD2)
                cyl(0, 0.12, 0, 0.88, 0.18, SUN2)
                soft(0, 0.42, 0, 1.62, 0.46, 1.5, 0.6, WOOD2)
                with place(0.84, 0.22, 0.2, (0, 60, 16)):
                    feather(0.9, 0.22, CREAM_, 0.05)
        trunk(b, CREAM_, chest=1.7, belt=1.24, deep=0.9, belt_paint=WOOD2)
        with limb("UpperTorso"):
            for s in (1, -1):  # the coat
                box(s * 0.76, 3.0, 0, 0.5, 1.48, 1.06, SUN, (0, 0, s * -4))
                with mirrored(s < 0):
                    plate([(0.16, 1.46), (0.92, 1.44), (0.96, 1.06), (0.7, 1.02), (0.4, 0.2)], 0.1, SUN2, 0, b.waist, 0.52)
                bar((s * 0.5, 3.7, 0.46), (s * 0.36, 2.4, 0.5), 0.12, 0.05, DARK)
            box(0, 3.0, -0.48, 1.5, 1.48, 0.12, SUN)
            cyl(0, 3.8, 0, 0.56, 0.24, DUSK_)
            triangle((-0.16, 3.72, 0.5), (0.3, 3.72, 0.5), (0.16, 3.2, 0.54), 0.08, DUSK_)
        with limb("LowerTorso"):
            for k, (u, g) in enumerate(((0.72, 0), (-0.72, 0))):
                with live(f"swing 0 2.3 0  0 0 1  3 3.0 {k}"):
                    taper(u, 1.5, 0, 1.7, (0.74, 1.2), (0.5, 1.2), SUN)
                    box(u, 1.86, 0.62, 0.44, 0.14, 0.06, SUN2)
            taper(0, 1.5, -0.52, 1.7, (1.6, 0.12), (1.3, 0.12), SUN)
        for s in (1, -1):
            arm(b, s, SUN, up=(0.62, 0.58), low=(0.58, 0.68), cuff=SUN2)
            leg(b, s, DARK, up=(0.68, 0.6), low=(0.58, 0.62))
            boot(b, s, WOOD, high=0.5, size=1.04, sole=DARK)
        m.rig = b.rig()
    return m


def otis():
    """Plays the guitar. The catch came along; it is fresher than the songs, he says."""
    b = Body(hip=1.9, hips=0.47, knee=0.98, waist=2.14, shoulder=3.5, wide=1.48, elbow=2.74, wrist=1.98, neck=3.8, head=(1.48, 1.4, 1.36), skin="brown")
    with Model("Otis") as m:
        skull(b, neck=0.36)
        eyes(b, apart=0.34, size=(0.19, 0.27), y=0.0, every=4.9)
        brows(b, INK, tilt=5, y=0.24, w=0.42, h=0.12)
        nose(b, w=0.3, h=0.24, d=0.3, y=-0.2)
        mouth(b, "smile", y=-0.46, w=0.58)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            soft(0, y + 0.5, 0, 1.64, 0.3, 1.52, 0.5, DUSK_)
            egg(0, y + 0.66, 0, 1.62, 0.8, 1.5, DUSK_)
            ball(0, y + 1.08, 0, 0.18, CREAM_)
            for s in (1, -1):
                box(s * 0.5, y - 0.54, f + 0.0, 0.4, 0.07, 0.05, INK, (0, 0, s * 20))
        trunk(b, CREAM_, chest=2.3, belt=1.66, deep=1.08, belt_paint=WOOD2)
        with limb("UpperTorso"):
            for k in range(3):
                v = 2.44 + 0.4 * k
                w = 1.66 + 0.64 * (v - b.waist) / (b.shoulder + 0.22 - b.waist)
                box(0, v, 0, w + 0.03, 0.15, 1.11, SEA)
            for s in (1, -1):
                bar((s * 0.74, 3.7, 0.5), (s * 0.56, 2.2, 0.57), 0.22, 0.07, WOOD)
            # a crate on his back, and who is in it
            with place(0, 3.2, -1.02, (0, 0, -5)):
                for v in (-0.5, 0.0, 0.5):
                    box(0, v, 0.34, 2.1, 0.36, 0.08, ROPE)
                    box(0, v, -0.34, 2.1, 0.36, 0.08, ROPE)
                for s in (1, -1):
                    box(s * 1.04, 0, 0, 0.12, 1.5, 0.78, ROPE.dark(0.16))
                for k, (u, a, h) in enumerate(((-0.6, 14, 1.0), (0.1, -6, 1.3), (0.66, -18, 1.06))):
                    with live(f"swing {u} 3.9 -1.0  0 0 1  {7 + 3 * k} {0.9 + 0.3 * k:.1f} {k}"):
                        with place(u, 0.7, 0, (0, 0, a)):
                            egg(0, h * 0.24, 0, 0.42, h, 0.24, STEEL_ if k % 2 else SEA)
                            triangle((0, h * 0.62, 0), (-0.34, h * 1.02, 0), (-0.02, h * 0.86, 0), 0.08, STEEL_ if k % 2 else SEA)
                            triangle((0, h * 0.62, 0), (0.34, h * 1.02, 0), (0.02, h * 0.86, 0), 0.08, STEEL_ if k % 2 else SEA)
        for s in (1, -1):
            arm(b, s, b.skin, up=(0.84, 0.76), low=(0.72, 0.62), glove=1.16)
            x = s * b.wide
            with limb(side(s) + "UpperArm"):
                box(x, 3.34, 0, 0.9, 0.4, 0.9, CREAM_)
                box(x, 3.16, 0, 0.93, 0.1, 0.93, SEA)
            leg(b, s, DARK, up=(0.84, 0.76), low=(0.74, 0.78))
            boot(b, s, SUN2, high=0.66, size=1.14, sole=WOOD2)
        m.rig = b.rig()
    return m


def junie():
    """Sings, and answers herself on the harmonica. The evening is in her skirt."""
    b = Body(hip=1.98, hips=0.36, knee=1.04, waist=2.26, shoulder=3.36, wide=1.0, elbow=2.7, wrist=2.06, neck=3.64, head=(1.5, 1.48, 1.36), skin="deep")
    hair = Paint("#2A1E1E")
    with Model("Junie") as m:
        skull(b, neck=0.27)
        cap(b, hair, front=0.4, back=-0.4, lift=0.06, round_=0)
        eyes(b, apart=0.36, size=(0.24, 0.38), y=-0.06, every=3.7)
        brows(b, hair, tilt=-4, y=0.25, w=0.34, h=0.08)
        nose(b, w=0.2, h=0.16, y=-0.27)
        mouth(b, "smile", y=-0.46, w=0.48)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            # a scarf tied round a good deal of hair
            egg(0, y + 0.84, -0.1, 1.9, 1.3, 1.76, SUN)
            box(0, y + 0.58, 0, 1.76, 0.5, 1.58, DUSK_)
            for s in (1, -1):  # its knot
                triangle((s * 0.08, y + 1.3, 0.5), (s * 0.74, y + 1.72, 0.44), (s * 0.84, y + 1.2, 0.44), 0.18, DUSK_)
                with live(f"swing {s * 0.8} {y - 0.3:.2f} 0  0 0 1  12 1.7 {s}"):
                    cyl(s * 0.84, y - 0.5, 0.0, 0.22, 0.05, STEEL_, "u")
                ball(s * 0.78, y - 0.02, -0.3, 0.34, hair)
            ball(0, y + 1.3, 0.52, 0.19, DUSK_)
        with limb("UpperTorso"):  # the harmonica on its holder, ready
            box(0, 3.7, 0.94, 0.86, 0.19, 0.22, STEEL_)
            box(0, 3.8, 0.9, 0.78, 0.05, 0.12, DARK)
            for s in (1, -1):
                hose([(s * 0.46, 3.68, 0.92), (s * 0.66, 3.54, 0.66), (s * 0.5, 3.4, 0.3)], 0.035, STEEL_, False)
        trunk(b, DUSK_, chest=1.42, belt=1.04, deep=0.82, belt_paint=CREAM_)
        with limb("UpperTorso"):
            box(0, 3.42, 0.14, 1.12, 0.24, 0.78, CREAM_)
        skirt(b, 0.9, 2.24, 1.4, 0.58, SUN, n=6, hem=DUSK_, squash=0.92, other=SUN2, start=30)
        with limb("LowerTorso"):  # the sun on the water
            with place(0, 1.02, 1.24, (-32, 0, 0)):
                for k in range(3):
                    box(0, 0.16 * k, 0.1, 0.9 - 0.2 * k, 0.07, 0.04, CREAM_)
        for s in (1, -1):
            arm(b, s, b.skin, up=(0.46, 0.44), low=(0.42, 0.4))
            with limb(side(s) + "UpperArm"):
                egg(s * b.wide, b.shoulder + 0.02, 0, 0.74, 0.56, 0.74, DUSK_)
            with limb(side(s) + "LowerLeg"):
                box(s * b.hips, 0.6, 0, 0.4, 0.8, 0.4, b.skin)
            boot(b, s, WOOD, high=0.34, size=0.92, sole=DARK)
        m.rig = b.rig()
    return m


def amp():
    """What they sell: the amplifier from the end of the pier."""
    box(0, 0.94, 0, 2.3, 1.72, 0.96, WOOD)
    for s in (1, -1):
        box(s * 1.13, 0.94, 0, 0.1, 1.78, 1.02, WOOD2)
        for g in (0.34, -0.34):
            cyl(s * 0.94, 0.05, g, 0.12, 0.1, DARK)
    box(0, 1.8, 0, 2.36, 0.1, 1.02, WOOD2)
    box(0, 0.74, 0.5, 2.06, 1.1, 0.06, CREAM_)
    for k in range(9):  # striped like a deckchair
        box(-0.92 + 0.23 * k, 0.74, 0.54, 0.1, 1.1, 0.03, SUN if k % 2 == 0 else DUSK_)
    box(0, 1.54, 0.5, 2.06, 0.34, 0.07, DARK)
    for k in range(5):
        cyl(-0.72 + 0.3 * k, 1.54, 0.56, 0.09, 0.1, CREAM_, "f")
        box(-0.72 + 0.3 * k, 1.58, 0.62, 0.02, 0.08, 0.02, DARK)
    cyl(0.84, 1.54, 0.55, 0.07, 0.06, SUN, "f")
    hose([(-0.5, 1.86, 0), (-0.4, 2.04, 0), (0.4, 2.04, 0), (0.5, 1.86, 0)], 0.07, WOOD2)
    for u, v, r in ((1.0, 0.26, 0.13), (0.86, 0.16, 0.1), (1.08, 0.5, 0.09)):  # what grows on things down there
        cyl(u, v, 0.55, r, 0.14, CREAM_, "f")
        cyl(u, v, 0.58, r * 0.5, 0.14, DARK, "f")
    for u, h, n in ((-1.0, 0.3, 4), (-0.84, 0.27, 3), (-0.7, 0.22, 2)):  # and weed that held on
        for k in range(n):
            s = (-1) ** k
            egg(u + 0.03 * s, 0.24 + h * 0.78 * k, 0.6, 0.15, h, 0.07, SEA, (0, 0, 20 * s))


def display():
    plinth(WOOD, WOOD2, ROPE, "rare")
    for k in range(6):  # planks
        box(-1.05 + 0.42 * k, 0.86, 0, 0.38, 0.05, 2.3 if 0 < k < 5 else 1.4, ROPE if k % 2 else ROPE.dark(0.14))
    with place(-0.06, 0.88, 0.1, (0, -14, 0), 0.86):
        amp()
    # the sun, going down on the other side of it
    with place(0.1, 2.42, -0.72):
        for k, (r, tint) in enumerate(((1.4, DUSK_), (1.16, SUN2), (0.9, SUN))):
            cyl(0, 0, 0.05 * k, r, 0.1, tint, "f")
        for k in range(3):
            box(0, -0.5 - 0.3 * k, 0.18, 2.5 - 0.5 * k, 0.1, 0.06, WOOD2)
    for s, top in ((1, 1.9), (-1, 1.5)):  # bollards, rope, and a gull who thinks it is his
        cyl(s * 1.14, (0.84 + top) / 2, 0.34, 0.15, top - 0.84, WOOD2)
        cyl(s * 1.14, top, 0.34, 0.18, 0.09, CREAM_)
    with place(1.14, 1.36, 0.34, (90, 0, 0)):
        for k in range(2):
            ring(0, 0, 0.1 * k, 0.24, 0.05, ROPE, "f", 8)
    with place(1.14, 2.14, 0.34, (0, -30, 0)):
        with live("bob 0 0.03 0  1.9"):
            egg(0, 0, 0, 0.26, 0.26, 0.5, CREAM_, (-12, 0, 0))
            ball(0, 0.2, 0.2, 0.13, CREAM_)
            spike((0, 0.19, 0.3), (0, 0.16, 0.5), 0.08, 0.08, SUN)
            spike((0, 0.04, -0.12), (0, 0.06, -0.44), 0.26, 0.1, STEEL_, side=(0, 1, 0))


ITEM = ("SM_Amp_Rare_SaffronQuay", amp)
MEMBERS = (odell, otis, junie)
