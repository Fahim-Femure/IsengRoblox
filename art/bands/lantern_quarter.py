"""Lantern Quarter: a quartet from a club under the street that had one lantern over its stage. The club is gone, and they
carry what is left of it: the singer is the lantern, the lid of the piano, the double bass, and paper lamps for sleeves."""
from people import *
from pieces import *
from stands import throne

NIGHT, NIGHT2, NAVY = Paint("#3D3A5A"), Paint("#29264A"), Paint("#1D1A33")
SEA, SEA2 = Paint("#2E8C86"), Paint("#1F6A66")
IVORY, GOLD, WOOD, WOOD2 = Paint("#F3E7D1"), Paint("#D9A54E"), Paint("#8A5330"), Paint("#5E361F")
LIGHT, HAZE = Paint("#FFD07A", "n"), Paint("#A07CFF", "n")


def lantern(r=0.4, high=0.84, metal=GOLD, roof=NIGHT, ribs=4):
    """It hangs from the origin."""
    ball(0, -0.05, 0, 0.09, metal)
    cyl(0, -0.16, 0, r * 0.5, 0.14, roof)
    cyl(0, -0.27, 0, r * 1.12, 0.1, roof)
    with live("glow 2.1 0.3"):
        cyl(0, -0.32 - high / 2, 0, r * 0.66, high, LIGHT)
    cyl(0, -0.32 - high / 2, 0, r * 0.94, high, Paint("#FFEFD0", "g", 0.7))
    for k in range(ribs):
        a = math.tau * (k + 0.5) / ribs
        rod((r * math.sin(a), -0.3, r * math.cos(a)), (r * math.sin(a), -0.34 - high, r * math.cos(a)), 0.035, metal)
    cyl(0, -0.37 - high, 0, r * 1.1, 0.12, roof)


def marlo():
    """Sings. Hat, ribs and collar: the lantern over the stage was never put out, it put her on."""
    b = Body(hip=2.1, hips=0.34, knee=1.06, waist=2.5, shoulder=3.6, wide=1.0, elbow=2.9, wrist=2.22, neck=3.92, head=(1.44, 1.48, 1.34), skin="dark")
    hair = Paint("#1F1A26")
    with Model("Marlo") as m:
        skull(b, neck=0.26, back=False)
        cap(b, hair, front=0.34, back=-0.34, lift=0.04, round_=0)
        eyes(b, apart=0.35, size=(0.24, 0.38), y=-0.05, every=5.1)
        brows(b, hair, tilt=5, y=0.26, w=0.36, h=0.07, lift=0.03)
        nose(b, w=0.19, h=0.15, y=-0.28)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                box(s * 0.53, y + 0.1, f + 0.02, 0.2, 0.06, 0.08, hair, (0, 0, s * 26))
                egg(s * 0.075, y - 0.48, f + 0.0, 0.2, 0.13, 0.1, Paint("#B4473E"), (0, 0, s * -14))
                ball(s * 0.79, y - 0.34, 0.06, 0.09, GOLD)
                egg(s * 0.72, y + 0.02, 0.3, 0.34, 0.5, 0.5, hair, (0, 0, s * 14))  # short waves
            egg(0, y - 0.53, f, 0.24, 0.1, 0.1, Paint("#B4473E"))
            egg(-0.3, y + 0.5, f - 0.06, 0.8, 0.36, 0.3, hair, (0, 0, -16))
            egg(0.34, y + 0.5, f - 0.08, 0.66, 0.34, 0.3, hair, (0, 0, 14))
            # the roof of the lantern, and its light on her face
            with live("glow 2.1 0.3"):
                cyl(0, y + 0.8, 0, 1.06, 0.08, LIGHT)
            cyl(0, y + 0.9, 0, 1.42, 0.14, NIGHT)
            cyl(0, y + 0.9, 0, 1.46, 0.06, GOLD)
            for k, (r, h) in enumerate(((1.2, 0.2), (0.92, 0.22), (0.62, 0.24))):
                cyl(0, y + 1.05 + 0.2 * k, 0, r, h, (NIGHT, NIGHT2, NIGHT)[k])
            cyl(0, y + 1.66, 0, 0.3, 0.22, GOLD)
            with live("smoke 7 A07CFF"):
                cyl(0, y + 1.78, 0, 0.2, 0.06, NIGHT2)
            ring(0, y + 1.98, 0, 0.2, 0.045, GOLD, "f", 8)
            for a in (math.radians(v) for v in (62, 128, 232, 298)):  # open to the front
                rod((1.14 * math.sin(a), y + 0.86, 1.14 * math.cos(a)), (1.14 * math.sin(a), y - 0.78, 1.14 * math.cos(a)), 0.055, GOLD)
            ring(0, y - 0.78, 0, 1.14, 0.06, GOLD, "y", 12)
        # feathers round her shoulders
        with limb("UpperTorso"):
            for k in range(10):
                a = math.tau * k / 10
                egg(0.94 * math.sin(a), 3.72 + 0.06 * (k % 2), 0.66 * math.cos(a), 0.62, 0.5, 0.56, IVORY if k % 2 else IVORY.dark(0.07))
            with live("glow 2.1 0.3"):  # a small one on her dress
                cyl(0, 3.06, 0.46, 0.13, 0.1, LIGHT, "f")
            ring(0, 3.06, 0.48, 0.17, 0.035, GOLD, "f", 8)
        trunk(b, SEA, chest=1.5, belt=1.02, deep=0.82, belt_paint=GOLD)
        with limb("LowerTorso"):
            cyl(0, b.waist - 0.1, 0.5, 0.17, 0.08, GOLD, "f")
        skirt(b, 0.14, 2.42, 1.42, 0.58, SEA, n=8, hem=GOLD, squash=0.92, other=SEA2, start=22.5)
        for s in (1, -1):
            arm(b, s, IVORY, hand=IVORY, up=(0.48, 0.46), low=(0.44, 0.44), cuff=GOLD, glove=0.94, upper=b.skin)
            boot(b, s, GOLD, high=0.3, size=0.9, sole=NIGHT2)
        m.rig = b.rig()
    return m


