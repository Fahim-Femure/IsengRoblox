"""Copper Howl: four friends from Brasston, a town that lived on its copper mill. At their last concert the power went out and
the crowd howled on until morning. They wear the night of it: a wolf, a long scarf in the wind, the horn that carries the
howl, and a cymbal like the moon."""
from people import *
from pieces import *
from stands import throne

COPPER, COPPER2, SHINE = Paint("#C8703A"), Paint("#8A4427"), Paint("#EFA565")
GOLD, HIDE, BARK = Paint("#F2A33A"), Paint("#D18A35"), Paint("#6F4429")
DARK, BONE = Paint("#2B2A2E"), Paint("#FAF6EF")
FUR, FUR2, FUR3 = Paint("#5D4E49"), Paint("#8E7A6C"), Paint("#3C3230")
HOWL, ROSE = Paint("#FFC66E", "n"), Paint("#FF6FB5", "n")


def rook():
    """Sings. The wolf's head is his hood, and its eyes are still awake."""
    b = Body(hip=2.02, hips=0.42, knee=1.04, waist=2.26, shoulder=3.62, wide=1.28, elbow=2.86, wrist=2.14, neck=3.96, head=(1.5, 1.5, 1.36), skin="tan")
    hair = Paint("#8A4B2C")
    with Model("Rook") as m:
        skull(b, back=False, ears=False)
        eyes(b, apart=0.34, size=(0.21, 0.3), y=-0.04, every=4.4)
        brows(b, hair.dark(0.2), tilt=14, y=0.24, w=0.4, h=0.12)
        nose(b, w=0.22, h=0.22, y=-0.24)
        mouth(b, "grin", y=-0.48, w=0.56)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):  # copper on his cheeks, and long hair in front of the shoulders
                for k in range(2):
                    box(s * 0.53, y - 0.2 - 0.14 * k, f + 0.0, 0.3, 0.07, 0.07, COPPER, (0, 0, s * 20))
                spike((s * 0.66, y + 0.2, 0.5), (s * 0.86, y - 1.75, 0.62), 0.5, 0.24, hair)
                spike((s * 0.84, y + 0.1, 0.2), (s * 1.14, y - 1.3, 0.34), 0.5, 0.3, hair.dark(0.16))
            # the wolf: its skull, its upper jaw over his forehead, ears, and the fur around his face
            egg(0, y + 0.74, -0.16, 1.96, 1.34, 1.86, FUR)
            box(0, y - 0.1, -0.74, 1.66, 1.5, 0.24, FUR)
            with place(0, y + 0.86, 0.42, (82, 0, 0)):
                taper(0, 0.46, 0, 0.96, (1.16, 0.6), (0.62, 0.36), FUR2)
            egg(0, y + 1.02, 1.34, 0.36, 0.26, 0.24, FUR3)
            box(0, y + 1.16, 0.84, 0.16, 0.1, 0.8, FUR3, (10, 0, 0))
            for s in (1, -1):
                spike((s * 0.24, y + 0.74, 1.14), (s * 0.24, y + 0.38, 1.18), 0.17, 0.14, BONE)
                with live("glow 2.6 0.35"):
                    egg(s * 0.45, y + 1.2, 0.56, 0.34, 0.17, 0.2, HOWL, (0, s * 24, s * 20))
                box(s * 0.46, y + 1.34, 0.46, 0.52, 0.13, 0.34, FUR3, (0, s * 20, s * 24))
                with place(s * 0.62, y + 1.24, -0.22, (-8, 0, -s * 15)):
                    triangle((-0.36, 0, 0), (0.36, 0, 0), (s * 0.1, 1.0, 0), 0.24, FUR)
                    triangle((-0.2, 0.06, 0.12), (0.2, 0.06, 0.12), (s * 0.06, 0.72, 0.12), 0.06, COPPER2)
                box(s * 0.86, y + 0.36, -0.14, 0.22, 0.9, 1.04, FUR)
                for k in range(3):
                    spike((s * 0.84, y + 0.52 - 0.36 * k, 0.34 - 0.06 * k), (s * (1.34 - 0.08 * k), y + 0.16 - 0.48 * k, 0.4 - 0.08 * k), 0.46, 0.18, FUR2 if k % 2 == 0 else FUR)
        # a suede jacket, open over his chest
        trunk(b, HIDE, chest=2.02, belt=1.32, deep=0.94, belt_paint=DARK)
        with limb("UpperTorso"):
            plate([(-0.4, 1.5), (0.4, 1.5), (0.16, 0.24), (-0.16, 0.24)], 0.06, b.skin, 0, b.waist, 0.47)
            with place(0, 3.16, 0.54):
                crescent(0.23, 0.13, GOLD, -220, 40, 6, 0.06)
            for s in (1, -1):
                with mirrored(s < 0):
                    plate([(0.36, 1.52), (0.84, 1.44), (0.62, 0.8), (0.18, 0.2)], 0.09, BARK, 0, b.waist, 0.49)
                box(s * 0.78, 3.62, 0.56, 0.36, 0.72, 0.14, FUR, (0, 0, s * 8))  # its paws hang over his shoulders
                for k in (-1, 1):
                    spike((s * 0.74 + 0.08 * k, 3.28, 0.58), (s * 0.73 + 0.1 * k, 3.04, 0.6), 0.14, 0.1, BONE)
            # the rest of it hangs down his back
            with live("swing 0 3.9 -0.6  1 0 0  4 3.4"):
                with place(0, 3.94, -0.62, (7, 0, 0)):
                    cloak(1.8, 2.6, 2.1, FUR, 5, 0.6, 0.14)
                    box(0, -1.05, -0.06, 0.5, 2.1, 0.1, FUR3)
                with live("swing 0 2.0 -0.9  0 0 1  12 1.9"):
                    egg(0, 1.42, -1.02, 0.44, 1.5, 0.42, FUR2, (16, 0, 0))
                    egg(0, 0.86, -1.18, 0.34, 0.6, 0.34, BONE, (16, 0, 0))
        with limb("LowerTorso"):
            cyl(0, b.waist - 0.08, 0.54, 0.3, 0.1, COPPER, "f")
            cyl(0.09, b.waist - 0.04, 0.58, 0.21, 0.06, DARK, "f")
        for s in (1, -1):
            arm(b, s, HIDE, up=(0.66, 0.62), low=(0.62, 0.7), cuff=BARK)
            x = s * (b.wide + 0.3)
            with limb(side(s) + "UpperArm"):  # its fringe
                for k in range(3):
                    triangle((x, 3.56 - 0.26 * k, -0.1), (x, 3.28 - 0.26 * k, -0.1), (x + s * 0.4, 3.16 - 0.26 * k, -0.12), 0.07, BARK)
            with limb(side(s) + "LowerArm"):
                for k in range(3):
                    triangle((x, 2.8 - 0.22 * k, -0.1), (x, 2.56 - 0.22 * k, -0.1), (x + s * 0.4, 2.42 - 0.22 * k, -0.12), 0.07, BARK)
            leg(b, s, BARK, up=(0.76, 0.6), low=(0.58, 1.08), hem=COPPER)
            boot(b, s, DARK, high=0.3, size=1.06, sole=COPPER2, lift=0.06)
        m.rig = b.rig()
    return m


