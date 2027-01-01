"""Neon Abacus: three people who met in a shop for used calculators and built their first synthesizer out of broken abacuses.
They count the beat with beads, and it shows: on her head, on his shoulders, and on the machine the smallest one wears."""
from people import *
from pieces import *
from stands import throne

SEA, SEA2, INKY = Paint("#2E8C86"), Paint("#1E615E"), Paint("#2B2A2E")
PAPER, RED, STEEL = Paint("#FAF6EF"), Paint("#DE5A3E"), Paint("#A9A7B2")
AQUA, ROSE = Paint("#4FE3E0", "n"), Paint("#FF6FB5", "n")


def wave(n, R, size, paint, high=0.22, beat=1.8, squash=1.0, turns=2, arc=(0, 360)):
    """A sine that runs round the origin: bars that go up and down one after the other."""
    for i in range(n):
        a = math.radians(arc[0] + (arc[1] - arc[0]) * (i + 0.5) / n)
        with live(f"bob 0 {high} 0  {beat} {math.tau * turns * i / n:.2f}"):
            box(R * math.sin(a), 0, R * math.cos(a) * squash, size[0], size[1], size[2], paint, (0, math.degrees(a), 0))


def lume():
    """Sings. Her hair is a rod of an abacus: one bead up, one bead down."""
    b = Body(hip=2.16, hips=0.36, knee=1.1, waist=2.4, shoulder=3.56, wide=1.02, elbow=2.84, wrist=2.18, neck=3.86, head=(1.46, 1.48, 1.34), skin="tan")
    hair = Paint("#26242C")
    with Model("Lume") as m:
        skull(b, neck=0.27)
        cap(b, hair, front=0.4, back=-0.34, lift=0.1, round_=0)
        nose(b, w=0.18, h=0.15, y=-0.28)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                egg(s * 0.08, y - 0.5, f + 0.0, 0.2, 0.13, 0.1, RED, (0, 0, s * -14))
                triangle((s * 0.62, y + 0.5, f - 0.06), (s * 0.84, y + 0.5, 0.1), (s * 0.8, y - 0.62, 0.34), 0.14, hair)  # cut to points
                cyl(s * 0.84, y - 0.02, 0.0, 0.2, 0.1, RED, "u")
            egg(0, y - 0.55, f, 0.25, 0.1, 0.1, RED)
            # the visor, and what runs across it instead of eyes
            box(0, y + 0.06, f + 0.06, 1.5, 0.44, 0.16, INKY)
            for s in (1, -1):
                box(s * 0.76, y + 0.06, 0.24, 0.1, 0.36, 1.0, INKY)
            box(0, y + 0.3, f + 0.06, 1.52, 0.05, 0.18, STEEL)
            for i in range(9):
                with live(f"bob 0 0.11 0  1.5 {0.72 * i:.2f}"):
                    box(-0.6 + 0.15 * i, y + 0.06, f + 0.15, 0.1, 0.1, 0.03, AQUA)
            # the rod with its beads
            rod((0, y + 0.7, -0.06), (0, y + 2.72, -0.06), 0.07, STEEL)
            cyl(0, y + 0.84, -0.06, 0.66, 0.12, STEEL)
            for k, (r, h, paint) in enumerate(((0.96, 0.48, RED), (0.82, 0.42, ROSE), (0.7, 0.4, RED), (0.56, 0.34, ROSE), (0.42, 0.3, RED))):
                v = y + 1.16 + (0.0, 0.43, 0.83, 1.19, 1.5)[k]
                with live(f"bob 0 0.07 0  2.0 {1.25 * k:.2f}"):
                    egg(0, v, -0.06, 2 * r, h, 2 * r, paint)
            ball(0, y + 2.84, -0.06, 0.14, STEEL)
        # a suit without a seam, a collar that stands up
        trunk(b, SEA, chest=1.56, belt=1.06, deep=0.84, belt_paint=INKY)
        with limb("UpperTorso"):
            cyl(0, 3.86, 0, 0.44, 0.34, SEA2)
            box(0, 3.1, 0.43, 0.08, 1.3, 0.04, STEEL)
            for s in (1, -1):
                with mirrored(s < 0):
                    plate([(0.16, 1.34), (0.74, 1.34), (0.94, 1.16), (0.3, 0.66)], 0.08, PAPER, 0, b.waist, 0.43)
            for k in range(4):
                cyl(0.3, 3.0 - 0.17 * k, 0.43, 0.055, 0.06, RED if k % 2 else PAPER, "f")
        with limb("LowerTorso"):
            with place(0, 2.46, 0):
                wave(18, 1.5, (0.3, 0.3, 0.07), AQUA, 0.24, 1.8, 0.9, 3)

        for s in (1, -1):
            arm(b, s, SEA, hand=INKY, up=(0.54, 0.48), low=(0.44, 0.48), cuff=RED, upper=SEA)
            with limb(side(s) + "LowerArm"):
                box(s * b.wide, 2.46, 0, 0.5, 0.06, 0.54, PAPER)
            leg(b, s, SEA, up=(0.66, 0.52), low=(0.52, 0.54))
            x = s * b.hips
            with limb(side(s) + "LowerLeg"):
                box(x, 0.84, 0, 0.62, 0.6, 0.62, INKY)
                box(x, 1.1, 0, 0.66, 0.07, 0.66, AQUA)
            boot(b, s, INKY, high=0.56, size=0.96, sole=RED, lift=0.12)
        m.rig = b.rig()
    return m


