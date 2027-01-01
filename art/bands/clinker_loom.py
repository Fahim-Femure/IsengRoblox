"""Clinker Loom: foundry workers who beat their rhythm out of an old furnace. They wear the foundry: iron shoulders, a chain
for a scarf, a stove for a back pack. What glows is the fire in it."""
from people import *
from stands import plinth

RUST, IRON, DARK = Paint("#B4532E"), Paint("#66616D"), Paint("#26242A")
LEATHER, TAN = Paint("#7C4327"), Paint("#BE7E4C")
EMBER, HOT = Paint("#FFA02E", "n"), Paint("#FFD884", "n")
STEEL, LINEN = Paint("#AAA5AF"), Paint("#D9BB8C")


def tarn():
    """Sings. All shoulders: a wedge that stands on its point."""
    b = Body(hip=1.9, hips=0.4, shoulder=3.46, wide=1.34, elbow=2.72, wrist=1.96, neck=3.84, head=(1.44, 1.46, 1.34), skin="brown")
    with Model("Tarn") as m:
        skull(b, neck=0, back=True)
        eyes(b, apart=0.33, size=(0.18, 0.28), y=0.02, every=4.3)
        brows(b, DARK, tilt=10, y=0.27, w=0.42, h=0.14)
        nose(b, w=0.27, h=0.25, y=-0.17)
        y, f = b.face_y, b.face_f
        with limb("Head"):  # a full beard, cut square, and the mouth in it
            plate([(-0.75, 0.12), (-0.52, -0.14), (0.52, -0.14), (0.75, 0.12), (0.68, -0.62), (0.3, -0.9), (-0.3, -0.9), (-0.68, -0.62)], 0.36, DARK, 0, y - 0.2, f - 0.1)
            for s in (1, -1):
                box(s * 0.7, y - 0.2, 0.1, 0.18, 0.9, 0.8, DARK)
        mouth(b, "grin", y=-0.46, w=0.4, f=f + 0.06)
        with limb("Head"):
            # the welding mask, pushed up on his head, with the fire still in its window
            with place(0, y + 0.72, 0.1, (-40, 0, 0)):
                taper(0, 0.06, 0.56, 1.3, (1.16, 0.24), (1.5, 0.24), IRON)
                for s in (1, -1):
                    box(s * 0.72, 0.1, 0.16, 0.14, 1.0, 0.86, IRON.dark(0.15), (0, 0, s * -7))
                box(0, 0.66, 0.1, 1.5, 0.2, 1.0, IRON.dark(0.15))
                box(0, 0.24, 0.69, 0.98, 0.44, 0.08, DARK)
                with live("glow 2.4 0.35"):
                    box(0, 0.24, 0.73, 0.78, 0.26, 0.06, EMBER)
                box(0, -0.3, 0.69, 0.9, 0.12, 0.05, RUST)
            for s in (1, -1):
                cyl(s * 0.8, y + 0.36, 0, 0.19, 0.16, AMBER.dark(0.15), "u")
            box(0, y + 0.3, -0.06, 1.5, 0.2, 1.3, DARK)  # its strap
        trunk(b, GRAPHITE, chest=2.1, belt=1.2, deep=0.96, belt_paint=LEATHER)
        with limb("UpperTorso"):
            # the leather apron: a bib and its straps
            box(0, 2.66, 0.52, 1.16, 1.1, 0.12, LEATHER)
            for s in (1, -1):
                bar((s * 0.46, 3.16, 0.54), (s * 0.66, 3.66, 0.3), 0.2, 0.1, LEATHER.dark(), up=(0, 0.4, 1))
            # the chain he wears for a scarf
            chain([(-0.84, 3.62, 0.5), (-0.46, 3.3, 0.66), (0, 3.18, 0.72), (0.46, 3.3, 0.66), (0.84, 3.62, 0.5)], 0.4, STEEL, DARK)
            chain([(0.36, 3.12, 0.72), (0.4, 2.44, 0.74)], 0.36, STEEL, DARK)
        with limb("LowerTorso"):
            taper(0, 1.5, 0.56, 1.24, (1.66, 0.12), (1.34, 0.12), LEATHER, (-5, 0, 0))
            box(0, b.waist, 0.58, 1.3, 0.2, 0.12, LEATHER.dark(0.35))
            box(-0.1, b.waist, 0.65, 0.34, 0.3, 0.08, STEEL)
            for u, v, r in ((-0.5, 1.26, 0.08), (0.42, 1.5, 0.06), (0.58, 1.1, 0.07)):  # sparks that burned through
                with live(f"glow {1.7 + u:.1f} 0.5"):
                    cyl(u, v, 0.56 + (1.9 - v) * 0.09, r, 0.1, EMBER, "f")
        for s in (1, -1):
            arm(b, s, GRAPHITE, hand=LEATHER, up=(0.66, 0.62), low=(0.62, 0.8), cuff=TAN, glove=1.16)
            with limb(side(s) + "UpperArm"):  # iron plates on each shoulder
                with place(s * (b.wide + 0.08), b.shoulder + 0.2, 0, (0, 0, -s * 22)):
                    for k, (w, lift, tint) in enumerate(((0.92, 0.3, IRON), (1.12, 0.1, RUST), (1.24, -0.12, IRON))):
                        taper(s * 0.05 * k, lift, 0, 0.24, (w, 1.0 + 0.06 * k), (w - 0.16, 1.0 + 0.06 * k), tint)
            with limb(side(s) + "LowerArm"):
                box(s * b.wide, 2.42, 0, 0.84, 0.1, 0.92, RUST)
            leg(b, s, CHARCOAL, up=(0.74, 0.66), low=(0.64, 0.72))
            boot(b, s, LEATHER.dark(0.2), high=0.66, size=1.08, toe=IRON)
        m.rig = b.rig()
    return m


