"""Tidebell, the mythical ones: three people from the coast who follow the tide from town to town. The water comes with them.
Maren wears the breaking wave and the lyre it washed up, Sefa lives in the bell that rings when it turns, and Ondo carries the
shell one hears it in. Nothing about them stands still, and none of them quite touches the ground but him."""
from people import *
from pieces import *
from stands import GRADES, octagon

SEA, DEEP, SHORE = Paint("#2E8C86"), Paint("#1B5B63"), Paint("#57B8AC")
SAND, SAND2, PEARL = Paint("#D8C09C"), Paint("#B3966D"), Paint("#FAF6EF")
SILVER2, SILVER3, STONE = Paint("#C9CBD6"), Paint("#9799A8"), Paint("#B7AC9A")
FOAM = Paint("#F2FBF8")
AQUA, WARM, HAZE, ROSE = Paint("#4FE3E0", "n"), Paint("#FFD98F", "n"), Paint("#A07CFF", "n"), Paint("#FF6FB5", "n")
GLASS = Paint("#7FE0D8", "g", 0.45)


def drops(y, R=1.9, speed=40, tilt=(10, 0, 6)):
    """Water that goes round them instead of falling."""
    orbit(R, (AQUA, WARM, AQUA, HAZE, AQUA), 0.11, speed, y, 0.34, tilt)


def strings(n, width, low, high, f=0.0, beat=2.4, r=0.028, both=True):
    """Strings that light up one after the other, as if a hand went over them. `both`: and are there in between as well."""
    for k in range(n):
        u = width * (k / (n - 1) - 0.5)
        with live(f"window {beat} 0.5 {1 - k / n:.2f}" if both else f"glow {beat + 0.17 * k:.2f} 0.6"):
            rod((u, low, f), (u, high, f), r, AQUA)
        if both:
            rod((u, low, f - 0.02), (u, high, f - 0.02), r * 0.7, SILVER2)


def crests(n, r, y, high, paint, speed, turned=0.0, rise=0.07):
    """A ring of waves, round like scales and each with foam along its top. They go round her, and up and down one after the
    other, so that it runs on."""
    w = 2 * r * math.sin(math.pi / n) * 1.16
    with live(f"spin 0 0 0  0 1 0  {speed}"):
        for i in range(n):
            with place(0, y, 0, (0, turned + 360 * i / n, 0)):
                with live(f"bob 0 {rise} 0  2.6 {-math.tau * 2 * i / n:.2f}"):
                    egg(0, 0.06, r - 0.07, w, high, 0.34, FOAM, (-8, 0, 0))
                    egg(0, -0.05, r, w * 0.86, high * 0.9, 0.36, paint, (-8, 0, 0))


def chime(r, high, rim=SILVER3):
    """A small bell that hangs from the origin, in three parts."""
    cyl(0, -high * 0.3, 0, r * 0.66, high * 0.6, SILVER2)
    cyl(0, -high * 0.72, 0, r, high * 0.26, rim)
    ball(0, -high * 0.9, 0, r * 0.4, WARM)


