"""Starling Avenue: four friends from one street who practised their steps on its roofs, where the starlings gather. The birds
have left them their wings, and the sky over the roofs its stars."""
from people import *
from pieces import *
from stands import throne

RED, PAPER, PEARL = Paint("#DE5A3E"), Paint("#FAF6EF"), Paint("#F2EEF6")
DUSK, DUSK2, INKY = Paint("#3D3A5A"), Paint("#2A2747"), Paint("#1E1B33")
STEEL, FOIL, FOIL2 = Paint("#BDB8B1"), Paint("#D9DBE6"), Paint("#B4B7C9")
LILAC, WATER, GREEN = Paint("#6A55B8"), Paint("#3A78A8"), Paint("#2E8C86")
ROSE, STAR, SUN = Paint("#FF6FB5", "n"), Paint("#B79BFF", "n"), Paint("#E9C24A")


def juno():
    """Sings in front. When she lifts her arms the whole flock goes up."""
    b = Body(hip=2.24, hips=0.37, knee=1.16, waist=2.48, shoulder=3.64, wide=1.1, elbow=2.9, wrist=2.22, neck=3.94, head=(1.46, 1.48, 1.34), skin="brown")
    hair = Paint("#C7452F")
    with Model("Juno") as m:
        skull(b, neck=0.27)
        cap(b, hair, front=0.42, back=-0.3, lift=0.08, round_=0.3)
        eyes(b, apart=0.36, size=(0.25, 0.4), y=-0.06, every=3.6)
        brows(b, hair.dark(0.35), tilt=4, y=0.25, w=0.36, h=0.08, lift=0.03)
        nose(b, w=0.18, h=0.15, y=-0.29)
        mouth(b, "grin", y=-0.49, w=0.48)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            with place(0.62, y - 0.22, f + 0.0):  # a star under her eye
                star(0.24, ROSE, 0.06, 0.28)
            for s in (1, -1):
                spike((s * 0.7, y + 0.44, 0.5), (s * 0.84, y - 0.66, 0.56), 0.34, 0.16, hair)
            triangle((-0.66, y + 0.84, f - 0.04), (0.5, y + 0.9, f + 0.0), (-0.5, y + 0.2, f + 0.02), 0.16, hair)
            # a tail of hair that stands straight up before it falls
            cyl(0, y + 1.0, -0.3, 0.34, 0.3, FOIL)
            with live(f"swing 0 {y + 1.0:.2f} -0.3  1 0 0.3  6 2.2"):
                egg(0, y + 1.3, -0.42, 0.9, 0.8, 0.9, hair)
                spike((0, y + 1.5, -0.5), (0.5, y + 1.0, -2.1), 1.0, 0.6, hair, side=(1, 0, 0))
                spike((-0.1, y + 1.4, -0.6), (-0.5, y - 0.2, -2.0), 0.9, 0.56, hair.dark(0.14), side=(1, 0, 0))

        # a jacket blown up with air
        trunk(b, FOIL2, chest=1.5, belt=1.02, deep=0.84, belt_paint=INKY)
        with limb("UpperTorso"):
            for k, (v, w, tint) in enumerate(((3.58, 2.0, FOIL), (3.16, 1.96, FOIL2), (2.74, 1.84, FOIL))):  # tubes, one on the other
                cyl(0, v, 0.34, 0.25, w - 0.44, tint, "u")
                cyl(0, v, -0.34, 0.25, w - 0.44, tint, "u")
                for s in (1, -1):
                    cyl(s * (w / 2 - 0.22), v, 0, 0.25, 0.68, tint, "f")
                    ball(s * (w / 2 - 0.22), v, 0.34, 0.25, tint)
            cyl(0, 3.94, 0, 0.56, 0.3, FOIL)
            box(0, 3.14, 0.59, 0.1, 1.34, 0.06, RED)
            # the wings
            for s in (1, -1):
                with mirrored(s < 0):
                    with place(0.3, 3.5, -0.6, (0, -10, 0)):
                        with live(f"swing 0 0 0  0 0.9 0.5  9 2.1"):
                            wing([(20, 3.3, 0.5, DUSK2), (35, 3.55, 0.54, DUSK), (51, 3.45, 0.56, LILAC), (67, 3.1, 0.54, WATER), (83, 2.65, 0.52, GREEN), (100, 2.1, 0.48, WATER), (118, 1.6, 0.44, LILAC)],
                                 [(28, 1.75, 0.56, LILAC), (56, 1.85, 0.6, DUSK), (86, 1.5, 0.54, LILAC)])
                            for k, (a, r) in enumerate(((27, 2.5), (43, 2.8), (59, 2.5))):
                                with live(f"window {2.2 + 0.3 * k:.1f} 0.7 {0.21 * k:.2f}"):
                                    ball(r * math.sin(math.radians(a)), r * math.cos(math.radians(a)), 0.12, 0.07, STAR)
        with limb("LowerTorso"):
            box(0, 2.2, 0, 1.2, 0.4, 0.9, DUSK)
            box(0, b.waist - 0.06, 0.46, 0.3, 0.2, 0.06, ROSE)
        for s in (1, -1):
            x = s * b.wide
            arm(b, s, FOIL2, hand=RED, up=(0.56, 0.52), low=(0.5, 0.5), cuff=RED, cap=False)
            with limb(side(s) + "UpperArm"):
                egg(x, 3.56, 0, 0.84, 0.6, 0.86, FOIL)
                egg(x, 3.14, 0, 0.8, 0.5, 0.82, FOIL2)
            with limb(side(s) + "LowerArm"):
                egg(x, 2.74, 0, 0.74, 0.48, 0.76, FOIL)
            leg(b, s, DUSK2, up=(0.64, 0.5), low=(0.48, 0.48))
            with limb(side(s) + "LowerLeg"):
                box(s * b.hips, 0.86, 0, 0.62, 0.62, 0.62, PAPER)
                box(s * b.hips, 1.14, 0, 0.67, 0.08, 0.67, ROSE)
            boot(b, s, PAPER, high=0.62, size=0.98, sole=RED, lift=0.16)
        m.rig = b.rig()
    return m