def howl(trim=True):
    """Vela's guitar, the middle of its body at the origin: a fang on one side, a horn on the other, ears for a headstock.
    Not `trim`: as she wears it on her back."""
    if not trim:
        plate([(-0.5, 0.62), (-0.1, 0.56), (0.26, 0.5), (0.96, 0.7), (0.78, -0.2), (0.5, -0.66), (-0.3, -0.68), (-1.02, -0.3), (-0.52, 0.05)], 0.2, GOLD)
        box(0.02, 1.36, 0.02, 0.25, 1.9, 0.18, DARK)
        with place(0.02, 2.3, 0.0):
            plate([(-0.16, 0), (0.16, 0), (0.44, 1.02), (0.04, 0.5), (-0.32, 1.2)], 0.14, COPPER)
        for v in (0.3, -0.06):
            box(0.02, v, 0.12, 0.52, 0.17, 0.06, DARK)
        box(0.02, -0.36, 0.12, 0.5, 0.08, 0.08, SILVER)
        with live("glow 2.8 0.35"):
            for p, q in (((-0.52, 0.05), (-1.02, -0.3)), ((-1.02, -0.3), (-0.3, -0.68)), ((0.26, 0.5), (0.96, 0.7)), ((0.96, 0.7), (0.78, -0.2))):
                rod((*p, 0.1), (*q, 0.1), 0.05, HOWL)
        return
    line = [(-0.52, 0.6), (-0.24, 0.74), (-0.1, 0.52), (0.26, 0.48), (0.96, 0.7), (0.74, 0.28), (0.8, -0.24), (0.62, -0.58), (0.16, -0.74), (-0.34, -0.66), (-1.02, -0.3), (-0.52, 0.02)]
    plate(line, 0.16, GOLD, f=0.08)
    plate([(p[0] * 1.03, p[1] * 1.03) for p in line], 0.16, BARK, f=-0.08)
    box(0.02, 1.4, 0.06, 0.25, 1.9, 0.18, BARK)
    box(0.02, 1.34, 0.17, 0.21, 2.0, 0.05, DARK)
    with place(0.02, 2.32, 0.05):
        plate([(-0.15, 0), (0.15, 0), (0.24, 0.34), (0.44, 1.02), (0.04, 0.56), (-0.32, 1.2), (-0.26, 0.36)], 0.13, COPPER)
    for v in (0.34, 0.0):
        box(0.02, v, 0.19, 0.52, 0.17, 0.06, DARK)
        box(0.02, v, 0.225, 0.44, 0.04, 0.02, SILVER)
    for v in (-0.26, -0.36):
        box(0.02, v, 0.2, 0.5, 0.06, 0.08, SILVER)
    for k in range(7):
        box(0.02, 0.62 + 0.24 * k, 0.2, 0.21, 0.018, 0.02, SILVER)
    for u in (-0.05, 0.02, 0.09):
        box(u, 1.0, 0.215, 0.012, 2.66, 0.012, BONE)
    for s in (1, -1):
        for k in range(3):
            cyl(0.02 + s * 0.17, 2.5 + 0.15 * k, 0.14, 0.035, 0.08, SILVER, "f")
    for u, v in ((0.42, -0.34), (0.58, -0.16), (0.3, -0.52)):
        cyl(u, v, 0.2, 0.07, 0.08, BONE, "f")
    cyl(-0.36, -0.22, 0.17, 0.15, 0.03, DARK, "f")  # the moon it howls at, and how it sounds
    with place(-0.36, -0.22, 0.19):
        crescent(0.13, 0.08, HOWL, -220, 40, 5, 0.02)
        arcs((0.24, 0.34, 0.44), ROSE, 226, 300, 3, 0.022, 1.6)
    with live("glow 3.2 0.3"):
        for p, q in zip(line, line[1:] + line[:1]):
            rod((*p, 0.08), (*q, 0.08), 0.045, HOWL)
            ball(*p, 0.08, 0.045, HOWL)


