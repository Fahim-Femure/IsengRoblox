"""Sugar Satellite: three singers whose voices first went out over an amateur's radio, and came back from space sweeter. White
boots, candy stripes, and each of them wears a piece of what flew."""
from people import *
from pieces import *
from stands import plinth

RED, RED2, CANDY = Paint("#DE5A3E"), Paint("#A93E2A"), Paint("#F39A86")
MILK, HONEY, FOIL, FOIL2 = Paint("#FBF4EA"), Paint("#E9C24A"), Paint("#CDCFDA"), Paint("#9FA2B4")
CELL, INKY = Paint("#34406B"), Paint("#2B2A2E")
ROSE, WARM = Paint("#FF6FB5", "n"), Paint("#FFE3B0", "n")
DOME = Paint("#DCEBFF", "g", 0.78)


def gown(b, y0, y1, low, high, a, c, hem):
    """A short dress like a bell, in stripes."""
    skirt(b, y0, y1, low, high, a, n=8, hem=hem, squash=0.92, other=c, start=22.5)


def legs(b, paint, boots=MILK, trim=RED):
    for s in (1, -1):
        leg(b, s, paint, up=(0.52, 0.46), low=(0.44, 0.42))
        x = s * b.hips
        with limb(side(s) + "LowerLeg"):
            box(x, 0.7, 0, 0.56, 0.72, 0.58, boots)
            box(x, 1.04, 0, 0.62, 0.1, 0.64, trim)
        boot(b, s, boots, high=0.36, size=0.94, sole=trim)


def dish(r, paint, back, horn_=ROSE):
    """An aerial, open to +f."""
    for k, share in enumerate((1.0, 0.66)):
        cyl(0, 0, -0.08 * k, r * share, 0.09, paint, "f")
    cyl(0, 0, 0.03, r * 0.82, 0.05, back, "f")
    rod((0, 0, 0), (0, 0, r * 0.9), 0.03, FOIL2)
    with live("glow 1.8 0.5"):
        ball(0, 0, r * 0.92, r * 0.18, horn_)


def pippa():
    """Sings in front. The bow in her hair charges when the sun is out."""
    b = Body(hip=2.0, hips=0.34, knee=1.04, waist=2.26, shoulder=3.38, wide=1.0, elbow=2.7, wrist=2.06, neck=3.66, head=(1.54, 1.5, 1.38), skin="fair")
    hair = Paint("#F0B64E")
    with Model("Pippa") as m:
        skull(b, neck=0.27)
        cap(b, hair, front=0.38, back=-0.5, lift=0.1, round_=0.42)
        eyes(b, apart=0.37, size=(0.27, 0.43), y=-0.08, every=3.5)
        brows(b, hair.dark(0.3), tilt=-6, y=0.26, w=0.34, h=0.07)
        nose(b, w=0.16, h=0.13, y=-0.32)
        mouth(b, "grin", y=-0.5, w=0.48, tint=Paint("#8E2F2F"))
        cheeks(b, CANDY, y=-0.32)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                egg(s * 0.9, y - 0.52, 0.06, 0.66, 0.5, 0.9, hair, (0, 0, s * 26))  # ends that turn up
                box(s * 0.8, y - 0.12, 0.08, 0.16, 0.8, 0.8, hair)
                triangle((s * 0.02, y + 0.84, f + 0.0), (s * 0.78, y + 0.74, f - 0.04), (s * 0.74, y + 0.14, f + 0.02), 0.14, hair)
                # the bow
                with live(f"swing 0 {y + 1.16:.2f} 0  0 0 1  {s * 5} 2.0"):
                    with place(s * 0.16, y + 1.2, 0.02, (-10, s * 14, s * 16)):
                        w = s * 0.72
                        box(w, 0, 0, 1.24, 1.06, 0.1, FOIL)
                        for c in range(3):
                            for r in range(2):
                                box(s * (0.33 + 0.39 * c), 0.24 - 0.48 * r, 0.06, 0.34, 0.42, 0.04, CELL)
                        box(w, 0, -0.06, 1.1, 0.92, 0.04, RED)
                        triangle((s * 0.02, 0, 0), (s * 0.12, 0.5, 0), (s * 0.12, -0.5, 0), 0.16, RED)
            cyl(0, y + 1.18, 0.1, 0.27, 0.3, RED, "f")
            with live("glow 2.0 0.4"):
                cyl(0, y + 1.18, 0.26, 0.17, 0.06, ROSE, "f")
        trunk(b, RED, chest=1.42, belt=1.04, deep=0.8, belt_paint=MILK)
        with limb("UpperTorso"):
            for s in (1, -1):
                egg(s * 0.34, 3.5, 0.3, 0.66, 0.24, 0.5, MILK, (16, 0, s * -18))
            for k in range(3):
                cyl(0, 3.14 - 0.26 * k, 0.42, 0.09, 0.07, MILK, "f")
        gown(b, 1.42, 2.24, 1.28, 0.6, RED, MILK, RED2)
        for s in (1, -1):
            arm(b, s, MILK, hand=MILK, up=(0.5, 0.46), low=(0.42, 0.42), cuff=MILK, upper=b.skin, glove=0.94)
            with limb(side(s) + "UpperArm"):
                egg(s * b.wide, b.shoulder + 0.02, 0, 0.78, 0.56, 0.78, RED)
        legs(b, b.skin)
        m.rig = b.rig()
    return m