def maren():
    """Sings. The lyre stands behind her like a doorway, and round her dress the waves go on."""
    b = Body(waist=2.66, shoulder=3.86, wide=1.0, elbow=3.14, wrist=2.48, neck=4.14, head=(1.44, 1.5, 1.34), skin="deep", floats=0.35)
    hair = Paint("#1F6F76")
    with Model("Maren") as m:
        skull(b, neck=0.26, back=False)
        eyes(b, apart=0.35, size=(0.24, 0.38), y=-0.05, tint=Paint("#123B40"), every=5.6)
        brows(b, DEEP, tilt=4, y=0.26, w=0.34, h=0.07)
        nose(b, w=0.18, h=0.15, y=-0.28)
        mouth(b, "smile", y=-0.5, w=0.44, tint=Paint("#A34F5C"))
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                box(s * 0.54, y + 0.09, f + 0.02, 0.18, 0.06, 0.08, DEEP, (0, 0, s * 28))
                with live(f"glow {2.6 + 0.4 * s:.1f} 0.5"):  # drops of light on her cheeks
                    for k in range(3):
                        ball(s * (0.42 + 0.11 * k), y - 0.27 - 0.05 * (k % 2), f - 0.01, 0.04, AQUA)

            # hair like water over a stone: parted, and white where it breaks
            egg(0, y + 0.42, -0.14, 1.74, 1.16, 1.62, hair)
            for s in (1, -1):
                triangle((0, y + 0.92, f - 0.06), (s * 0.84, y + 0.56, f - 0.1), (s * 0.84, y - 0.16, f - 0.06), 0.18, hair)
                with live(f"swing {s * 0.8} {y + 0.3:.2f} 0  0 0 1  5 2.7 {0.8 * s}"):
                    spike((s * 0.74, y + 0.4, 0.24), (s * 1.06, y - 1.9, 0.5), 0.74, 0.3, SEA)
                    spike((s * 0.86, y + 0.3, -0.16), (s * 1.3, y - 1.5, 0.0), 0.8, 0.34, hair)
                    spike((s * 1.0, y - 1.1, 0.42), (s * 1.08, y - 2.0, 0.52), 0.22, 0.34, FOAM)
            box(0, y - 0.3, -0.72, 1.5, 1.6, 0.3, hair)
            # a comb of shell
            with place(0, y + 0.72, f - 0.24, (-16, 0, 0)):
                scallop(0.62, 5, PEARL, SAND, 0.12, 150)
            ball(0, y + 0.74, f - 0.1, 0.12, WARM)
        # the lyre
        with limb("UpperTorso"):
            with place(0, 3.5, -0.7):
                for s in (1, -1):
                    arms = smooth([(s * 0.5, -0.9, 0), (s * 1.72, 0.0, 0), (s * 2.12, 1.5, 0), (s * 1.84, 2.8, 0), (s * 2.26, 3.66, 0)], 2)
                    hose(arms, [0.22, 0.22, 0.21, 0.2, 0.19, 0.18, 0.17, 0.16, 0.14], SAND, False)
                    for p in arms[1:-1:2]:
                        ball(*p, 0.25, SILVER2)
                    with live("glow 2.8 0.4"):
                        for p, q in zip(arms[:-1:2], arms[2::2]):
                            rod(add(p, (s * 0.06, 0, 0.18)), add(q, (s * 0.06, 0, 0.16)), 0.055, HAZE)
                    ball(s * 2.28, 3.74, 0, 0.23, PEARL)
                box(0, 2.86, 0, 3.9, 0.2, 0.26, SILVER2)
                strings(8, 3.0, -0.2, 2.8, 0.02, r=0.036, both=False)
                # its crown: a wave that runs from one side to the other
                for k in range(9):
                    a = math.radians(-62 + 15.5 * k)
                    with live(f"bob 0 0.1 0  2.4 {0.7 * k:.1f}"):
                        ball(1.96 * math.sin(a), 2.3 + 1.6 * math.cos(a), 0, 0.15 + 0.06 * math.cos(a), ROSE if k % 2 else PEARL)
                for k, u in enumerate((-1.5, -1.06, 1.06, 1.5)):  # four bells
                    with live(f"swing {u} 2.76 0.2  0 0 1  14 1.6 {0.8 * k:.1f}"):
                        with place(u, 2.74, 0.2):
                            chime(0.25, 0.52)
        trunk(b, SEA, chest=1.46, belt=1.0, deep=0.8, belt_paint=SILVER2)
        with limb("UpperTorso"):
            for k in range(7):  # pearls
                a = math.radians(-66 + 22 * k)
                ball(0.56 * math.sin(a), 3.98 - 0.26 * math.cos(a), 0.34 + 0.16 * math.cos(a), 0.095, PEARL)
            triangle((-0.56, 3.64, 0.42), (0.56, 3.64, 0.42), (0, 2.76, 0.46), 0.06, SHORE)
            with live("glow 2.6 0.3"):
                ball(0, 3.4, 0.5, 0.14, AQUA)
        # the dress: wave on wave, and the foam of the last one
        with limb("LowerTorso"):
            for v, h, r, tint in ((2.4, 0.36, 0.6, SHORE), (2.06, 0.44, 0.76, SHORE), (1.62, 0.56, 1.0, SEA), (1.08, 0.62, 1.28, DEEP)):
                cyl(0, v, 0, r, h, tint)
            cyl(0, 0.64, 0, 1.58, 0.3, SEA.faded(0.25))
            cyl(0, 0.42, 0, 1.8, 0.14, FOAM.faded(0.55))
            crests(8, 0.82, 2.02, 0.66, SHORE, 22)
            crests(9, 1.13, 1.5, 0.82, SEA, -16, 20)
            crests(10, 1.45, 0.9, 0.96, DEEP.mix(SEA, 0.35), 12)
            drops(1.7, 2.1, 38)
        for s in (1, -1):
            arm(b, s, b.skin, up=(0.44, 0.42), low=(0.4, 0.38), glove=0.94)
            x = s * b.wide
            with limb(side(s) + "LowerArm"):  # sleeves that pour
                cyl(x, 2.88, 0, 0.34, 0.24, SHORE)
                cyl(x, 2.68, -0.02, 0.44, 0.22, SHORE)
                cyl(x, 2.52, -0.04, 0.53, 0.14, FOAM)
                spike((x + s * 0.1, 2.5, -0.16), (x + s * 0.3, 1.5, -0.3), 0.6, 0.12, SEA.faded(0.2))
        m.rig = b.rig()
    return m