def vela():
    """Plays the guitar. One eye on the road, a scarf as long as the way home, and the howl on her back."""
    b = Body(hip=2.3, hips=0.36, knee=1.2, waist=2.54, shoulder=3.78, wide=1.0, elbow=3.06, wrist=2.36, neck=4.06, head=(1.42, 1.46, 1.32), skin="fair")
    hair = Paint("#E8E1D6")
    with Model("Vela") as m:
        skull(b, back=False)
        cap(b, hair, front=0.38, back=-0.42, lift=0.12, round_=0.4)
        eyes(b, apart=0.34, size=(0.22, 0.34), y=-0.04, every=5.3)
        brows(b, hair.dark(0.4), tilt=12, y=0.24, w=0.34, h=0.08)
        nose(b, w=0.17, h=0.16, y=-0.27)
        mouth(b, "side", y=-0.48, w=0.44, tint=Paint("#7C2F35"))
        y, f = b.face_y, b.face_f
        with limb("Head"):
            # a patch of copper with the moon on it
            cyl(-0.34, y - 0.02, f + 0.03, 0.27, 0.1, COPPER, "f")
            with place(-0.34, y - 0.02, f + 0.1):
                crescent(0.17, 0.11, GOLD, -220, 40, 5, 0.03)
            bar((-0.72, y + 0.3, f - 0.06), (-0.08, y + 0.02, f + 0.02), 0.06, 0.06, DARK, up=(0, 0, 1))
            bar((-0.34, y + 0.1, f + 0.02), (0.72, y + 0.52, f - 0.04), 0.06, 0.06, DARK, up=(0, 0, 1))
            box(0.34, y + 0.15, f + 0.02, 0.34, 0.07, 0.1, COPPER, (0, 0, -8))
            # hair to one side, in long points
            triangle((-0.5, y + 0.84, f - 0.06), (0.78, y + 0.66, f - 0.02), (0.84, y - 0.42, f - 0.06), 0.18, hair)
            triangle((-0.78, y + 0.76, f - 0.1), (-0.1, y + 0.86, f - 0.02), (-0.86, y + 0.1, f - 0.1), 0.18, hair)
            # and tied up like the tail of a wolf
            cyl(0.1, y + 0.98, -0.5, 0.27, 0.24, COPPER, "y", (-30, 0, -24))
            with live(f"swing 0.1 {y + 0.98:.2f} -0.5  0 0.3 1  7 2.7"):
                egg(0.52, y + 1.16, -0.6, 0.86, 0.66, 0.6, hair, (0, 0, 14))
                spike((0.4, y + 1.1, -0.6), (2.3, y + 1.36, -0.84), 0.66, 0.44, hair)
                spike((0.6, y + 1.06, -0.62), (2.5, y + 0.5, -0.9), 0.74, 0.5, hair.dark(0.07))
                spike((0.6, y + 0.94, -0.6), (1.9, y - 0.36, -0.8), 0.6, 0.38, hair)
                spike((1.98, y + 0.69, -0.84), (2.52, y + 0.49, -0.91), 0.26, 0.52, FUR3)
        trunk(b, DARK, chest=1.6, belt=1.14, deep=0.88)
        with limb("UpperTorso"):
            # the scarf: twice around her neck, and off in the wind
            soft(0, 4.06, 0.04, 1.46, 0.36, 1.26, 0.5, GOLD)
            soft(0, 3.82, 0.06, 1.74, 0.3, 1.44, 0.56, GOLD.dark(0.14))
            with place(-0.62, 3.9, -0.4, (0, 0, 0)):
                with live("swing 0 0 0  0 0.25 1  7 2.2"):
                    box(-0.46, 0.0, 0, 1.0, 0.5, 0.12, GOLD, (0, 0, -6))
                    with place(-0.94, 0.06, 0):
                        with live("swing 0 0 0  0 0.25 1  12 2.2 -0.9"):
                            box(-0.46, 0.06, 0, 1.0, 0.52, 0.11, GOLD.dark(0.1), (0, 0, -9))
                            with place(-0.92, 0.14, 0):
                                with live("swing 0 0 0  0 0.25 1  15 2.2 -1.8"):
                                    box(-0.4, 0.08, 0, 0.86, 0.5, 0.1, GOLD, (0, 0, -12))
                                    box(-0.52, 0.11, 0, 0.14, 0.52, 0.12, DARK, (0, 0, -12))
                                    for k in range(3):
                                        triangle((-0.8, -0.02 + 0.17 * k, 0), (-0.78, 0.15 + 0.17 * k, 0), (-1.18, 0.14 + 0.17 * k, 0), 0.08, GOLD)
            # the coat: lapels, buttons, and the belt that holds the guitar
            for s in (1, -1):
                with mirrored(s < 0):
                    plate([(0.1, 1.14), (0.7, 1.1), (0.42, 0.5), (0.06, 0.1)], 0.1, GRAPHITE, 0, b.waist, 0.46)
            for k in range(3):
                cyl(0.2, 3.34 - 0.28 * k, 0.46, 0.055, 0.06, GOLD, "f")
            bar((0.76, 3.72, 0.47), (-0.5, 2.6, 0.52), 0.17, 0.06, BARK)
            with place(-0.1, 2.9, -0.72, (0, 180, 33)):
                howl(False)
        with limb("LowerTorso"):
            for a, w, long in ((48, 0.62, 1.86), (98, 0.74, 1.94), (262, 0.74, 1.94), (312, 0.62, 1.86)):
                with place(0, 2.5, 0, (0, a, 0)):
                    taper(0, -long / 2, 0.62, long, (w + 0.34, 0.1), (w, 0.1), DARK, (-9, 0, 0))
                    if a in (48, 312):
                        taper(0, -long / 2, 0.55, long - 0.04, (w + 0.28, 0.05), (w - 0.04, 0.05), GOLD, (-9, 0, 0))
            for k, a in enumerate((150, 210)):  # its tails
                with live(f"swing 0 2.5 -0.5  1 0 0  6 2.4 {1.1 * k}"):
                    with place(0, 2.5, 0, (0, a, 0)):
                        taper(0, -1.0, 0.58, 2.0, (1.0, 0.1), (0.66, 0.1), DARK, (-12, 0, 0))
            box(0, b.waist - 0.08, 0.5, 0.34, 0.28, 0.06, COPPER)
        for s in (1, -1):
            arm(b, s, DARK, hand=BARK, up=(0.56, 0.52), low=(0.5, 0.6), cuff=GOLD)
            leg(b, s, BARK, up=(0.62, 0.5), low=(0.5, 0.52))
            x = s * b.hips
            with limb(side(s) + "LowerLeg"):
                box(x, 0.86, 0, 0.6, 0.72, 0.62, DARK)
                box(x, 1.2, 0, 0.66, 0.1, 0.68, COPPER)
            boot(b, s, DARK, high=0.52, size=0.94, sole=COPPER2, lift=0.05)
        m.rig = b.rig()
    return m