LID = [(0, 0), (0, 3.5), (0.95, 3.46), (1.62, 3.06), (1.78, 2.42), (1.36, 1.72), (1.3, 1.06), (1.72, 0.44), (1.6, 0)]


def ives():
    """Plays the piano, and wears what was left of it: the lid with its strings, and a scarf of keys."""
    b = Body(hip=2.42, hips=0.36, knee=1.26, waist=2.66, shoulder=3.94, wide=1.08, elbow=3.2, wrist=2.48, neck=4.22, head=(1.32, 1.58, 1.28), skin="fair")
    hair = Paint("#221E2C")
    with Model("Ives") as m:
        skull(b, neck=0)
        cap(b, hair, front=0.5, back=-0.24, lift=0.1, round_=0.36)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):  # round glasses
                cyl(s * 0.33, y + 0.0, f - 0.05, 0.32, 0.1, GOLD, "f")
                cyl(s * 0.33, y + 0.0, f - 0.035, 0.265, 0.1, Paint("#FFF8EC"), "f")
                box(s * 0.68, y + 0.02, 0.24, 0.05, 0.06, 0.8, GOLD)
                spike((s * 0.02, y - 0.4, f + 0.06), (s * 0.5, y - 0.36, f + 0.0), 0.12, 0.1, hair)
                box(s * 0.66, y + 0.2, 0.1, 0.1, 0.5, 0.4, hair)
            box(0, y + 0.04, f + 0.04, 0.14, 0.05, 0.05, GOLD)
            triangle((-0.62, y + 0.84, f - 0.1), (0.36, y + 0.86, f - 0.02), (-0.56, y + 0.3, f - 0.04), 0.14, hair)
            triangle((0.3, y + 0.86, f - 0.06), (0.66, y + 0.8, f - 0.1), (0.5, y + 0.46, f - 0.04), 0.14, IVORY)  # one white lock
            box(0.48, y + 0.91, -0.1, 0.26, 0.08, 1.1, IVORY)
        eyes(b, apart=0.33, size=(0.2, 0.3), y=-0.01, every=6.2)
        brows(b, hair, tilt=-12, y=0.42, w=0.34, h=0.08, lift=0.08)
        nose(b, w=0.18, h=0.24, d=0.34, y=-0.2)
        mouth(b, "side", y=-0.56, w=0.4)
        trunk(b, NIGHT, chest=1.72, belt=1.18, deep=0.88, belt_paint=NAVY)
        with limb("UpperTorso"):
            plate([(-0.34, 1.44), (0.34, 1.44), (0.14, 0.1), (-0.14, 0.1)], 0.06, IVORY, 0, b.waist, 0.45)
            for s in (1, -1):  # a bow tie that could fly
                triangle((s * 0.08, 4.06, 0.56), (s * 0.86, 4.42, 0.52), (s * 0.86, 3.7, 0.52), 0.16, IVORY)
                triangle((s * 0.5, 4.06, 0.62), (s * 0.84, 4.2, 0.6), (s * 0.84, 3.92, 0.6), 0.1, IVORY.dark(0.14))
            box(0, 4.06, 0.6, 0.26, 0.3, 0.22, GOLD)
            for s in (1, -1):  # the keys, hanging over his shoulders
                with place(s * 0.52, 2.88, 0.56, (-2, 0, s * -5)):
                    box(0, 0, 0, 0.38, 2.16, 0.07, WHITE)
                    for k in range(5):
                        box(s * -0.08, 0.86 - 0.42 * k, 0.04, 0.22, 0.2, 0.06, NAVY)
                        if k < 4:
                            box(0, 0.65 - 0.42 * k, 0.03, 0.38, 0.03, 0.03, SLATE)
                box(s * 0.56, 4.1, 0.1, 0.38, 0.1, 0.9, WHITE)
            # the lid, propped open behind him
            with place(-0.3, 2.9, -0.66, (0, 0, 24)):
                with mirrored():
                    plate(LID, 0.12, NAVY)
                    plate([(0.16, 0.2), (0.16, 3.3), (0.9, 3.26), (1.44, 2.9), (1.56, 2.44), (1.16, 1.76), (1.1, 1.04), (1.4, 0.42)], 0.06, GOLD, f=0.08)
                    for p, q in zip(LID[1:], LID[2:]):
                        rod((*p, 0.02), (*q, 0.02), 0.06, GOLD)
                    for k in range(6):
                        u = 0.3 + 0.17 * k
                        top = (3.2, 3.18, 3.12, 3.0, 2.86, 2.74)[k]
                        with live(f"window 2.4 0.42 {k / 6:.2f}"):
                            rod((u, 0.34, 0.14), (u, top, 0.14), 0.03, LIGHT)
                        rod((u, 0.34, 0.12), (u, top, 0.12), 0.02, WOOD2)
            for k in range(2):
                box(0.16 - 0.5 * k, 3.5, -0.5, 0.2, 0.5, 0.3, GOLD)
        with limb("LowerTorso"):  # tails
            for k, s in enumerate((1, -1)):
                with live(f"swing {s * 0.34} 2.6 -0.44  1 0 0  6 2.9 {1.2 * k}"):
                    with place(s * 0.34, 2.62, -0.46, (7, 0, 0)):
                        taper(0, -0.9, 0, 1.8, (0.5, 0.1), (0.62, 0.1), NIGHT)
                        triangle((-0.25, -1.8, 0), (0.25, -1.8, 0), (s * 0.2, -2.14, 0), 0.1, NIGHT)
            box(0, 2.42, 0, 1.24, 0.4, 0.94, NIGHT)
        for s in (1, -1):
            arm(b, s, NIGHT, hand=IVORY, up=(0.54, 0.5), low=(0.48, 0.5), cuff=IVORY)
            leg(b, s, NIGHT2, up=(0.58, 0.5), low=(0.5, 0.54))
            boot(b, s, NAVY, high=0.3, size=0.96, sole=NAVY, toe=IVORY)
        m.rig = b.rig()
    return m