def sefa():
    """Plays the bells. She stands in the largest of them, and it swings when she does."""
    b = Body(waist=2.56, shoulder=3.7, wide=1.06, elbow=2.98, wrist=2.34, neck=3.98, head=(1.48, 1.48, 1.34), skin="fair", floats=0.4)
    hair = Paint("#EDE3D2")
    with Model("Sefa") as m:
        skull(b, neck=0.26)
        cap(b, hair, front=0.4, back=-0.4, lift=0.1, round_=0.4)
        eyes(b, apart=0.36, size=(0.25, 0.4), y=-0.07, tint=Paint("#2A4A52"), every=4.3)
        brows(b, hair.dark(0.3), tilt=-6, y=0.25, w=0.32, h=0.07)
        nose(b, w=0.16, h=0.13, y=-0.31)
        mouth(b, "smile", y=-0.5, w=0.4)
        cheeks(b, Paint("#F0A58C"), y=-0.31)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            triangle((-0.7, y + 0.8, f - 0.04), (0.74, y + 0.8, f - 0.04), (-0.66, y + 0.2, f + 0.0), 0.16, hair)
            triangle((-0.1, y + 0.82, f - 0.02), (0.78, y + 0.8, f - 0.06), (0.8, y + 0.12, f - 0.04), 0.15, hair.dark(0.06))
            for k in range(7):  # a band of pearls
                a = math.radians(-66 + 22 * k)
                ball(0.84 * math.sin(a), y + 0.56 + 0.1 * math.cos(a), 0.78 * math.cos(a) - 0.04, 0.1, PEARL if k != 3 else WARM)
            # a plait that drifts as if the room were full of water
            cyl(-0.1, y + 0.86, -0.4, 0.3, 0.2, SILVER2)
            with live(f"swing -0.1 {y + 0.9:.2f} -0.4  0 0 1  6 3.4"):
                braid([(-0.12, y + 1.14, -0.44), (-0.26, y + 1.46, -0.48), (-0.56, y + 1.72, -0.5), (-0.94, y + 1.86, -0.5), (-1.34, y + 1.84, -0.48)], 0.42, 0.36, hair, hair.dark(0.12))
                with live(f"swing -1.5 {y + 1.66:.2f} -0.46  0 0 1  14 3.4 -1.2"):
                    braid([(-1.7, y + 1.66, -0.44), (-1.96, y + 1.36, -0.42), (-2.08, y + 1.02, -0.4), (-2.1, y + 0.7, -0.38), (-2.06, y + 0.42, -0.38)], 0.34, 0.22, hair, hair.dark(0.12))
                    with place(-2.04, y + 0.22, -0.38):
                        bell(0.28, 0.48, SILVER2, SILVER3, WARM)
        trunk(b, SAND, chest=1.44, belt=1.02, deep=0.8, belt_paint=SEA)
        with limb("UpperTorso"):  # a peal of bells on an arc behind her
            with place(0, 3.5, -0.74):
                ring(0, 0, 0, 2.16, 0.09, SILVER2, "f", 11, arc=(-4, 184))
                ring(0, 0, 0.04, 2.02, 0.04, SAND, "f", 11, arc=(-2, 182))
                for s in (1, -1):
                    ball(s * 2.16, -0.1, 0, 0.19, PEARL)
                    bar((s * 2.1, -0.1, 0), (s * 0.5, -0.5, 0.1), 0.16, 0.12, SAND2, up=(0, 0, 1))
                for k, a in enumerate((-72, -46, 46, 72)):
                    u, v, size = 2.16 * math.sin(math.radians(a)), 2.16 * math.cos(math.radians(a)), (0.34, 0.27, 0.27, 0.34)[k]
                    with live(f"swing {u:.2f} {v:.2f} 0.1  0 0 1  15 1.7 {-1.1 * k:.1f}"):
                        with place(u, v - 0.08, 0.1):
                            chime(size, 2.1 * size)
        with limb("UpperTorso"):  # her shawl: mother-of-pearl, in two rows
            for row, (r, v, n) in enumerate(((1.08, 3.46, 10), (0.86, 3.72, 8))):
                for k in range(n):
                    a = math.tau * (k + 0.5 * row) / n
                    egg(r * math.sin(a), v, r * 0.78 * math.cos(a), 0.66, 0.6, 0.2, (PEARL, FOAM.mix(HAZE, 0.14), FOAM.mix(SHORE, 0.24))[(k + row) % 3], (-22, math.degrees(a), 0))
            ball(0, 3.5, 0.84, 0.16, WARM)
        with limb("LowerTorso"):
            with live("swing 0 2.5 0  0 0 1  5 2.6"):  # the bell
                egg(0, 2.14, 0, 2.02, 0.92, 2.02, SILVER2)  # its shoulder is round, its rim flares
                for v, r, h in ((1.98, 1.01, 0.3), (1.72, 1.05, 0.3), (1.46, 1.1, 0.26), (1.24, 1.17, 0.22), (1.06, 1.27, 0.18), (0.94, 1.39, 0.14)):
                    cyl(0, v, 0, r, h, SILVER2)
                cyl(0, 0.85, 0, 1.54, 0.14, SILVER3)
                for v, r in ((2.02, 1.04), (1.16, 1.24)):
                    cyl(0, v, 0, r, 0.07, SAND)
                for k in range(8):  # waves cut into the silver
                    a = math.tau * k / 8
                    with place(0, 1.58, 0, (0, math.degrees(a), 0)):
                        with live(f"window 2.6 0.55 {1 - k / 8:.2f}"):
                            bar((-0.32, -0.07, 1.02), (0.0, 0.1, 1.08), 0.05, 0.07, AQUA)
                            bar((0.0, 0.1, 1.08), (0.32, -0.07, 1.02), 0.05, 0.07, AQUA)
                with live("glow 2.4 0.35"):
                    cyl(0, 0.78, 0, 1.38, 0.06, WARM)
            with live("swing 0 2.5 0  0 0 1  11 2.6 2.6"):  # and its clapper, always late
                rod((0, 0.9, 0), (0, 0.6, 0), 0.07, SILVER3)
                ball(0, 0.56, 0, 0.26, WARM)
            drops(1.9, 2.05, -34, (-8, 0, 8))
        for s in (1, -1):
            arm(b, s, SAND, up=(0.5, 0.46), low=(0.44, 0.62), cuff=PEARL)
            u, v = s * b.wide, b.wrist - 0.2
            with limb(side(s) + "Hand"):  # one in each hand
                rod((u, v, -0.1), (u, v - 0.04, 0.36), 0.07, SAND2)
                with live(f"swing {u} {v:.2f} 0.3  1 0 0  16 1.1 {1.4 * s}"):
                    with place(u, v - 0.02, 0.42, (-62, 0, 0)):
                        bell(0.25, 0.44, SILVER2, SILVER3, WARM, False)
        m.rig = b.rig()
    return m