def dune():
    """Plays the bass. The horn from the mill's roof, which called the shifts, now carries the howl."""
    b = Body(hip=1.88, hips=0.5, knee=0.98, waist=2.14, shoulder=3.52, wide=1.52, elbow=2.74, wrist=1.96, neck=3.84, head=(1.52, 1.42, 1.4), skin="deep")
    beard = Paint("#2A2022")
    with Model("Dune") as m:
        skull(b, back=True, bald=True)
        eyes(b, apart=0.35, size=(0.2, 0.28), y=0.02, lid=0.5, every=6.3)
        brows(b, beard, tilt=6, y=0.3, w=0.46, h=0.13)
        nose(b, w=0.32, h=0.26, d=0.32, y=-0.18)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            cyl(0, y + 0.82, -0.2, 0.2, 0.3, beard)
            ball(0, y + 1.08, -0.2, 0.3, beard)
            cyl(0, y + 0.74, -0.2, 0.26, 0.1, COPPER)
            for s in (1, -1):  # a beard, plaited and held by copper
                spike((s * 0.02, y - 0.3, f + 0.06), (s * 0.62, y - 0.34, f - 0.02), 0.2, 0.16, beard)
                box(s * 0.7, y - 0.3, 0.16, 0.2, 0.62, 0.72, beard)
                cyl(s * 0.84, y - 0.34, 0, 0.15, 0.08, GOLD, "u")
            plate([(-0.72, 0.0), (0.72, 0.0), (0.6, -0.48), (0.2, -0.78), (-0.2, -0.78), (-0.6, -0.48)], 0.36, beard, 0, y - 0.38, f - 0.14)
            for k, v in enumerate((-1.28, -1.62, -1.92)):
                egg(0, y + v, f - 0.04 + 0.03 * k, 0.42 - 0.05 * k, 0.36, 0.3, beard)
            cyl(0, y - 1.46, f, 0.22, 0.12, COPPER)
            cyl(0, y - 2.1, f + 0.04, 0.16, 0.14, COPPER)
        trunk(b, b.skin, chest=2.36, belt=1.66, deep=1.06, belt_paint=DARK)
        with limb("UpperTorso"):
            for s in (1, -1):  # a waistcoat, riveted
                box(s * 0.9, 2.94, 0.0, 0.6, 1.5, 1.2, BARK, (0, 0, s * -7))
                with mirrored(s < 0):
                    plate([(0.52, 1.5), (0.98, 1.5), (0.78, 0.0), (0.34, 0.16)], 0.1, BARK.dark(0.2), 0, 2.2, 0.62)
                rivets([(s * 0.84, 3.3, 0.66), (s * 0.72, 2.6, 0.66)], 0.07, COPPER)
            box(0, 2.94, -0.56, 1.7, 1.5, 0.14, BARK)
            ring(0, 3.78, 0.1, 0.66, 0.1, COPPER, "y", 8, (14, 0, 0))
            # the horn: a pipe up his back and its bell over his shoulder
            hose([(-0.9, 2.5, -0.8), (-0.3, 2.3, -1.04), (0.5, 2.7, -1.14), (1.0, 3.7, -1.2), (1.3, 4.8, -1.26), (1.56, 5.64, -1.08)], [0.2, 0.2, 0.2, 0.22, 0.25, 0.3], COPPER)
            for p, r in (((-0.9, 2.5, -0.8), 0.27), ((1.0, 3.7, -1.2), 0.29), ((1.3, 4.8, -1.26), 0.33)):
                ball(*p, r, SHINE)
            for k in range(3):
                cyl(-0.12 + 0.3 * k, 2.86, -1.14, 0.11, 0.46, GOLD)
            with place(1.62, 5.84, -0.5, (-6, 10, 0)):
                for r, g, h in ((0.4, -0.5, 0.34), (0.56, -0.26, 0.22), (0.78, -0.1, 0.16)):
                    cyl(0, 0, g, r, h, COPPER, "f")
                cyl(0, 0, 0.02, 1.08, 0.12, COPPER, "f")
                cyl(0, 0, 0.06, 0.96, 0.1, SHINE, "f")
                cyl(0, 0, 0.08, 0.84, 0.1, COPPER2, "f")
                cyl(0, 0, 0.1, 0.7, 0.1, DARK, "f")
                with live("glow 2.6 0.3"):  # the moon at the bottom of it, and the howl that comes out
                    crescent(0.52, 0.27, HOWL, -220, 40, 7, 0.06, f=0.17)
                arcs((1.32, 1.58, 1.84), ROSE, 8, 74, 3, 0.055, 1.8)
        with limb("LowerTorso"):
            box(0, b.waist - 0.1, 0, 1.78, 0.5, 1.18, DARK)
            cyl(0, b.waist - 0.1, 0.62, 0.42, 0.12, COPPER, "f")
            cyl(0, b.waist - 0.1, 0.67, 0.35, 0.06, DARK, "f")
            with place(0, b.waist - 0.1, 0.72):
                crescent(0.29, 0.17, GOLD, -220, 40, 7, 0.05)
        for s in (1, -1):
            arm(b, s, b.skin, up=(0.88, 0.78), low=(0.72, 0.64), glove=1.18)
            x = s * b.wide
            with limb(side(s) + "LowerArm"):
                box(x, 2.34, 0, 0.82, 0.5, 0.84, COPPER)
                box(x, 2.6, 0, 0.92, 0.1, 0.94, COPPER2)
                box(x, 2.1, 0, 0.82, 0.1, 0.84, COPPER2)
            leg(b, s, GRAPHITE, up=(0.9, 0.8), low=(0.78, 0.86))
            boot(b, s, BARK, high=0.5, size=1.2, toe=COPPER)
        m.rig = b.rig()
    return m