def remy():
    """Sings. The hood has a beak, the sleeves have feathers, and the song has been practised in the shower."""
    b = Body(hip=1.72, hips=0.43, knee=0.94, waist=1.94, shoulder=3.16, wide=1.28, elbow=2.48, wrist=1.84, neck=3.42, head=(1.56, 1.46, 1.38), skin="tan")
    hood2 = RED.dark(0.2)
    with Model("Remy") as m:
        skull(b, neck=0, back=False, ears=False)
        eyes(b, apart=0.36, size=(0.24, 0.38), y=-0.06, every=3.9)
        brows(b, Paint("#4A2E22"), tilt=-6, y=0.24, w=0.34, h=0.1)
        nose(b, w=0.18, h=0.15, y=-0.28)
        mouth(b, "smile", y=-0.48, w=0.5)
        cheeks(b, Paint("#E08A68"), y=-0.28)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            soft(0, y + 0.22, -0.26, 1.94, 1.66, 1.66, 0.5, RED)
            egg(0, y + 1.0, -0.26, 1.86, 0.72, 1.6, RED)
            box(0, y + 0.72, f - 0.1, 1.64, 0.3, 0.34, hood2)
            for s in (1, -1):
                box(s * 0.86, y + 0.02, f - 0.12, 0.2, 1.3, 0.3, hood2)
                cyl(s * 0.54, y + 1.18, 0.3, 0.32, 0.5, PAPER, "f", (0, s * 18, 0))
                cyl(s * 0.6, y + 1.18, 0.5, 0.18, 0.2, INKY, "f", (0, s * 18, 0))
                ball(s * 0.55, y + 1.27, 0.62, 0.06, WHITE)
            triangle((-0.38, y + 1.06, 0.5), (0.38, y + 1.06, 0.5), (0, y + 0.92, 1.66), 0.3, SUN)
            triangle((-0.28, y + 0.84, 0.5), (0.28, y + 0.84, 0.5), (0, y + 0.8, 1.26), 0.16, SUN.dark(0.18))
            with live(f"swing 0 {y + 1.3:.2f} -0.3  1 0 0  7 1.6"):
                for u, tip, tint in ((-0.16, (-0.5, 2.3, -1.3), DUSK), (0.0, (0.0, 2.66, -1.2), LILAC), (0.16, (0.5, 2.3, -1.3), GREEN)):
                    spike((u, y + 1.22, -0.3), (tip[0], y + tip[1] - 0.2, tip[2]), 0.44, 0.16, tint, side=(1, 0, 0) if u == 0 else None)
            for k in range(2):  # hair that got out
                spike((-0.1 + 0.3 * k, y + 0.62, f + 0.04), (-0.36 + 0.34 * k, y + 0.24, f + 0.08), 0.34, 0.1, Paint("#4A2E22"))
        trunk(b, RED, chest=1.9, belt=1.66, deep=1.08, belt_paint=hood2)
        with limb("UpperTorso"):
            soft(0, 3.48, -0.06, 1.7, 0.34, 1.34, 0.5, hood2)
            box(0, 2.16, 0.57, 1.14, 0.46, 0.1, hood2)
            with place(0, 2.84, 0.58):
                with live("glow 2.4 0.3"):
                    star(0.44, STAR, 0.07, 0.34)
            for s in (1, -1):
                rod((s * 0.2, 3.3, 0.54), (s * 0.24, 2.84, 0.6), 0.035, PAPER)
            with place(0, 2.06, -0.58):  # tail feathers
                with live("swing 0 0 0  0 0 1  8 1.9"):
                    for k, (a, tint) in enumerate(((158, LILAC), (202, GREEN), (180, DUSK))):
                        with place(0, 0, -0.04 * k, (16, 0, a)):
                            feather(1.5 if a == 180 else 1.25, 0.46, tint)
        with limb("LowerTorso"):
            box(0, 1.7, 0, 1.5, 0.3, 1.0, DUSK2)
        for s in (1, -1):
            arm(b, s, RED, up=(0.74, 0.7), low=(0.68, 0.8), cuff=hood2, glove=0.94)
            x = s * (b.wide + 0.32)
            with limb(side(s) + "UpperArm"):
                for k, tint in enumerate((DUSK, LILAC)):
                    triangle((x, 3.3 - 0.36 * k, -0.1), (x, 2.84 - 0.36 * k, -0.1), (x + s * 0.5, 2.62 - 0.36 * k, -0.14), 0.1, tint)
            with limb(side(s) + "LowerArm"):
                for k, tint in enumerate((WATER, GREEN)):
                    triangle((x, 2.5 - 0.32 * k, -0.1), (x, 2.08 - 0.32 * k, -0.1), (x + s * 0.5, 1.86 - 0.32 * k, -0.14), 0.1, tint)
            leg(b, s, DUSK2, up=(0.84, 0.78), low=(0.74, 0.78))
            boot(b, s, PAPER, high=0.4, size=1.12, sole=RED, toe=PAPER)
            with limb(side(s) + "Foot"):
                box(s * b.hips, 0.32, 0.5, 0.56, 0.08, 0.2, RED)
        m.rig = b.rig()
    return m