def hob():
    """Plays the drums. A barrel on two short legs, with the stove on his back."""
    b = Body(hip=1.42, hips=0.54, knee=0.82, waist=1.66, shoulder=2.98, wide=1.36, elbow=2.34, wrist=1.66, neck=3.3, head=(1.6, 1.4, 1.46), skin="fair")
    with Model("Hob") as m:
        skull(b, neck=0)
        eyes(b, apart=0.33, size=(0.17, 0.25), y=0.0, every=5.2)
        brows(b, RUST, tilt=14, y=0.22, w=0.46, h=0.17)
        nose(b, w=0.38, h=0.32, d=0.4, y=-0.16, tint=Paint("#E8997A"))
        y, f = b.face_y, b.face_f
        with limb("Head"):
            # a moustache like two brushes, and a beard that parts
            for s in (1, -1):
                spike((s * 0.02, y - 0.3, f + 0.1), (s * 1.0, y - 0.1, f - 0.02), 0.36, 0.24, RUST)
                with mirrored(s < 0):
                    plate([(0, 0), (0.7, 0.16), (0.78, -0.3), (0.36, -0.92), (0.05, -0.56)], 0.42, RUST.dark(0.14), 0, y - 0.34, f - 0.14)
                box(s * 0.8, y - 0.1, 0.06, 0.14, 0.72, 0.66, RUST.dark(0.14))
            # his hard hat and its lamp
            cyl(0, y + 0.46, 0.08, 1.08, 0.12, AMBER.dark(0.22))
            egg(0, y + 0.46, 0, 2.02, 1.36, 1.96, AMBER)
            box(0, y + 0.88, 0, 0.32, 0.58, 1.6, AMBER.light(0.25))
            cyl(0, y + 0.72, 0.92, 0.27, 0.22, IRON, "f")
            with live("glow 5.3 0.2"):
                cyl(0, y + 0.72, 1.02, 0.19, 0.08, HOT, "f")
        with limb("UpperTorso"):
            soft(0, 2.38, 0.0, 2.0, 1.4, 1.5, 0.5, RUST)
            for s in (1, -1):  # braces
                box(s * 0.56, 2.42, 0.77, 0.22, 1.36, 0.08, LEATHER.dark())
                cyl(s * 0.56, 2.82, 0.82, 0.13, 0.06, STEEL, "f")
            # the stove on his back: a round iron pot with its doors, and a pipe over his shoulder
            cyl(0, 2.46, -1.2, 0.86, 1.5, IRON)
            cyl(0, 3.28, -1.2, 0.95, 0.16, DARK)
            cyl(0, 1.7, -1.2, 0.95, 0.16, DARK)
            for turned, k in ((180, 1.0), (74, 0.7), (-74, 0.7)):
                with place(0, 2.44, -1.2, (0, turned, 0)):
                    box(0, 0, 0.85, 0.86 * k, 0.84, 0.12, DARK)
                    with live("glow 1.3 0.4"):
                        box(0, 0, 0.9, 0.64 * k, 0.6, 0.06, EMBER)
                    for q in (-1, 1):
                        box(q * 0.12 * k, 0, 0.93, 0.07, 0.64, 0.06, DARK)
            rod((0.6, 3.3, -1.24), (0.6, 5.0, -1.24), 0.24, IRON)
            rod((0.6, 4.95, -1.24), (0.78, 5.5, -1.5), 0.24, IRON)
            cyl(0.6, 3.95, -1.24, 0.31, 0.12, RUST)
            cyl(0.6, 4.72, -1.24, 0.31, 0.12, RUST)
            with live("smoke 8"):
                rod((0.77, 5.46, -1.48), (0.82, 5.62, -1.56), 0.32, DARK)
        with limb("LowerTorso"):
            soft(0, 1.56, 0, 1.96, 0.4, 1.46, 0.46, CHARCOAL)
            box(0, 1.72, 0.76, 0.46, 0.34, 0.1, STEEL)
            box(0, 1.72, 0.81, 0.26, 0.16, 0.06, DARK)
        for s in (1, -1):
            arm(b, s, LINEN, up=(0.82, 0.76), low=(0.66, 0.6), bare=True, glove=1.24)
            with limb(side(s) + "UpperArm"):
                box(s * b.wide, b.elbow + 0.1, 0, 0.92, 0.28, 0.94, LINEN.dark(0.16))  # rolled up
            with limb(side(s) + "LowerArm"):
                box(s * b.wide, b.wrist + 0.1, 0, 0.74, 0.26, 0.8, LEATHER.dark())
            leg(b, s, CHARCOAL, up=(0.9, 0.84), low=(0.84, 0.9))
            boot(b, s, LEATHER.dark(0.25), high=0.5, size=1.2, toe=IRON)
        sticks(b, IRON, EMBER, 1.24)  # two pokers, still hot
        m.rig = b.rig()
    return m