def cymbal(r, tint=GOLD):
    """Lying flat, its cup up."""
    cyl(0, 0, 0, r, 0.05, tint)
    cyl(0, 0.03, 0, r * 0.74, 0.05, tint.dark(0.12))
    cyl(0, 0.06, 0, r * 0.5, 0.05, tint.light(0.1))
    egg(0, 0.08, 0, r * 0.5, r * 0.34, r * 0.5, tint.dark(0.06))


def brann():
    """Plays the drums. Nobody has seen the cymbal come to rest."""
    b = Body(hip=1.6, hips=0.42, knee=0.9, waist=1.84, shoulder=3.02, wide=1.18, elbow=2.4, wrist=1.74, neck=3.26, head=(1.62, 1.46, 1.42), skin="olive")
    hair = Paint("#BE4F2A")
    with Model("Brann") as m:
        skull(b, back=False)
        cap(b, hair, front=0.4, back=-0.5, lift=0.06, round_=0)
        eyes(b, apart=0.37, size=(0.25, 0.38), y=-0.06, every=2.9)
        brows(b, hair.dark(0.3), tilt=-8, y=0.24, w=0.36, h=0.1, lift=0.05)
        nose(b, w=0.22, h=0.18, y=-0.28)
        mouth(b, "grin", y=-0.5, w=0.62)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                for k in range(2):
                    ball(s * (0.5 + 0.14 * k), y - 0.24 - 0.05 * k, f - 0.02, 0.036, b.skin.dark(0.4))
                # hair that stands off on both sides, as if something had just been hit
                for a, long, g in ((66, 1.3, 0.1), (88, 1.5, -0.1), (110, 1.44, 0.04), (132, 1.24, -0.14), (100, 1.3, -0.5)):
                    c, n = math.cos(math.radians(a)), math.sin(math.radians(a))
                    spike((s * 0.56 * n, y + 0.2 + 0.4 * c, g), (s * (0.5 + long) * n, y + 0.2 + (0.5 + long) * c, g - 0.16), 0.6, 0.3, hair if int(a) % 4 else hair.dark(0.16))
            box(0, y + 0.42, 0.0, 1.8, 0.28, 1.62, GOLD)
            box(0, y + 0.42, f + 0.13, 0.5, 0.34, 0.06, COPPER)
            with place(-0.9, y + 0.4, -0.4):  # the ends of his headband
                for k in range(2):
                    with live(f"swing 0 0 0  0 0 1  13 1.7 {1.3 * k}"):
                        bar((0, 0, 0), (-0.74, -0.5 - 0.4 * k, -0.24), 0.26, 0.06, GOLD, up=(0, 0, 1))
                        bar((-0.72, -0.48 - 0.4 * k, -0.24), (-1.06, -1.16 - 0.4 * k, -0.24), 0.26, 0.06, GOLD.dark(0.12), up=(0, 0, 1))
            with live(f"swing 0 {y + 0.98:.2f} 0  1 0 0.5  5 1.25"):
                with place(0, y + 1.0, 0, (-7, 0, 8)):
                    cymbal(1.72)
                    cyl(0, 0.42, 0, 0.07, 0.34, SILVER)
                    box(0, 0.58, 0, 0.3, 0.1, 0.07, DARK)
        trunk(b, BONE, chest=1.72, belt=1.34, deep=0.96, belt_paint=DARK)
        with limb("UpperTorso"):
            for k in range(3):
                v = 2.08 + 0.36 * k
                w = 1.34 + 0.38 * (v - b.waist) / (b.shoulder + 0.22 - b.waist)
                box(0, v, 0, w + 0.03, 0.17, 0.99, DARK)
            for s in (1, -1):
                bar((s * 0.52, 3.24, 0.5), (s * 0.5, 1.86, 0.53), 0.16, 0.06, BARK)
        for s in (1, -1):
            arm(b, s, b.skin, up=(0.56, 0.52), low=(0.5, 0.52), cuff=COPPER)
            x = s * b.wide
            with limb(side(s) + "UpperArm"):
                with place(s * (b.wide + 0.14), b.shoulder + 0.28, 0, (0, 0, -s * 24)):
                    cymbal(0.72, COPPER)
            leg(b, s, BARK, up=(0.86, 0.84), low=(0.5, 0.54))
            with limb(side(s) + "LowerLeg"):
                box(x / b.wide * b.hips, 0.88, 0, 0.84, 0.2, 0.9, COPPER2)
                box(x / b.wide * b.hips, 0.62, 0, 0.56, 0.14, 0.62, BONE)
            boot(b, s, COPPER2, high=0.5, size=1.12, toe=COPPER, sole=DARK)
        sticks(b, OAK, HOWL, 1.0)
        m.rig = b.rig()
    return m