def nautilus(r0, r1, n, t, start, paints):
    """A shell cut from one sheet of stripes: its edge winds outwards once round, from r0 to r1, and ends in its mouth."""
    def at(i, share=1.0):
        a = math.radians(start + 360 * i / n)
        R = (r0 + (r1 - r0) * (i / n) ** 1.15) * share
        return (R * math.sin(a), R * math.cos(a), 0)
    for i in range(n):
        triangle((0, 0, 0), at(i), at(i + 1), t, paints[i % len(paints)])
    return at


def ondo():
    """Hums the bass. Put your ear to the shell on his back and he is what you hear."""
    b = Body(hip=2.0, hips=0.54, knee=1.02, waist=2.3, shoulder=3.84, wide=1.6, elbow=2.98, wrist=2.14, neck=4.16, head=(1.56, 1.46, 1.42), skin="brown")
    beard = Paint("#DCE7E2")
    with Model("Ondo") as m:
        skull(b, neck=0, bald=True)
        eyes(b, apart=0.36, size=(0.2, 0.28), y=0.02, tint=Paint("#123B40"), lid=0.4, every=7.0)
        brows(b, beard, tilt=-10, y=0.3, w=0.5, h=0.16)
        nose(b, w=0.34, h=0.28, d=0.34, y=-0.18)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):  # a beard like surf
                spike((s * 0.02, y - 0.32, f + 0.08), (s * 0.78, y - 0.46, f + 0.0), 0.26, 0.18, FOAM)
                box(s * 0.72, y - 0.22, 0.18, 0.2, 0.62, 0.74, beard)
                with live(f"swing {s * 0.36} {y - 0.5:.2f} 0.5  0 0 1  5 2.9 {s}"):
                    spike((s * 0.42, y - 0.46, f - 0.14), (s * 0.74, y - 1.7, f - 0.02), 0.7, 0.36, beard)
                ball(s * 0.84, y - 0.36, 0, 0.12, SILVER2)
            with live("swing 0 4.5 0.6  0 0 1  4 2.9 0.5"):
                spike((0, y - 0.44, f - 0.06), (0.0, y - 2.1, f + 0.08), 0.9, 0.42, FOAM)
                spike((0.0, y - 1.3, f + 0.1), (0.0, y - 2.16, f + 0.12), 0.34, 0.3, SHORE)
            # marks the sea left on him
            for u, v, r in ((-0.5, 0.58, 0.13), (-0.28, 0.7, 0.09), (0.56, 0.62, 0.1)):
                cyl(u, y + v, f - 0.16, r, 0.2, SAND, "f", (-30, 0, 0))
        trunk(b, SAND, chest=2.5, belt=1.86, deep=1.2, belt_paint=DEEP)
        with limb("UpperTorso"):
            # the shell
            with live("swing 0 4.7 -1.0  0 0 1  3 5.2"):
                with place(0.0, 4.72, -1.02):
                    at = nautilus(1.5, 2.86, 20, 0.62, 128, (PEARL, SAND))
                    for i in range(20):  # its edge, and a light in every chamber, from the inside out
                        p, q = at(i), at(i + 1)
                        rod(p, q, 0.13, SAND2 if i % 2 else SILVER2)
                        if i % 2:
                            with live(f"window 2.8 0.42 {1 - i / 20:.2f}"):
                                u, v, _ = mul(add(p, q), 0.41)
                                cyl(u, v, 0.32, 0.15 + 0.008 * i, 0.06, (AQUA, HAZE)[i // 2 % 2], "f")
                    p, q = at(20, 0.54), at(20, 0.98)
                    with live("glow 2.8 0.3"):  # its mouth hums
                        bar(p, q, 0.5, 0.1, AQUA, up=(0, 0, 1))
            for s in (1, -1):  # ropes that hold it
                bar((s * 1.0, 4.1, 0.3), (s * 0.5, 2.4, 0.66), 0.24, 0.12, SAND2)
                ball(s * 0.74, 3.2, 0.68, 0.17, SILVER2)
                egg(s * 1.14, 4.02, 0.0, 0.94, 0.46, 1.3, SEA, (0, 0, -s * 16))
            box(0, 2.62, 0.63, 0.9, 0.16, 0.1, SAND2)
            with place(0, 2.66, 0.72):
                scallop(0.4, 5, PEARL, SHORE, 0.08, 150)
        with limb("LowerTorso"):
            for k, a in enumerate((-52, 0, 52, 128, 180, 232)):  # a skirt of weed
                tint = SEA if k % 2 else DEEP
                with live(f"swing 0 2.2 0  {math.cos(math.radians(a)):.2f} 0 {-math.sin(math.radians(a)):.2f}  4 2.5 {0.9 * k:.1f}"):
                    with place(0, 2.2, 0, (0, a, 0)):
                        with place(0, 0, 0.72 if a in (0, 180) else 0.86, (-7, 0, 0)):
                            box(0, -0.32, 0, 0.92, 0.66, 0.12, tint)
                            triangle((-0.46, -0.64, 0), (0.46, -0.64, 0), (0.1 if k % 2 else -0.12, -1.16, 0), 0.12, tint)
            drops(1.5, 2.4, 26, (6, 0, -6))
        for s in (1, -1):
            arm(b, s, b.skin, up=(0.9, 0.8), low=(0.74, 0.66), glove=1.24)
            x = s * b.wide
            with limb(side(s) + "LowerArm"):
                box(x, 2.38, 0, 0.84, 0.3, 0.86, SILVER2)
                box(x, 2.38, 0, 0.87, 0.08, 0.89, DEEP)
            leg(b, s, SAND2, up=(0.98, 0.86), low=(0.8, 0.9))
            x = s * b.hips
            with limb(side(s) + "LowerLeg"):
                box(x, 0.5, 0, 0.92, 0.12, 0.96, SEA)
            with limb(side(s) + "Foot"):  # bare feet
                toecap(x, 0.15, 0.16, 0.86, 0.3, 1.3, b.skin)
                box(x, 0.3, -0.1, 0.62, 0.3, 0.7, b.skin)
                for k in range(3):
                    ball(x + 0.24 * (k - 1), 0.14, 0.76, 0.13, b.skin.light(0.1))
        m.rig = b.rig()
    return m


def lyre(glow=True):
    """What they sell: the bell lyre, 2.9 studs tall. Two arms of driftwood bound in silver, a crown, six strings, four bells."""
    octagon(0, 0.16, 1.3, SAND2)
    octagon(0.16, 0.34, 1.02, SAND)
    with place(0, 0.34, 0.42, (-24, 0, 0)):
        scallop(0.36, 5, PEARL, SHORE, 0.08, 150)
    for s in (1, -1):
        arms = smooth([(s * 0.26, 0.34, 0), (s * 0.66, 0.8, 0), (s * 0.78, 1.5, 0), (s * 0.62, 2.1, 0), (s * 0.84, 2.62, 0)], 2)
        hose(arms, [0.13, 0.13, 0.125, 0.12, 0.11, 0.1, 0.095, 0.09, 0.08], SAND, False)
        for p in arms[1:-1:2]:
            ball(*p, 0.145, SILVER2)
        with live("glow 2.8 0.4"):
            for p, q in zip(arms[:-1:2], arms[2::2]):
                rod(add(p, (s * 0.03, 0, 0.1)), add(q, (s * 0.03, 0, 0.09)), 0.032, HAZE)
        ball(s * 0.84, 2.66, 0, 0.13, PEARL)
    box(0, 2.14, 0, 1.44, 0.13, 0.15, SILVER2)
    strings(6, 0.84, 0.4, 2.1, 0.02, 2.4, 0.02)
    for k in range(7):
        a = math.radians(-60 + 20 * k)
        with live(f"bob 0 0.05 0  2.4 {0.8 * k:.1f}"):
            ball(0.72 * math.sin(a), 2.06 + 0.72 * math.cos(a), 0, 0.08 + 0.03 * math.cos(a), ROSE if k % 2 else PEARL)
    for k, u in enumerate((-0.46, -0.16, 0.16, 0.46)):
        with live(f"swing {u} 2.08 0.14  0 0 1  15 1.6 {0.8 * k:.1f}"):
            with place(u, 2.06, 0.14):
                bell(0.13, 0.3, SILVER2, SILVER3, WARM, False)


def display():
    """The tide pool (D18): a basin with a stone arch, the lyre on its island, and water that comes and goes."""
    octagon(0, 0.16, 3.7, STONE.dark(0.22))
    octagon(0.16, 0.42, 3.44, STONE)
    for k in range(16):  # the rim, stone by stone
        a = math.radians(22.5 * k + 11.25)
        if k not in (0, 15):  # the plate is there
            with place(1.6 * math.sin(a), 0.46, 1.6 * math.cos(a), (0, math.degrees(a), 0)):
                box(0, 0, 0, 0.58, 0.2 + 0.05 * (k % 3), 0.34, (SAND, STONE, SAND2)[k % 3])
    box(0, 0.24, 1.69, 1.04, 0.34, 0.06, STONE.dark(0.3))
    box(0, 0.4, 1.7, 1.04, 0.05, 0.07, GRADES["mythical"])
    cyl(0, 0.44, 0, 1.5, 0.06, DEEP)
    cyl(0, 0.48, 0, 1.5, 0.05, GLASS)
    for k, r in enumerate((0.72, 0.98, 1.24, 1.46)):  # one ring of the tide after the other
        with live(f"window 3.2 0.42 {1 - 0.2 * k:.2f}"):
            ring(0, 0.5, 0, r, 0.035, AQUA, "y", 12, flat=0.03)
    cyl(0, 0.52, 0, 0.66, 0.16, SAND)
    cyl(0, 0.62, 0, 0.56, 0.08, FOAM)
    # the arch
    for k in range(13):
        a = math.radians(-102 + 17 * k)
        u, v = 1.36 * math.sin(a), 3.72 + 1.5 * math.cos(a)
        if k in (0, 12):
            continue
        box(u, v, -0.86, 0.44, 0.44, 0.5, (STONE, SAND)[k % 2], (0, 0, -math.degrees(a)))
    for s in (1, -1):
        for k in range(5):
            box(s * 1.36, 0.68 + 0.6 * k, -0.86, 0.46 + 0.05 * (k % 2), 0.58, 0.52, (SAND, STONE, SAND2)[k % 3])
        with live("glow 3.0 0.35"):  # light set into the stone
            box(s * 1.36, 2.2, -0.58, 0.08, 2.9, 0.05, WARM)
        with place(s * 1.3, 0.62, -0.34, (-10, s * 24, -s * 8)):
            scallop(0.5, 5, PEARL, SHORE, 0.1, 150)
        for k in range(3):  # water down the inside of the arch
            with live(f"window 1.5 0.66 {1 - 0.33 * k:.2f}"):
                box(s * 1.02, 3.3 - 1.0 * k, -0.84, 0.14, 1.0, 0.3, AQUA.faded(0.35))
        box(s * 1.02, 2.2, -0.84, 0.18, 3.4, 0.24, GLASS)
        egg(s * 1.02, 0.54, -0.84, 0.5, 0.18, 0.5, FOAM)
    with place(0, 5.3, -0.8):
        scallop(0.44, 7, PEARL, FOAM.mix(HAZE, 0.2), 0.14, 170)
    with live("glow 2.6 0.3"):
        ball(0, 5.24, -0.56, 0.17, WARM)
    with live("bob 0 0.05 0  3.4"):
        with place(0, 0.68, 0.06, (0, 0, 0), 1.22):
            lyre()
    with place(0, 2.3, 0):
        orbit(1.24, (AQUA, WARM, AQUA, HAZE, AQUA, WARM), 0.1, 36, 0, 0.5, (8, 0, 0))
    with live("spark 7 9FF0EA"):
        cyl(0, 0.5, 0, 1.2, 0.03, DEEP)


ITEM = ("SM_Lyre_Mythic_Tidebell", lyre)
MEMBERS = (maren, sefa, ondo)