def tali():
    """Sings and plays the keys. Two small planets for hair, and a skirt cut out of the evening."""
    b = Body(hip=1.84, hips=0.36, knee=1.0, waist=2.08, shoulder=3.2, wide=1.0, elbow=2.54, wrist=1.92, neck=3.46, head=(1.56, 1.48, 1.38), skin="olive")
    hair = Paint("#2F2B52")
    with Model("Tali") as m:
        skull(b, neck=0.27)
        cap(b, hair, front=0.34, back=-0.5, lift=0.08, round_=0.3)
        eyes(b, apart=0.37, size=(0.27, 0.42), y=-0.1, every=3.3)
        nose(b, w=0.16, h=0.13, y=-0.33)
        mouth(b, "smile", y=-0.5, w=0.44, tint=Paint("#8E2F49"))
        cheeks(b, Paint("#DE7F7A"), y=-0.33)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            box(0, y + 0.34, f + 0.05, 1.5, 0.26, 0.12, hair)
            for s in (1, -1):
                triangle((s * 0.62, y + 0.4, f + 0.02), (s * 0.84, y + 0.4, f - 0.1), (s * 0.78, y - 0.7, f - 0.02), 0.16, hair)
                # a planet on each side, with its moons
                c = (s * 0.74, y + 1.14, -0.1)
                cyl(s * 0.56, y + 0.78, -0.1, 0.36, 0.16, ROSE, "y", (0, 0, -s * 30))
                ball(*c, 0.6, hair)
                for k, (a, h) in enumerate(((20, 0.3), (-34, 0.08), (30, -0.2))):
                    n = math.sqrt(0.6 ** 2 - h * h)
                    with live(f"window {1.9 + 0.4 * k:.1f} 0.65 {0.27 * k:.2f}"):
                        ball(c[0] + n * math.sin(math.radians(a)), c[1] + h, c[2] + n * math.cos(math.radians(a)), 0.055, STAR)
                with place(*c, (18, 0, -s * 20)):
                    ring(0, 0, 0, 0.86, 0.04, FOIL, "y", 8, flat=0.03)
                    with live(f"spin 0 0 0  0 1 0  {s * 70}"):
                        ball(0.86, 0, 0, 0.13, ROSE)
                        ball(-0.86, 0, 0, 0.09, PAPER)
        trunk(b, PAPER, chest=1.4, belt=1.0, deep=0.78, belt_paint=RED)
        with limb("UpperTorso"):
            for s in (1, -1):  # a collar with points
                with mirrored(s < 0):
                    plate([(0.0, 1.36), (0.7, 1.34), (0.9, 0.9), (0.44, 1.02), (0.1, 0.72)], 0.1, RED, 0, b.waist, 0.42)
            with place(0, 2.72, 0.44):
                star(0.2, STAR, 0.05, 0.34)
        skirt(b, 1.2, 2.06, 1.4, 0.58, DUSK, n=8, hem=ROSE, squash=0.94, other=DUSK2, start=22.5)
        with limb("LowerTorso"):
            cyl(0, 1.24, 0, 1.26, 0.1, PAPER)
            for k, (a, v) in enumerate(((-30, 1.5), (4, 1.7), (30, 1.42), (56, 1.66))):
                r = 1.4 - (v - 1.2) / 0.86 * 0.82 + 0.05
                with live(f"window {2.0 + 0.3 * k:.1f} 0.7 {0.19 * k:.2f}"):
                    ball(r * math.sin(math.radians(a)), v, r * math.cos(math.radians(a)) * 0.94, 0.06, STAR)
        for s in (1, -1):
            arm(b, s, DUSK, hand=DUSK, up=(0.5, 0.44), low=(0.42, 0.44), cuff=ROSE, upper=b.skin, glove=0.94)
            leg(b, s, b.skin, up=(0.54, 0.46), low=(0.44, 0.42))
            x = s * b.hips
            with limb(side(s) + "LowerLeg"):
                cyl(x, 0.78, 0, 0.36, 0.26, RED)
                cyl(x, 0.54, 0, 0.39, 0.26, PAPER)
            boot(b, s, DUSK2, high=0.3, size=0.98, sole=PAPER, lift=0.14)
        m.rig = b.rig()
    return m