def sable():
    """Plays the bass. Tall and narrow, with a braid of steel rope that still glows at its end."""
    b = Body(hip=2.24, hips=0.37, knee=1.18, waist=2.44, shoulder=3.6, wide=0.98, elbow=2.9, wrist=2.22, neck=3.84, head=(1.46, 1.5, 1.36), skin="deep")
    hair, shine = Paint("#8D8894"), Paint("#B8B3BE")
    with Model("Sable") as m:
        skull(b, back=False)
        eyes(b, apart=0.35, size=(0.22, 0.36), y=-0.06, every=3.7)
        brows(b, DARK, tilt=10, y=0.23, w=0.36, h=0.08)
        nose(b, w=0.18, h=0.18, y=-0.27)
        mouth(b, "side", y=-0.49, w=0.44, tint=Paint("#3A1717"))
        y, f = b.face_y, b.face_f
        with limb("Head"):
            # steel hair, pulled back hard, under a rust-red band
            egg(0, y + 0.3, -0.18, 1.74, 1.5, 1.6, hair)
            for s in (1, -1):
                box(s * 0.74, y + 0.02, -0.16, 0.14, 0.7, 0.5, hair)
            box(0, y + 0.47, 0.02, 1.64, 0.26, 1.46, RUST)
            # her goggles, up on the band
            for s in (1, -1):
                cyl(s * 0.34, y + 0.52, 0.76, 0.32, 0.2, TAN, "f")
                cyl(s * 0.34, y + 0.52, 0.86, 0.24, 0.06, AMBER, "f")
                box(s * 0.34 - 0.06, y + 0.59, 0.89, 0.08, 0.16, 0.03, WHITE, (0, 0, -28))
            # the knot, and the braid that comes forward over her shoulder
            egg(0.3, y + 0.96, -0.5, 0.86, 0.72, 0.84, hair)
            pts = smooth([(0.6, y + 0.86, -0.5), (1.04, y + 0.3, -0.24), (0.98, y - 0.6, 0.16), (0.8, y - 1.2, 0.56), (0.72, y - 2.0, 0.74)], 3)
            with live(f"swing 0.6 {y + 0.8:.2f} -0.4  0 0 1  3 2.6"):
                for k, p in enumerate(pts[:-1]):
                    w = 0.58 - 0.016 * k
                    egg(p[0] + (0.1 if k % 2 else -0.1), p[1], p[2] + (0.03 if k % 2 else 0), w * 0.78, w * 1.02, w * 0.74, hair if k % 2 else shine, (0, 0, 38 if k % 2 else -38))
                p = pts[-1]
                cyl(p[0], p[1] + 0.1, p[2], 0.19, 0.18, RUST)
            with live("glow 1.9 0.3"):
                spike((p[0], p[1], p[2]), (p[0] + 0.02, p[1] - 0.56, p[2] + 0.02), 0.34, 0.24, EMBER)
        # a top with two straps; the overalls are tied round her waist by the sleeves
        with limb("UpperTorso"):
            taper(0, 3.0, 0, 1.2, (1.04, 0.78), (1.44, 0.78), CREAM)
            box(0, 3.66, 0, 1.24, 0.22, 0.7, b.skin)
            for s in (1, -1):
                box(s * 0.46, 3.7, 0.0, 0.18, 0.22, 0.8, CREAM)
            box(-0.3, 3.0, 0.4, 0.42, 0.3, 0.06, Paint("#CDB792"), (0, 0, 12))  # soot
        with limb("LowerTorso"):
            box(0, 2.3, 0, 1.2, 0.46, 0.86, IRON)
            box(0, 2.44, 0, 1.24, 0.24, 0.92, IRON.dark(0.25))
            for s in (1, -1):
                bar((s * 0.1, 2.44, 0.52), (s * 0.36, 1.56, 0.6), 0.3, 0.14, IRON.light(0.16), up=(0, 0, 1))
            box(0, 2.44, 0.52, 0.34, 0.3, 0.2, IRON.light(0.16))
            box(-0.7, 1.96, 0.1, 0.12, 0.9, 0.22, STEEL, (4, 0, 0))  # the wrench on her hip
            box(-0.7, 2.46, 0.1, 0.13, 0.28, 0.46, STEEL, (4, 0, 0))
        arm(b, 1, b.skin, hand=LEATHER, up=(0.5, 0.46), low=(0.6, 0.84), glove=1.2, cuff=TAN)
        with limb("LeftLowerArm"):  # one long gauntlet
            taper(b.wide, b.elbow - 0.3, 0, 0.66, (0.86, 0.9), (0.68, 0.9), LEATHER)
            box(b.wide, b.elbow - 0.22, 0, 0.82, 0.1, 0.94, STEEL)
        arm(b, -1, b.skin, up=(0.5, 0.46), low=(0.46, 0.42))
        with limb("RightLowerArm"):
            box(-b.wide, b.wrist + 0.14, 0, 0.52, 0.22, 0.56, RUST)
        for s in (1, -1):
            leg(b, s, IRON, up=(0.66, 0.56), low=(0.56, 0.78), hem=IRON.dark(0.25))
            with limb(side(s) + "LowerLeg"):
                box(s * b.hips, b.knee - 0.04, 0.3, 0.52, 0.44, 0.24, RUST)
            boot(b, s, RUST, high=0.4, size=0.98, sole=DARK, lift=0.06)
        m.rig = b.rig()
    return m