def mimi():
    """Sings. She kept the helmet on: in there every note is hers."""
    b = Body(hip=1.84, hips=0.35, knee=0.98, waist=2.06, shoulder=3.12, wide=1.04, elbow=2.48, wrist=1.9, neck=3.4, head=(1.5, 1.44, 1.34), skin="olive")
    hair = Paint("#2B2530")
    with Model("Mimi") as m:
        skull(b, neck=0.27)
        cap(b, hair, front=0.24, back=-0.56, lift=0.08, round_=0.3)
        eyes(b, apart=0.36, size=(0.26, 0.4), y=-0.12, every=4.4)
        nose(b, w=0.15, h=0.12, y=-0.35)
        mouth(b, "smile", y=-0.51, w=0.4, tint=Paint("#8E2F49"))
        cheeks(b, CANDY, y=-0.35)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            box(0, y + 0.26, f + 0.05, 1.42, 0.3, 0.12, hair)
            for s in (1, -1):
                box(s * 0.8, y - 0.16, 0.2, 0.16, 0.92, 0.9, hair)
                triangle((s * 0.74, y - 0.3, f - 0.04), (s * 0.84, y - 0.62, f - 0.04), (s * 0.5, y - 0.62, f + 0.04), 0.12, hair)
            # the glass, and the aerial on top
            egg(0, y + 0.04, 0, 2.7, 2.6, 2.6, DOME)
            cyl(0, y - 1.02, 0, 0.98, 0.18, RED)
            cyl(0, y + 1.32, 0, 0.26, 0.12, FOIL)
            rod((0, y + 1.34, 0), (0, y + 1.98, 0), 0.035, FOIL2)
            with live("window 1.2 0.5 0"):
                ball(0, y + 2.04, 0, 0.13, ROSE)
            cyl(0, y + 1.64, 0, 0.24, 0.05, FOIL)
            for s in (1, -1):
                with place(s * 1.3, y, 0, (0, s * 90, 0)):
                    cyl(0, 0, 0, 0.26, 0.14, RED, "f")
                    cyl(0, 0, 0.08, 0.15, 0.06, MILK, "f")
        trunk(b, MILK, chest=1.46, belt=1.1, deep=0.84, belt_paint=RED)
        with limb("UpperTorso"):
            # a cape with stars in it
            with live("swing 0 3.3 -0.4  1 0 0  6 2.6"):
                with place(0, 3.34, -0.44, (10, 0, 0)):
                    cloak(1.5, 2.7, 1.3, HONEY, 5, 0.4, 0.1, HONEY.dark(0.16))
                    for k, (u, v) in enumerate(((-0.6, -0.5), (0.66, -0.56), (0.0, -1.0))):
                        box(u, v, -0.07, 0.12, 0.12, 0.03, MILK, (0, 0, 45))
            for s in (1, -1):
                egg(s * 0.94, 3.24, 0, 0.9, 0.36, 1.1, HONEY, (0, 0, -s * 20))
            box(0, 2.78, 0.44, 0.64, 0.46, 0.08, FOIL)  # a radio on her chest
            with live("glow 1.6 0.4"):
                box(-0.14, 2.86, 0.49, 0.26, 0.16, 0.03, WARM)
            cyl(0.18, 2.86, 0.49, 0.08, 0.05, RED, "f")
            for k in range(3):
                box(0, 2.73 - 0.07 * k, 0.49, 0.5, 0.03, 0.03, FOIL2)
        gown(b, 1.3, 2.04, 1.2, 0.62, MILK, CANDY, RED)
        for s in (1, -1):
            arm(b, s, MILK, hand=RED, up=(0.52, 0.48), low=(0.46, 0.48), cuff=RED)
        legs(b, MILK, FOIL, RED)
        m.rig = b.rig()
    return m