FEATHERS = (((-0.46, 0.2), (-0.26, 0.66), (-1.0, 1.72)), ((-0.56, 0.0), (-0.44, 0.44), (-1.44, 1.3)), ((-0.6, -0.2), (-0.56, 0.2), (-1.6, 0.76)))


def winged(trim=True):
    """Nico's guitar, the middle of its body at the origin. Not `trim`: as he wears it on his back."""
    line = [(-0.5, 0.44), (-0.14, 0.56), (0.14, 0.56), (0.5, 0.44), (0.5, 0.06), (0.7, -0.34), (0.44, -0.74), (-0.02, -0.82), (-0.48, -0.74), (-0.7, -0.34), (-0.5, 0.06)]
    if not trim:
        line = line[0:1] + line[1:4] + line[5:7] + line[8:10]
    plate(line, 0.22, PEARL)
    for s in (1, -1):
        for k, (p, q, tip) in enumerate(FEATHERS):
            triangle((-s * p[0], p[1], -0.02 - 0.03 * k), (-s * q[0], q[1], -0.02 - 0.03 * k), (-s * tip[0], tip[1], -0.02 - 0.03 * k), 0.13, (PEARL, FOIL, LILAC)[k])
    box(0, 1.5, 0.02, 0.24, 1.96, 0.18, OAK)
    with place(0, 2.46, 0.02):  # its headstock is a feather
        plate([(-0.14, 0), (0.16, 0), (0.3, 0.34), (0.2, 0.9), (-0.16, 1.14), (-0.1, 0.5)], 0.13, OAK)
    if not trim:
        with place(0, -0.3, 0.14):
            plate([(-0.4, 0.2), (0.34, 0.1), (0.44, -0.24), (-0.34, -0.14)], 0.05, RED)
        with live("glow 2.4 0.4"):
            rod((-0.42, -0.08, 0.16), (0.36, -0.2, 0.16), 0.045, ROSE)
        for s in (1, -1):
            with place(s * 0.98, 1.0, 0.1):
                with live(f"window 1.6 0.6 {0.25 + 0.25 * s:.2f}"):
                    star(0.2, STAR, 0.05)
        return
    box(0, 1.44, 0.13, 0.2, 2.06, 0.05, WALNUT)
    for k in range(7):
        box(0, 0.74 + 0.25 * k, 0.16, 0.2, 0.018, 0.02, STEEL)
    for u in (-0.06, 0, 0.06):
        box(u, 1.04, 0.19, 0.012, 2.9, 0.012, STEEL)
    for k in range(3):
        for s in (1, -1):
            cyl(s * 0.12, 2.62 + 0.18 * k, 0.1, 0.035, 0.08, STEEL, "f")
    guard = [(-0.44, 0.02), (0.14, -0.12), (0.42, 0.08), (0.5, -0.36), (0.16, -0.62), (-0.3, -0.5)]
    plate(guard, 0.05, RED, f=0.12)
    with live("glow 2.0 0.4"):
        for p, q in zip(guard, guard[1:] + guard[:1]):
            rod((*p, 0.15), (*q, 0.15), 0.035, ROSE)
    for v in (0.22, -0.08, -0.36):
        box(0, v, 0.17, 0.46, 0.12, 0.06, FOIL)
    box(0, -0.58, 0.16, 0.5, 0.1, 0.1, STEEL)
    for u, v in ((0.34, -0.44), (0.24, -0.6)):
        cyl(u, v, 0.18, 0.06, 0.08, PAPER, "f")
    for k, (u, v, r) in enumerate(((-0.86, 1.18, 0.24), (0.98, 1.0, 0.2), (-0.34, 0.26, 0.15))):
        with place(u, v, 0.12):
            with live(f"window 1.8 0.66 {0.33 * k:.2f}"):
                star(r, STAR, 0.05)