def cog():
    """Plays the guitar. Small and pointed: sparks for hair, and a welding jacket two sizes too large."""
    b = Body(hip=1.5, hips=0.34, knee=0.86, waist=1.74, shoulder=2.8, wide=1.04, elbow=2.2, wrist=1.6, neck=3.04, head=(1.6, 1.46, 1.42), skin="tan")
    with Model("Cog") as m:
        skull(b, neck=0, ears=False)
        cap(b, DARK, front=0.42, back=-0.2, lift=0.14, sides=False, round_=0)
        eyes(b, apart=0.38, size=(0.26, 0.42), y=-0.06, every=3.1)
        brows(b, DARK, tilt=12, y=0.3, w=0.38, h=0.11, lift=0.07)
        nose(b, w=0.16, h=0.15, y=-0.3)
        mouth(b, "grin", y=-0.49, w=0.42)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            box(0.52, y - 0.34, f - 0.02, 0.26, 0.1, 0.08, IRON, (0, 0, 24))  # a smear of soot
            # hair that flies like sparks: dark at the root, glowing at the tips
            locks = [(-0.66, 0.1, -58, 1.06), (-0.38, 0.3, -32, 1.34), (-0.05, 0.16, -9, 1.6), (0.28, 0.34, 15, 1.34), (0.6, 0.08, 42, 1.14),
                     (-0.5, -0.42, -44, 1.14), (-0.12, -0.44, -14, 1.44), (0.3, -0.4, 24, 1.4)]
            for k, (u, g, a, h) in enumerate(locks):
                with place(u, y + 0.66, g, (-16 if g > 0 else 22, 0, -a)):
                    with live(f"glow {1.2 + 0.23 * k:.2f} 0.35"):
                        spike((0, 0.1, 0), (0, h, 0), 0.44, 0.2, EMBER if k % 3 else HOT)
                    spike((0, 0, 0.03), (0, h * 0.74, 0.03), 0.62, 0.36, DARK)
            for k, (u, drop) in enumerate(((-0.5, 0.36), (-0.06, 0.5), (0.4, 0.38))):  # and over the forehead
                triangle((u - 0.32, y + 0.5, f + 0.05), (u + 0.32, y + 0.5, f + 0.05), (u + 0.16, y + 0.58 - drop, f + 0.07), 0.14, DARK)
            # ear defenders, as large as speakers
            ring(0, y + 0.02, -0.1, 0.98, 0.08, RUST, "f", 7, arc=(0, 180))
            for s in (1, -1):
                cyl(s * 0.92, y - 0.04, -0.06, 0.46, 0.28, RUST, "u")
                cyl(s * 1.1, y - 0.04, -0.06, 0.33, 0.1, IRON, "u")
                cyl(s * 1.16, y - 0.04, -0.06, 0.14, 0.06, AMBER, "u")
        # the jacket: a collar up to the chin, sleeves over the hands
        trunk(b, TAN, chest=1.66, belt=1.86, deep=1.14, belt_paint=TAN.dark(0.3), top=0.2)
        with limb("UpperTorso"):
            for a in (-100, -28, 28, 100):
                with place(0, 3.06, 0, (0, a, 0)):
                    box(0, 0.06, 0.74, 0.74, 0.5, 0.14, TAN.dark(0.14), (16, 0, 0))
            box(0, 2.42, 0.58, 0.13, 1.2, 0.12, DARK)
            for s in (1, -1):
                box(s * 0.5, 2.5, 0.58, 0.46, 0.42, 0.1, TAN.dark(0.22))
            box(0, 1.88, 0.0, 1.92, 0.14, 1.2, AMBER)
        for s in (1, -1):
            arm(b, s, TAN, up=(0.72, 0.7), low=(0.72, 0.84), cuff=TAN.dark(0.25), glove=0.86)
            with limb(side(s) + "UpperArm"):  # a cog wheel on each shoulder
                with place(s * (b.wide + 0.14), b.shoulder + 0.3, 0, (0, 0, -s * 32)):
                    cyl(0, 0, 0, 0.5, 0.18, IRON)
                    for k in range(3):
                        box(0, 0, 0, 0.24, 0.17, 1.28, IRON, (0, 60 * k, 0))
                    cyl(0, 0.07, 0, 0.19, 0.16, AMBER)
            leg(b, s, CHARCOAL, up=(0.6, 0.54), low=(0.54, 0.5))
            boot(b, s, RUST, high=0.56, size=1.06, toe=RUST.light(0.15))
        m.rig = b.rig()
    return m