def saul():
    """Plays the bass. It has grown to his back in all the nights, and a light hangs from its scroll."""
    b = Body(hip=1.96, hips=0.46, knee=1.02, waist=2.2, shoulder=3.6, wide=1.42, elbow=2.82, wrist=2.04, neck=3.92, head=(1.5, 1.46, 1.38), skin="brown")
    beard = Paint("#3A302E")
    with Model("Saul") as m:
        skull(b, neck=0)
        cap(b, beard, front=0.34, back=-0.4, lift=0.0, round_=0)
        brows(b, beard, tilt=5, y=0.32, w=0.42, h=0.12)
        nose(b, w=0.28, h=0.24, d=0.3, y=-0.2)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):  # dark glasses
                cyl(s * 0.35, y + 0.02, f + 0.05, 0.29, 0.1, NAVY, "f")
                box(s * 0.35 - 0.06, y + 0.07, f + 0.11, 0.07, 0.24, 0.02, HAZE, (0, 0, -32))
                box(s * 0.76, y + 0.06, 0.24, 0.06, 0.08, 0.9, NAVY)
                box(s * 0.72, y - 0.28, 0.14, 0.18, 0.66, 0.8, beard)
                spike((s * 0.02, y - 0.34, f + 0.07), (s * 0.56, y - 0.42, f), 0.2, 0.14, beard.light(0.12))
            box(0, y + 0.05, f + 0.06, 0.2, 0.06, 0.06, NAVY)
            plate([(-0.72, 0.04), (0.72, 0.04), (0.56, -0.44), (0.0, -0.62), (-0.56, -0.44)], 0.32, beard, 0, y - 0.42, f - 0.12)
            # the beret
            egg(0.16, y + 0.84, -0.06, 2.1, 0.66, 1.94, WOOD, (0, 0, -9))
            cyl(0, y + 0.64, 0, 0.82, 0.16, WOOD2)
            cyl(0.2, y + 1.2, -0.06, 0.05, 0.16, WOOD2)
        trunk(b, Paint("#33313A"), chest=2.14, belt=1.5, deep=1.0, belt_paint=WOOD2)
        with limb("UpperTorso"):
            cyl(0, 3.9, 0, 0.62, 0.36, Paint("#33313A"))
            for s in (1, -1):  # a long open coat
                box(s * 0.9, 2.98, 0.0, 0.5, 1.56, 1.14, NIGHT2, (0, 0, s * -5))
                with mirrored(s < 0):
                    plate([(0.5, 1.52), (1.0, 1.46), (0.92, 0.5), (0.5, -0.04)], 0.1, NIGHT, 0, 2.24, 0.58)
            box(0, 2.98, -0.54, 1.7, 1.56, 0.12, NIGHT2)
            # a scarf
            soft(0, 3.84, 0.06, 1.5, 0.3, 1.26, 0.5, SEA)
            box(0.34, 3.2, 0.64, 0.38, 1.2, 0.1, SEA, (-3, 0, 4))
            box(0.3, 2.64, 0.67, 0.38, 0.1, 0.11, IVORY, (-3, 0, 4))
            # the double bass
            with place(0.0, 2.84, -0.94, (0, 0, -20)):
                cyl(0, -0.72, 0, 1.36, 0.5, WOOD, "f")
                cyl(0, 0.92, 0, 1.04, 0.5, WOOD, "f")
                box(0, 0.14, 0, 1.44, 1.2, 0.48, WOOD)
                cyl(0, -0.72, 0, 1.42, 0.12, WOOD2, "f")
                cyl(0, 0.92, 0, 1.1, 0.12, WOOD2, "f")
                box(0, 2.3, -0.16, 0.3, 2.7, 0.2, WOOD2)
                box(0, 3.72, -0.1, 0.34, 0.6, 0.3, WOOD2)
                cyl(0, 4.08, -0.1, 0.26, 0.34, WOOD, "u")
                for s in (1, -1):
                    for k in range(2):
                        cyl(s * 0.28, 3.6 + 0.26 * k, -0.1, 0.06, 0.24, GOLD, "u")
                    with live("glow 3.0 0.3"):  # the holes in its front, seen from behind him
                        box(s * 0.56, -0.2, -0.27, 0.1, 0.8, 0.06, LIGHT, (0, 0, s * 8))
                box(0, 0.6, -0.3, 0.12, 3.4, 0.04, IVORY)
                box(0, -0.66, -0.32, 0.6, 0.12, 0.12, WOOD2)
            tip = add((0.0, 2.84, -0.94), apply(turn((0, 0, -20)), (0.0, 4.12, 0.0)))
            with live(f"swing {tip[0] + 0.3:.2f} {tip[1]:.2f} -0.7  0 0 1  9 2.6"):
                with place(tip[0] + 0.3, tip[1] - 0.06, -0.7):
                    lantern(0.27, 0.48)
                rod((tip[0], tip[1], -0.94), (tip[0] + 0.3, tip[1], -0.7), 0.04, GOLD)
        with limb("LowerTorso"):
            for s in (1, -1):
                taper(s * 0.8, 1.5, 0.0, 1.3, (0.7, 1.24), (0.5, 1.1), NIGHT2)
            box(0, 1.5, -0.52, 1.5, 1.26, 0.12, NIGHT2)
        for s in (1, -1):
            arm(b, s, NIGHT2, up=(0.76, 0.72), low=(0.68, 0.74), cuff=NIGHT, glove=1.1)
            leg(b, s, WOOD2, up=(0.82, 0.72), low=(0.7, 0.72))
            boot(b, s, WOOD, high=0.42, size=1.14, sole=NAVY)
        m.rig = b.rig()
    return m