def nico():
    """Plays the guitar. The middle of the road runs down his coat, and on his back is the pair of wings he sells."""
    b = Body(hip=2.1, hips=0.43, knee=1.08, waist=2.34, shoulder=3.6, wide=1.18, elbow=2.84, wrist=2.1, neck=3.9, head=(1.5, 1.48, 1.36), skin="deep")
    hair = Paint("#1F1A22")
    with Model("Nico") as m:
        skull(b, neck=0.3)
        eyes(b, apart=0.35, size=(0.23, 0.34), y=-0.08, every=4.8)
        brows(b, hair, tilt=5, y=0.18, w=0.4, h=0.1)
        nose(b, w=0.24, h=0.18, y=-0.3)
        mouth(b, "side", y=-0.5, w=0.5)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                box(s * 0.74, y + 0.08, 0.02, 0.1, 0.5, 0.66, hair)
                ball(s * 0.8, y - 0.38, 0.06, 0.08, FOIL)
            box(0, y - 0.1, -0.68, 1.3, 0.9, 0.12, hair)
            # a hat like a bucket
            cyl(0, y + 0.4, 0, 1.24, 0.1, DUSK2)
            taper(0, y + 0.52, 0, 0.3, (2.0, 1.94), (1.66, 1.56), DUSK)
            soft(0, y + 0.92, 0, 1.64, 0.56, 1.54, 0.56, DUSK)
            box(0, y + 0.76, 0, 1.68, 0.12, 1.58, RED)
            with place(0.46, y + 0.94, 0.8):
                with live("glow 2.2 0.35"):
                    star(0.26, STAR, 0.07)
        trunk(b, PAPER, chest=1.72, belt=1.28, deep=0.92, belt_paint=INKY)
        with limb("UpperTorso"):
            for s in (1, -1):  # a long coat without sleeves, silver inside
                box(s * 0.74, 2.98, 0.02, 0.5, 1.5, 1.06, DUSK, (0, 0, s * -4))
                with mirrored(s < 0):
                    plate([(0.3, 1.5), (0.94, 1.44), (0.8, 0.0), (0.46, 0.0)], 0.1, FOIL2, 0, b.waist, 0.53)
                for k in range(2):
                    box(s * 0.78, 3.2 - 0.5 * k, 0.6, 0.1, 0.3, 0.03, PAPER)
            box(0, 2.98, -0.5, 1.5, 1.5, 0.12, DUSK)
            for k in range(5):  # a string of pearls
                ball(-0.28 + 0.14 * k, 3.5 - 0.1 * (2 - abs(k - 2)), 0.52, 0.08, PEARL)
            with place(-0.1, 3.42, -0.78, (0, 180, 22), 1.16):
                winged(False)
        with limb("LowerTorso"):
            for s in (1, -1):
                with live(f"swing 0 2.3 0  1 0 0  3 2.6 {s}"):
                    taper(s * 0.7, 1.52, 0.02, 1.64, (0.66, 1.2), (0.5, 1.04), DUSK)
                    for k in range(2):
                        box(s * 0.8, 1.94 - 0.5 * k, 0.6 + 0.03 * k, 0.1, 0.3, 0.06, PAPER)
            taper(0, 1.52, -0.5, 1.64, (1.5, 0.12), (1.3, 0.12), DUSK)
        for s in (1, -1):
            arm(b, s, PAPER, up=(0.62, 0.62), low=(0.5, 0.48), bare=True)
            with limb(side(s) + "LowerArm"):
                box(s * b.wide, 2.24, 0, 0.58, 0.12, 0.58, RED if s > 0 else FOIL)
            leg(b, s, PAPER.dark(0.08), up=(0.78, 0.72), low=(0.7, 0.78))
            boot(b, s, RED, high=0.4, size=1.1, sole=PAPER, toe=RED)
        m.rig = b.rig()
    return m