def guitar():
    """What they sell, on its stand."""
    with place(0, 0.98, 0.0, (-7, 0, 0)):
        howl()
    for s in (1, -1):
        rod((s * 0.5, 0.05, 0.3), (0, 1.5, -0.34), 0.05, DARK)
        rod((s * 0.34, 0.26, 0.12), (s * 0.34, 0.26, 0.42), 0.045, DARK)
    rod((0, 0.05, -0.8), (0, 1.5, -0.34), 0.05, DARK)


def display():
    throne(DARK, COPPER2, Paint("#4A3328"), COPPER, HOWL)
    # the moon over the mill
    with live("swing 0 3.0 -0.6  0 0 1  3 6"):
        with place(-0.1, 2.96, -0.62):
            moon(1.78, 0.78, HOWL, -232, 28, 9, 0.14)
            ring(0, 0, -0.04, 1.82, 0.05, COPPER, "f", 12, arc=(90 - 232, 90 + 28))
    for u, f, r, top in ((0.84, -0.66, 0.2, 2.5), (0.42, -0.84, 0.17, 1.9), (-0.86, -0.6, 0.17, 1.7)):  # its chimneys
        cyl(u, (1.0 + top) / 2, f, r, top - 1.0, COPPER)
        cyl(u, top, f, r + 0.06, 0.16, COPPER2)
        cyl(u, 1.3, f, r + 0.05, 0.08, SHINE)
        with live("smoke 6"):
            cyl(u, top + 0.1, f, r - 0.04, 0.04, DARK)
    with place(0.04, 1.94, 0.2, (-8, -8, -16), 0.8):
        howl()
    with place(-0.9, 1.72, 0.3, (0, 10, 0)):
        arcs((0.3, 0.5, 0.7), ROSE, 236, 304, 4, 0.04, 1.6)
    with live("spark 5 FFC66E"):
        cyl(0, 1.04, 0, 0.9, 0.03, DARK)


ITEM = ("SM_Guitar_Legend_CopperHowl", guitar)
MEMBERS = (rook, vela, dune, brann)