def nova():
    """Sings. Two small moons have been going round her hair since the first broadcast."""
    b = Body(hip=2.14, hips=0.34, knee=1.1, waist=2.4, shoulder=3.52, wide=1.0, elbow=2.84, wrist=2.18, neck=3.8, head=(1.46, 1.48, 1.34), skin="dark")
    hair = Paint("#E2735A")
    with Model("Nova") as m:
        skull(b, neck=0.26)
        cap(b, hair, front=0.38, back=-0.4, lift=0.06, round_=0)
        eyes(b, apart=0.35, size=(0.24, 0.38), y=-0.07, every=3.9)
        brows(b, Paint("#3A2420"), tilt=-4, y=0.24, w=0.34, h=0.07, lift=0.04)
        nose(b, w=0.18, h=0.15, y=-0.3)
        mouth(b, "smile", y=-0.5, w=0.46, tint=Paint("#8E2F2F"))
        y, f = b.face_y, b.face_f
        with limb("Head"):
            # hair wound up like sugar
            for k, (r, v) in enumerate(((0.96, 0.86), (0.84, 1.16), (0.68, 1.46), (0.5, 1.74), (0.32, 2.0))):
                egg(0.03 * (-1) ** k, y + v, -0.06, 2 * r, 0.5, 1.9 * r, hair if k % 2 == 0 else hair.light(0.2), (0, 0, 9 * (-1) ** k))
            egg(0.05, y + 2.24, -0.06, 0.34, 0.4, 0.34, hair, (0, 0, -16))
            box(0, y + 0.52, f + 0.02, 1.5, 0.14, 0.1, MILK)
            for s in (1, -1):  # dishes for earrings
                with place(s * 0.98, y - 0.64, 0.02, (-8, s * 22, 0)):
                    dish(0.34, FOIL, MILK)
            with place(0, y + 1.3, -0.06, (14, 0, -10)):
                ring(0, 0, 0, 1.5, 0.025, FOIL2, "y", 12)
                with live("spin 0 0 0  0 1 0  64"):
                    for a in (0, 180):  # the moons: a body and two sails
                        with place(0, 0, 0, (0, a, 0)):
                            with place(0, 0, 1.5, (0, 0, 20)):
                                ball(0, 0, 0, 0.17, MILK if a else RED)
                                for s in (1, -1):
                                    box(s * 0.32, 0, 0, 0.36, 0.22, 0.04, CELL)
                                with live("window 1.4 0.5 " + ("0" if a else "0.5")):
                                    ball(0, 0.2, 0, 0.06, ROSE)
        trunk(b, HONEY, chest=1.44, belt=1.02, deep=0.8, belt_paint=RED)
        with limb("UpperTorso"):
            box(0, 3.5, 0.16, 1.16, 0.28, 0.72, MILK)
            with place(0, 2.96, 0.42):
                cyl(0, 0, 0, 0.3, 0.05, RED, "f")
                bar((-0.46, -0.16, 0.03), (0.46, 0.16, 0.03), 0.07, 0.04, MILK, up=(0, 0, 1))
        gown(b, 1.52, 2.36, 1.26, 0.58, HONEY, RED, MILK)
        for s in (1, -1):
            arm(b, s, HONEY, hand=MILK, up=(0.5, 0.48), low=(0.48, 0.84), cuff=MILK)
        legs(b, MILK, MILK, HONEY)
        m.rig = b.rig()
    return m