def guitar():
    """What they sell, on its stand."""
    with place(0, 1.06, 0.0, (-7, 0, 0)):
        winged()
    for s in (1, -1):
        rod((s * 0.5, 0.05, 0.3), (0, 1.5, -0.34), 0.05, INKY)
        rod((s * 0.34, 0.24, 0.12), (s * 0.34, 0.24, 0.42), 0.045, INKY)
    rod((0, 0.05, -0.8), (0, 1.5, -0.34), 0.05, INKY)


def starling(k):
    """A bird in flight, its nose along +u."""
    egg(0, 0, 0, 0.44, 0.2, 0.2, DUSK2)
    ball(0.2, 0.05, 0, 0.1, LILAC)
    spike((0.27, 0.05, 0), (0.42, 0.03, 0), 0.08, 0.06, SUN)
    spike((-0.16, 0, 0), (-0.42, 0.02, 0), 0.06, 0.16, GREEN)
    for s in (1, -1):
        with live(f"swing 0 0.04 {s * 0.06}  1 0 0  26 0.55 {0.7 * k}"):
            triangle((0.14, 0.05, s * 0.05), (-0.12, 0.05, s * 0.05), (-0.1, 0.22, s * 0.48), 0.05, (LILAC, WATER)[k % 2])


def display():
    throne(DUSK, INKY, Paint("#4A4862"), FOIL2, STAR)
    for k in range(5):  # the middle of the road
        box(-0.72 + 0.36 * k, 1.05, 0.5, 0.2, 0.03, 0.09, PAPER)
    # the lamp at the corner, and the sign without a name
    rod((-1.0, 1.0, -0.56), (-1.0, 4.3, -0.56), 0.07, INKY)
    cyl(-1.0, 1.1, -0.56, 0.15, 0.2, INKY)
    hose([(-1.0, 4.2, -0.56), (-0.8, 4.56, -0.5), (-0.36, 4.62, -0.4)], 0.055, INKY)
    cyl(-0.3, 4.58, -0.4, 0.26, 0.1, INKY)
    with live("glow 3.4 0.25"):
        ball(-0.3, 4.48, -0.4, 0.17, ROSE)
    with place(-0.76, 3.66, -0.5, (0, -14, 0)):
        box(0, 0, 0, 0.94, 0.28, 0.06, RED)
        triangle((0.47, 0.14, 0), (0.47, -0.14, 0), (0.64, 0, 0), 0.06, RED)
        box(0, 0, 0.035, 0.7, 0.05, 0.02, PAPER)
    with live("bob 0 0.06 0  3.2"):
        with place(0.1, 2.06, 0.14, (-8, -6, -13), 0.78):
            winged()
    with place(0.05, 3.3, 0):  # they never sit down
        for k in range(4):
            with live(f"spin 0 0 0  0 1 0  {(-46, 38)[k % 2]}"):
                a = 90 * k + (0 if k % 2 else 30)
                with place(0, 0, 0, (0, a, 0)):
                    with place(0, 0.46 * math.sin(k * 1.9), 1.42, (0, 0 if k % 2 else 180, 8)):
                        starling(k)
    with live("spark 5 B79BFF"):
        cyl(0, 1.03, 0, 0.9, 0.03, INKY)


ITEM = ("SM_Guitar_Legend_StarlingAvenue", guitar)
MEMBERS = (juno, remy, tali, nico)