def tova():
    """Plays the drums, with brushes: in paper sleeves nobody hits hard."""
    b = Body(hip=1.64, hips=0.38, knee=0.92, waist=1.86, shoulder=3.0, wide=1.26, elbow=2.28, wrist=1.66, neck=3.24, head=(1.62, 1.5, 1.42), skin="olive")
    hair = Paint("#6B3F2A")
    with Model("Tova") as m:
        skull(b, neck=0.28, back=False)
        cap(b, hair, front=0.42, back=-0.5, lift=0.06, round_=0)
        eyes(b, apart=0.38, size=(0.25, 0.4), y=-0.07, every=3.1)
        brows(b, hair.dark(0.25), tilt=-7, y=0.26, w=0.34, h=0.09)
        nose(b, w=0.17, h=0.14, y=-0.3)
        mouth(b, "open", y=-0.5, w=0.42)
        cheeks(b, Paint("#D67B5C"), y=-0.3)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            # curls, and a light in them
            for u, v, g, r in ((-0.72, 0.56, 0.3, 0.44), (-0.28, 0.84, 0.42, 0.46), (0.24, 0.9, 0.4, 0.48), (0.7, 0.62, 0.3, 0.44), (-0.9, 0.14, -0.06, 0.42),
                               (0.92, 0.18, -0.06, 0.42), (-0.92, -0.3, -0.24, 0.38), (0.94, -0.28, -0.24, 0.38), (0, 1.0, -0.2, 0.62), (-0.5, 0.5, -0.66, 0.56), (0.5, 0.5, -0.66, 0.56)):
                ball(u, y + v, g, r, hair if (u * 10 + v * 7) % 2 > 1 else hair.light(0.07))
            box(0, y + 0.44, f + 0.02, 1.5, 0.2, 0.16, SEA)
            egg(0.54, y + 0.56, f + 0.1, 0.5, 0.34, 0.14, SEA, (0, 0, 30))
            egg(0.82, y + 0.38, f + 0.06, 0.46, 0.3, 0.14, SEA2, (0, 0, -34))
        trunk(b, IVORY, chest=1.62, belt=1.3, deep=0.92, belt_paint=NIGHT)
        with limb("UpperTorso"):
            for k in range(3):
                v = 2.16 + 0.4 * k
                w = 1.3 + 0.32 * (v - b.waist) / (b.shoulder + 0.22 - b.waist)
                box(0, v, 0, w + 0.03, 0.1, 0.95, SEA)
            for s in (1, -1):
                box(s * 0.26, 2.52, 0.46, 0.1, 1.28, 0.03, SEA)
                bar((s * 0.54, 3.22, 0.49), (s * 0.5, 1.88, 0.5), 0.16, 0.06, NIGHT)
                triangle((s * 0.04, 3.24, 0.47), (s * 0.5, 3.24, 0.44), (s * 0.3, 2.94, 0.5), 0.07, IVORY)
        for s in (1, -1):
            arm(b, s, IVORY, up=(0.5, 0.46), low=(0.42, 0.44), cuff=SEA, bare=True, cap=False)
            x = s * (b.wide + 0.1)
            with limb(side(s) + "UpperArm"):  # a paper lamp
                c, R = 2.94, 0.64
                with live(f"glow {2.3 + 0.4 * s} 0.28"):
                    ball(x, c, 0, R, LIGHT)
                for h in (-0.4, -0.14, 0.14, 0.4):
                    cyl(x, c + h, 0, math.sqrt(R * R - h * h) + 0.012, 0.045, WOOD)
                cyl(x, c + 0.6, 0, 0.3, 0.1, NIGHT)
                cyl(x, c - 0.6, 0, 0.32, 0.1, NIGHT)
            leg(b, s, NIGHT, up=(0.78, 0.76), low=(0.72, 0.82), hem=SEA)
            boot(b, s, SEA2, high=0.36, size=1.04, toe=IVORY)
            with limb(side(s) + "Hand"):  # brushes
                u, v = s * b.wide, b.wrist - 0.16
                rod((u, v - 0.1, -0.2), (u - s * 0.06, v + 0.34, 0.8), 0.06, NIGHT)
                triangle((u - s * 0.06, v + 0.32, 0.76), (u - s * 0.06 - 0.24, v + 0.58, 1.44), (u - s * 0.06 + 0.24, v + 0.58, 1.44), 0.05, SILVER)
        m.rig = b.rig()
    return m