SEGMENTS = {"a": (0, 1, 0), "b": (0.5, 0.5, 1), "c": (0.5, -0.5, 1), "d": (0, -1, 0), "e": (-0.5, -0.5, 1), "f": (-0.5, 0.5, 1), "g": (0, 0, 0)}


def digit(u, y, f, w, h, paint, seed=0):
    """A seven segment number that never stops counting."""
    for k, (x, v, up) in enumerate(SEGMENTS.values()):
        with live(f"window {1.3 + 0.37 * ((k * 3 + seed) % 5):.2f} {0.55 + 0.06 * (k % 4):.2f} {((k * 0.31 + seed * 0.17) % 1):.2f}"):
            box(u + x * w, y + v * h / 2, f, 0.05 if up else w * 0.8, h * 0.42 if up else 0.05, 0.03, paint)


def kip():
    """Plays the synthesizer. He carries the first two abacuses on his shoulders."""
    b = Body(hip=2.22, hips=0.4, knee=1.12, waist=2.44, shoulder=3.66, wide=1.28, elbow=2.9, wrist=2.2, neck=3.98, head=(1.46, 1.5, 1.34), skin="fair")
    hair = Paint("#26242C")
    with Model("Kip") as m:
        skull(b, neck=0)
        cap(b, hair, front=0.4, back=-0.5, lift=0.12, round_=0.3)
        eyes(b, apart=0.34, size=(0.21, 0.32), y=-0.05, every=4.6)
        brows(b, hair, tilt=6, y=0.24, w=0.36, h=0.09)
        nose(b, w=0.18, h=0.18, y=-0.27)
        mouth(b, "flat", y=-0.5, w=0.36)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            # all his hair goes to one side
            triangle((-0.84, y + 0.86, f - 0.08), (0.8, y + 0.94, f - 0.02), (0.96, y - 0.34, f + 0.02), 0.2, hair)
            triangle((-0.76, y + 0.9, 0.1), (0.9, y + 0.98, 0.06), (1.3, y + 0.34, 0.2), 0.7, hair)
            triangle((0.3, y + 0.95, f + 0.06), (0.62, y + 0.9, f + 0.06), (0.94, y - 0.2, f + 0.1), 0.08, AQUA)
            box(-0.77, y - 0.1, 0.1, 0.1, 0.5, 0.3, hair)
        trunk(b, PAPER, chest=2.06, belt=1.22, deep=0.92, belt_paint=INKY)
        with limb("UpperTorso"):
            plate([(-0.3, 1.42), (0.3, 1.42), (0.12, 0.66), (-0.12, 0.66)], 0.06, INKY, 0, b.waist, 0.47)
            plate([(-0.08, 1.4), (0.08, 1.4), (0.11, 0.72), (0, 0.58), (-0.11, 0.72)], 0.05, RED, 0, b.waist, 0.51)
            for s in (1, -1):
                with mirrored(s < 0):
                    plate([(0.3, 1.46), (0.78, 1.42), (0.56, 0.9), (0.14, 0.56)], 0.08, Paint("#E4DED2"), 0, b.waist, 0.49)
                # a frame on each shoulder, its beads on the move
                with place(s * 1.34, 4.42, -0.02):
                    for v in (-0.42, 0.56):
                        box(0, v, 0, 1.38, 0.13, 0.36, SEA)
                    for u in (-0.64, 0.64):
                        box(u, 0.07, 0, 0.13, 1.1, 0.4, SEA)
                    for r, v in enumerate((-0.18, 0.08, 0.34)):
                        rod((-0.6, v, 0), (0.6, v, 0), 0.03, STEEL)
                        for k in range(3):
                            with live(f"bob 0.13 0 0  {1.5 + 0.5 * r:.1f} {1.3 * r + 0.25 * k + (0 if s > 0 else 2):.2f}"):
                                egg(-0.26 + 0.26 * k, v, 0, 0.22, 0.26, 0.34, (ROSE, RED, PAPER)[(k + r) % 3])
            box(0, 2.8, 0.52, 0.92, 0.5, 0.1, INKY)  # how far they have counted
            for k in range(2):
                digit(-0.2 + 0.4 * k, 2.8, 0.58, 0.22, 0.34, AQUA, k + 1)
        with limb("LowerTorso"):
            box(0, b.waist - 0.08, 0.5, 0.3, 0.24, 0.06, STEEL)
        for s in (1, -1):
            arm(b, s, PAPER, hand=INKY, up=(0.62, 0.54), low=(0.5, 0.56), cuff=RED)
            leg(b, s, INKY, up=(0.78, 0.72), low=(0.7, 0.76))
            x = s * b.hips
            with limb(side(s) + "LowerLeg"):
                box(x + s * 0.37, 0.72, 0, 0.04, 0.8, 0.12, RED)
            boot(b, s, PAPER, high=0.34, size=1.04, sole=RED)
        m.rig = b.rig()
    return m