def snare(stand=True):
    """What they sell: a snare that is a crucible. Chains for hoops, and the melt shows through its seam."""
    at = 1.5 if stand else 0.0
    cyl(0, at + 0.36, 0, 0.92, 0.72, IRON)
    cyl(0, at + 0.06, 0, 0.97, 0.12, DARK)
    cyl(0, at + 0.68, 0, 0.97, 0.12, DARK)
    with live("glow 2.0 0.35"):
        cyl(0, at + 0.37, 0, 0.94, 0.09, EMBER)
    for k in range(8):  # its hoop is a chain
        a = math.radians(45 * k + 22.5)
        with place(math.sin(a) * 1.0, at + 0.68, math.cos(a) * 1.0, (0, 45 * k + 22.5, 0)):
            cyl(0, 0, 0, 0.17, 0.1, STEEL, "f")
            cyl(0, 0, 0.01, 0.085, 0.11, DARK, "f")
        a = math.radians(45 * k)
        with place(math.sin(a) * 1.0, at + 0.68, math.cos(a) * 1.0, (0, 45 * k, 0)):
            box(0, 0, 0, 0.52, 0.12, 0.1, STEEL.dark(0.2))
            box(0, -0.34, -0.03, 0.14, 0.46, 0.12, RUST)
    cyl(0, at + 0.75, 0, 0.84, 0.05, Paint("#4A3A36"))  # the skin: a crust that cracks
    with live("glow 2.0 0.35"):
        for a, r0, r1 in ((10, 0.0, 0.7), (75, 0.06, 0.58), (140, 0.0, 0.74), (205, 0.1, 0.6), (290, 0.0, 0.66)):
            s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
            bar((s * r0, at + 0.775, c * r0), (s * r1, at + 0.775, c * r1), 0.07, 0.03, EMBER, up=(0, 1, 0))
        cyl(0, at + 0.775, 0, 0.16, 0.035, HOT)
    if stand:
        rod((0, 0.5, 0), (0, at, 0), 0.07, STEEL)
        cyl(0, 0.94, 0, 0.13, 0.16, RUST)
        for k in range(3):
            a = math.radians(120 * k + 60)
            s, c = math.sin(a), math.cos(a)
            rod((s * 0.06, 0.62, c * 0.06), (s * 0.78, 0.06, c * 0.78), 0.05, STEEL)
            cyl(s * 0.78, 0.05, c * 0.78, 0.1, 0.1, DARK)
            rod((s * 0.04, at - 0.34, c * 0.04), (s * 0.66, at - 0.02, c * 0.66), 0.05, STEEL)