def mic(stand=True):
    """What they sell: the microphone from that stage, built like its lantern."""
    at = 1.5 if stand else 0.0
    with place(0, at, 0):
        cyl(0, 0.28, 0, 0.15, 0.56, NAVY)
        cyl(0, 0.06, 0, 0.2, 0.2, SILVER)
        box(0, 0.62, 0, 1.5, 0.12, 0.22, SILVER)
        for s in (1, -1):  # the fork it swings in
            box(s * 0.72, 1.06, 0, 0.1, 0.98, 0.22, SILVER)
            cyl(s * 0.82, 1.24, 0, 0.13, 0.16, IVORY, "u")
        cyl(0, 0.84, 0, 0.56, 0.16, NIGHT)
        with live("glow 2.1 0.3"):
            cyl(0, 1.34, 0, 0.34, 0.9, LIGHT)
        cyl(0, 1.34, 0, 0.5, 0.86, Paint("#FFEFD0", "g", 0.72))
        for k in range(10):
            a = math.tau * k / 10
            box(0.53 * math.sin(a), 1.34, 0.53 * math.cos(a), 0.07, 0.9, 0.05, IVORY, (0, math.degrees(a), 0))
        cyl(0, 1.84, 0, 0.64, 0.14, NIGHT)
        for k, (v, r) in enumerate(((0.95, 0.63), (1.74, 0.68))):
            with live(f"glow 2.8 0.45"):
                ring(0, v, 0, r, 0.05, HAZE, "y", 10)
        cyl(0, 1.98, 0, 0.46, 0.18, NIGHT2)
        cyl(0, 2.12, 0, 0.26, 0.16, NIGHT)
        cyl(0, 2.26, 0, 0.12, 0.2, IVORY)
        ball(0, 2.4, 0, 0.11, GOLD)
    if stand:
        cyl(0, 0.06, 0, 0.66, 0.12, NAVY)
        cyl(0, 0.15, 0, 0.5, 0.08, GOLD)
        rod((0, 0.1, 0), (0, at, 0), 0.07, SILVER)


def display():
    throne(NIGHT, NAVY, NIGHT2, GOLD, LIGHT)
    for k in range(8):  # the floor of the club
        a = math.radians(45 * k + 22.5)
        box(0.62 * math.sin(a), 1.02, 0.62 * math.cos(a), 0.36, 0.03, 0.36, IVORY if k % 2 else SEA2, (0, 45 * k + 22.5, 0))
    for k in range(9):  # its curtain
        a = math.radians(180 - 84 + 21 * k)
        cyl(1.12 * math.sin(a), 2.5, 1.12 * math.cos(a), 0.2, 2.9, SEA if k % 2 else SEA2)
    ring(0, 3.98, 0, 1.14, 0.09, GOLD, "y", 9, arc=(-8, 188), rot=(0, 180, 0))
    for s in (1, -1):
        ball(s * 1.16, 3.98, 0.1, 0.15, GOLD)
    with place(0, 1.0, 0.16, scale=0.82):
        mic()
    with live("smoke 7 A07CFF"):
        cyl(0, 3.05, 0.16, 0.3, 0.04, NIGHT2)


ITEM = ("SM_Mic_Legend_LanternQuarter", mic)
MEMBERS = (marlo, ives, saul, tova)