def pell():
    """Plays the drum machine, which is most of him. It prints what he has played."""
    b = Body(hip=1.5, hips=0.42, knee=0.84, waist=1.74, shoulder=2.88, wide=1.16, elbow=2.28, wrist=1.66, neck=3.12, head=(1.64, 1.48, 1.44), skin="deep")
    hair = Paint("#221F27")
    with Model("Pell") as m:
        skull(b, neck=0)
        cap(b, hair, front=0.44, back=-0.34, lift=0.06, round_=0)
        eyes(b, apart=0.38, size=(0.26, 0.4), y=-0.06, every=3.0)
        brows(b, hair, tilt=-6, y=0.26, w=0.36, h=0.1)
        nose(b, w=0.2, h=0.15, y=-0.3)
        mouth(b, "grin", y=-0.5, w=0.52)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            # hair in steps, like a picture with few pixels
            for (u, w, v, h, tint) in ((0, 1.72, 0.92, 0.3, hair), (0.14, 1.44, 1.2, 0.3, hair), (0.28, 1.14, 1.48, 0.3, hair), (0.42, 0.84, 1.76, 0.28, SEA), (0.56, 0.54, 2.02, 0.26, AQUA)):
                box(u, y + v, -0.04, w, h, 1.4 - 0.14 * (1.72 - w) * 2, tint)
            # headphones as large as his ideas
            for s in (1, -1):
                cyl(s * 1.0, y - 0.08, 0, 0.66, 0.36, INKY, "u")
                cyl(s * 1.16, y - 0.08, 0, 0.6, 0.12, RED, "u")
                with live(f"window 1.0 0.5 {0 if s > 0 else 0.5}"):
                    cyl(s * 1.2, y - 0.08, 0, 0.44, 0.1, ROSE, "u")
                cyl(s * 1.23, y - 0.08, 0, 0.34, 0.1, INKY, "u")
                cyl(s * 1.25, y - 0.08, 0, 0.14, 0.1, PAPER, "u")
                box(s * 1.02, y + 0.68, 0, 0.16, 0.62, 0.34, STEEL, (0, 0, s * 10))
            hose([(-0.96, y + 0.94, 0), (-0.72, y + 1.2, 0)], 0.1, INKY, False)
        trunk(b, SEA, chest=1.62, belt=1.34, deep=0.96, belt_paint=SEA2)
        with limb("UpperTorso"):
            # the machine: sixteen steps, one after the other
            box(0, 2.52, 0.62, 1.62, 1.2, 0.3, INKY)
            box(0, 2.52, 0.6, 1.7, 1.28, 0.22, RED)
            box(-0.36, 2.9, 0.78, 0.74, 0.26, 0.04, SEA2)
            for i in range(5):
                with live(f"bob 0 0.05 0  1.2 {1.1 * i:.1f}"):
                    box(-0.64 + 0.14 * i, 2.9, 0.81, 0.08, 0.08, 0.02, AQUA)
            for k in range(2):
                cyl(0.3 + 0.3 * k, 2.9, 0.8, 0.11, 0.1, PAPER, "f")
            for r in range(3):
                for c in range(4):
                    i = r * 4 + c
                    box(-0.57 + 0.38 * c, 2.6 - 0.27 * r, 0.78, 0.3, 0.2, 0.05, GRAPHITE)
                    with live(f"window 2.4 0.17 {1 - i / 12:.3f}"):
                        box(-0.57 + 0.38 * c, 2.6 - 0.27 * r, 0.8, 0.3, 0.2, 0.06, ROSE if c == 0 else AQUA)
            for s in (1, -1):
                bar((s * 0.66, 3.1, 0.52), (s * 0.5, 3.18, -0.3), 0.2, 0.08, INKY)
            # its paper, still coming out
            with place(0.5, 1.96, 0.8):
                box(0, -0.2, 0, 0.46, 0.46, 0.03, PAPER, (-8, 0, 0))
                with place(0, -0.42, 0.04):
                    with live("swing 0 0 0  1 0 0.3  9 2.3"):
                        box(0.02, -0.28, 0.06, 0.46, 0.6, 0.03, PAPER, (-16, 0, 4))
                        for k in range(3):
                            box(0.0, -0.14 - 0.14 * k, 0.07 + 0.04 * k, 0.3, 0.035, 0.03, SLATE, (-16, 0, 4))
                        with place(0.04, -0.56, 0.14):
                            with live("swing 0 0 0  1 0 0.3  16 2.3 -0.9"):
                                box(0.06, -0.26, 0.12, 0.46, 0.58, 0.03, PAPER, (-30, 0, 10))
        for s in (1, -1):
            arm(b, s, SEA, up=(0.6, 0.58), low=(0.56, 0.64), cuff=PAPER)
            leg(b, s, INKY, up=(0.84, 0.82), low=(0.52, 0.52))
            x = s * b.hips
            with limb(side(s) + "LowerLeg"):
                box(x, 0.84, 0, 0.84, 0.16, 0.86, INKY)
                box(x, 0.62, 0, 0.56, 0.14, 0.56, PAPER)
            with limb(side(s) + "Foot"):  # and the largest shoes in the shop
                toecap(x, 0.1, 0.24, 0.98, 0.2, 1.6, PAPER)
                toecap(x, 0.34, 0.24, 0.9, 0.32, 1.46, RED)
                box(x, 0.56, -0.12, 0.7, 0.24, 0.7, RED)
                for k in range(2):
                    box(x, 0.56 - 0.1 * k, 0.3 + 0.2 * k, 0.5, 0.05, 0.1, PAPER)
        m.rig = b.rig()
    return m