def mic(stand=True):
    """What they sell: a microphone with a ring and an aerial, on a candy cane."""
    at = 2.3 if stand else 0.0
    with place(0, at, 0, (0, 0, 0)):
        cyl(0, 0.34, 0, 0.17, 0.6, RED)
        cyl(0, 0.52, 0, 0.2, 0.08, MILK)
        cyl(0, 0.2, 0, 0.185, 0.08, MILK)
        cyl(0, 0.7, 0, 0.3, 0.14, FOIL)
        ball(0, 1.0, 0, 0.42, FOIL)
        for h in (-0.16, 0.0, 0.16):
            cyl(0, 1.0 + h, 0, math.sqrt(0.42 ** 2 - h * h) + 0.008, 0.035, FOIL2)
        for a in (0, 60, 120):
            cyl(0, 1.0, 0, 0.428, 0.03, FOIL2, "u", (0, a, 0))
        rod((0, 1.4, 0), (0.1, 1.84, 0), 0.03, FOIL2)
        with live("window 1.2 0.5 0"):
            ball(0.11, 1.88, 0, 0.09, WARM)
        with place(0, 1.0, 0, (16, 0, -20)):
            with live("glow 2.2 0.35"):
                ring(0, 0, 0, 0.78, 0.05, ROSE, "y", 16)
            ring(0, 0, 0, 0.9, 0.025, FOIL, "y", 16, flat=0.03)
            with live("spin 0 0 0  0 1 0  80"):
                ball(0.84, 0, 0, 0.12, HONEY)
    if stand:
        cyl(0, 0.07, 0, 0.66, 0.14, RED)
        cyl(0, 0.17, 0, 0.5, 0.08, MILK)
        for k in range(9):
            cyl(0, 0.3 + 0.24 * k, 0, 0.085, 0.13, RED if k % 2 else MILK)
            cyl(0, 0.42 + 0.24 * k, 0, 0.085, 0.13, MILK if k % 2 else RED)


def display():
    plinth(RED, RED2, MILK)
    # a small planet made of sugar, with candy on it
    egg(0, 0.82, 0, 2.3, 0.8, 2.3, CANDY)
    for k, (a, r, tint) in enumerate(((20, 0.84, HONEY), (80, 0.9, MILK), (150, 0.8, RED), (215, 0.88, HONEY), (290, 0.86, MILK), (335, 0.5, RED))):
        t = math.radians(a)
        h = 0.82 + 0.4 * math.sqrt(max(0, 1 - (r / 1.15) ** 2))
        egg(r * math.sin(t), h, r * math.cos(t), 0.26, 0.24, 0.26, tint)
    with place(0, 1.1, 0, scale=0.86):
        mic()
    with place(0, 2.3, 0, (0, 0, 14)):  # what it sent up is still there
        with live("spin 0 0 0  0 1 0  44"):
            for a in (0, 180):
                with place(0, 0, 0, (0, a, 0)):
                    with place(0, 0, 1.24):
                        box(0, 0, 0, 0.26, 0.26, 0.3, FOIL)
                        for s in (1, -1):
                            box(s * 0.42, 0, 0, 0.48, 0.3, 0.04, CELL)
                            box(s * 0.42, 0, 0.0, 0.04, 0.32, 0.06, FOIL)
                        with live("window 1.0 0.5 0"):
                            ball(0, 0.2, 0, 0.07, ROSE)
    with place(-0.86, 1.34, 0.3, (-34, -30, 0)):
        dish(0.44, FOIL, MILK)


ITEM = ("SM_Mic_Epic_SugarSatellite", mic)
MEMBERS = (pippa, mimi, nova)