def display():
    plinth(RUST.dark(0.22), DARK, Paint("#4E2A1E"))
    for k in range(8):  # fire bricks along the edge, clinker and coals inside
        a = 45 * k + 22.5
        with place(0, 0.9, 0, (0, a, 0)):
            box(0, 0.06, 1.16, 0.62, 0.2, 0.26, RUST.dark(0.34 if k % 2 else 0.2))
    for u, f, s, r in ((0.5, 0.4, 0.34, 20), (-0.6, 0.3, 0.3, 50), (0.3, -0.66, 0.36, 10), (-0.46, -0.5, 0.4, 35), (0.84, -0.14, 0.26, 60), (-0.9, -0.1, 0.24, 15)):
        box(u, 0.94, f, s, s * 0.8, s, DARK.light(0.06), (12, r, 8))
    for k, (u, f, s, r) in enumerate(((0.06, 0.66, 0.38, 30), (-0.2, -0.2, 0.42, 10), (0.68, 0.06, 0.32, 45), (-0.8, 0.5, 0.28, 5))):
        with live(f"glow {1.6 + 0.3 * k:.1f} 0.45"):
            box(u, 0.94, f, s, s * 0.6, s, EMBER, (6, r, 5))
    with place(0, 0.94, 0, scale=1.16):
        snare()


ITEM = ("SM_Snare_Epic_ClinkerLoom", snare)
MEMBERS = (tarn, hob, sable, cog)