def synth(legs=True):
    """What they sell: a synthesizer with two metal fins, three rods of beads, and the wave they make."""
    at = 1.5 if legs else 0.0
    with place(0, at, 0):
        box(0, 0.2, 0.06, 2.84, 0.34, 1.3, INKY)
        for s in (1, -1):  # the fins
            plate([(-0.78, 0), (0.78, 0), (0.78, 0.44), (-0.62, 1.34), (-0.78, 1.3)], 0.1, STEEL, s * 1.5, 0.0, 0.0, (0, -90, 0))
            cyl(s * 1.56, 0.62, -0.42, 0.14, 0.06, RED, "u")
        box(0, 0.4, 0.42, 2.66, 0.07, 0.5, PAPER)
        for k in range(15):
            box(-1.24 + 0.1775 * k, 0.405, 0.42, 0.014, 0.08, 0.51, SLATE)
            if k % 7 not in (2, 6) and k < 14:
                box(-1.24 + 0.1775 * k, 0.45, 0.31, 0.1, 0.08, 0.28, INKY)
        with place(0, 0.74, -0.3, (36, 0, 0)):
            box(0, 0, 0, 2.86, 0.16, 1.02, SEA)
            for r in range(3):  # beads on rods
                g = -0.34 + 0.22 * r
                rod((-1.34, 0.17, g), (0.46, 0.17, g), 0.025, STEEL)
                for k in range(4):
                    u = -1.1 + 0.36 * k + 0.12 * ((k + r) % 2)
                    with live(f"glow {1.6 + 0.3 * r:.1f} 0.5" if (k + r) % 2 else f"window 2.0 0.6 {1 - 0.25 * k:.2f}"):
                        egg(u, 0.17, g, 0.15, 0.2, 0.19, ROSE)
                    if (k + r) % 2 == 0:
                        egg(u, 0.17, g, 0.13, 0.18, 0.17, RED)
            for i in range(14):  # the wave along the edge of the panel
                with live(f"bob 0 0.03 -0.05  1.6 {0.9 * i:.1f}"):
                    box(-1.3 + 0.2 * i, 0.11, 0.42, 0.14, 0.05, 0.09, AQUA)
            for k in range(6):
                cyl(0.72 + 0.26 * (k % 3), 0.13, -0.28 + 0.28 * (k // 3), 0.085, 0.12, PAPER)
    if legs:
        for s in (1, -1):
            for g in (1, -1):
                rod((s * 1.0, 0.06, g * 0.5), (s * 0.5, at + 0.04, -g * 0.3), 0.065, STEEL)
            rod((s * 1.0, 0.06, -0.64), (s * 1.0, 0.06, 0.64), 0.08, INKY)


def display():
    throne(INKY, Paint("#1D1C20"), SEA2, SEA, AQUA)
    # the abacus it came out of
    for s in (1, -1):
        box(s * 1.42, 2.84, -0.5, 0.2, 3.72, 0.36, SEA)
        box(s * 1.42, 4.74, -0.5, 0.3, 0.16, 0.46, RED)
    for v in (1.1, 4.56):
        box(0, v, -0.5, 2.9, 0.2, 0.31, SEA)
    for r in range(4):
        v = 1.68 + 0.76 * r
        rod((-1.36, v, -0.5), (1.36, v, -0.5), 0.04, STEEL)
        for k in range(5):
            u = -0.98 + 0.34 * k + (0.56 if r % 2 else 0.0)
            with live(f"bob 0.16 0 0  {1.8 + 0.4 * r:.1f} {1.4 * r + 0.3 * k:.1f}"):
                egg(u, v, -0.5, 0.28, 0.5, 0.5, (RED, ROSE, PAPER, ROSE, RED)[(k + r) % 5])
    with place(0, 1.52, 0.26, (-10, 0, 0), 0.72):
        synth(False)
    for s in (1, -1):
        rod((s * 0.5, 1.0, 0.2), (s * 0.5, 1.6, 0.26), 0.06, STEEL)
    with live("spark 5 4FE3E0"):
        cyl(0, 1.04, 0, 0.9, 0.03, INKY)


ITEM = ("SM_Synth_Legend_NeonAbacus", synth)
MEMBERS = (lume, kip, pell)
