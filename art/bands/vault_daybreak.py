"""Vault Daybreak: two disc jockeys who play in an old bank vault and always stop at dawn. One of them is the door, the other
one is what is behind it at six in the morning."""
from people import *
from pieces import *
from stands import plinth

SEA, SEA2, DARK, DARK2 = Paint("#2E8C86"), Paint("#1F6562"), Paint("#2B2A2E"), Paint("#45434A")
STEEL_, STEEL2, BRASS = Paint("#AEB0BA"), Paint("#7D808C"), Paint("#D9A54E")
DAWN, DAWN2, DAWN3, PAPER = Paint("#E9C24A"), Paint("#F0944A"), Paint("#E8705A"), Paint("#FAF6EF")


def door(R, turning=True):
    """The round door of a vault, seen from the front: bolts, and a wheel that is never quite shut."""
    cyl(0, 0, 0, R, 0.3, STEEL2, "f")
    cyl(0, 0, 0.1, R * 0.88, 0.2, STEEL_, "f")
    cyl(0, 0, 0.16, R * 0.66, 0.14, SEA, "f")
    for k in range(8):
        a = math.tau * (k + 0.5) / 8
        cyl(R * 0.77 * math.sin(a), R * 0.77 * math.cos(a), 0.22, R * 0.07, 0.08, BRASS, "f")
        if k % 2:
            with place(0, 0, -0.02, (0, 0, -math.degrees(a))):
                box(0, R * 1.04, 0, R * 0.2, R * 0.24, 0.18, STEEL_)
    with live("swing 0 0 0  0 0 1  50 4.2"):
        cyl(0, 0, 0.3, R * 0.13, 0.24, BRASS, "f")
        for k in range(3):
            box(0, 0, 0.34, R * 0.92, R * 0.07, 0.07, BRASS, (0, 0, 60 * k))
        for k in range(6):
            a = math.tau * k / 6
            ball(R * 0.46 * math.cos(a), R * 0.46 * math.sin(a), 0.34, R * 0.075, BRASS)


def record(r, label):
    cyl(0, 0, 0, r, 0.05, DARK, "f")
    cyl(0, 0, 0.01, r * 0.4, 0.05, label, "f")
    cyl(0, 0, 0.02, r * 0.09, 0.05, PAPER, "f")


def zev():
    """Plays the synthesizer. He has the combination, but not the time."""
    b = Body(hip=1.96, hips=0.44, knee=1.02, waist=2.2, shoulder=3.5, wide=1.28, elbow=2.76, wrist=2.02, neck=3.8, head=(1.5, 1.46, 1.36), skin="deep")
    with Model("Zev") as m:
        skull(b, neck=0, back=False, ears=False)
        eyes(b, apart=0.35, size=(0.21, 0.3), y=-0.04, lid=0.4, every=5.4)
        brows(b, INK, tilt=5, y=0.22, w=0.4, h=0.1)
        nose(b, w=0.24, h=0.18, y=-0.26)
        mouth(b, "side", y=-0.48, w=0.46)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            # a hood, and the headphones over it
            soft(0, y + 0.12, -0.24, 1.84, 1.56, 1.56, 0.5, SEA)
            egg(0, y + 0.88, -0.24, 1.78, 0.62, 1.52, SEA)
            box(0, y + 0.66, f - 0.14, 1.56, 0.28, 0.32, SEA2)
            for s in (1, -1):
                box(s * 0.84, y - 0.02, f - 0.14, 0.2, 1.2, 0.3, SEA2)
                cyl(s * 1.02, y - 0.02, -0.1, 0.46, 0.3, DARK, "u")
                cyl(s * 1.18, y - 0.02, -0.1, 0.36, 0.08, DAWN, "u")
                cyl(s * 1.2, y - 0.02, -0.1, 0.16, 0.08, DARK, "u")
            hose([(-1.04, y + 0.3, -0.1), (-0.86, y + 1.06, -0.1), (-0.3, y + 1.36, -0.1), (0.3, y + 1.36, -0.1), (0.86, y + 1.06, -0.1), (1.04, y + 0.3, -0.1)], 0.1, DARK, False)
        trunk(b, SEA, chest=1.98, belt=1.56, deep=1.02, belt_paint=SEA2)
        with limb("UpperTorso"):
            soft(0, 3.72, -0.06, 1.6, 0.3, 1.24, 0.5, SEA2)
            box(0, 2.5, 0.54, 1.1, 0.46, 0.08, SEA2)
            with place(0, 3.06, 0.53):
                record(0.34, DAWN)
            for s in (1, -1):
                bar((s * 0.76, 3.7, 0.44), (s * 0.68, 2.5, 0.56), 0.18, 0.08, DARK)
                rod((s * 0.22, 3.5, 0.56), (s * 0.24, 2.96, 0.6), 0.03, PAPER)
            with place(0, 3.86, -0.98, (0, 180, 0)):  # its wheel to who walks behind him
                door(1.86)
        with limb("LowerTorso"):
            box(0, 1.94, 0, 1.6, 0.36, 1.04, SEA)
            hose([(0.5, 2.1, 0.54), (0.7, 1.7, 0.66), (0.86, 2.0, 0.5)], 0.03, BRASS, False)  # keys
            box(0.72, 1.56, 0.66, 0.1, 0.24, 0.04, BRASS)
        for s in (1, -1):
            arm(b, s, SEA, up=(0.72, 0.68), low=(0.66, 0.74), cuff=SEA2)
            leg(b, s, DARK, up=(0.82, 0.78), low=(0.74, 0.72))
            boot(b, s, PAPER, high=0.4, size=1.14, sole=DAWN)
        m.rig = b.rig()
    return m


def sol():
    """Plays the beat pads. Comes up slowly, and then it is day."""
    b = Body(hip=1.84, hips=0.38, knee=0.98, waist=2.06, shoulder=3.14, wide=1.04, elbow=2.5, wrist=1.9, neck=3.4, head=(1.56, 1.48, 1.38), skin="tan")
    hair = Paint("#4A2C22")
    with Model("Sol") as m:
        skull(b, neck=0.28)
        cap(b, hair, front=0.4, back=-0.4, lift=0.04, round_=0)
        eyes(b, apart=0.37, size=(0.25, 0.39), y=-0.06, every=3.3)
        brows(b, hair, tilt=-6, y=0.25, w=0.34, h=0.08)
        nose(b, w=0.18, h=0.15, y=-0.29)
        mouth(b, "grin", y=-0.49, w=0.56)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            # the sun, as far as it has come up
            with place(0, y + 0.42, -0.34):
                for k in range(9):
                    a = -88 + 22 * k
                    long = 1.9 if k % 2 == 0 else 1.5
                    with place(0, 0, -0.02 * (k % 2), (0, 0, -a)):
                        triangle((-0.24, 0.8, 0), (0.24, 0.8, 0), (0, long, 0), 0.16, DAWN if k % 2 == 0 else DAWN2)
                cyl(0, 0, 0.04, 1.14, 0.2, DAWN3, "f")
                cyl(0, 0, 0.1, 0.98, 0.16, DAWN2, "f")
            box(0, y + 0.44, 0.02, 1.68, 0.28, 1.5, SEA)
            cyl(0, y + 0.4, 0.5, 0.66, 0.08, SEA2)
            cyl(0, y + 0.45, 0.5, 0.56, 0.05, DAWN)
            for s in (1, -1):
                spike((s * 0.76, y + 0.3, 0.3), (s * 0.84, y - 0.56, 0.4), 0.4, 0.2, hair)
        trunk(b, PAPER, chest=1.56, belt=1.24, deep=0.88, belt_paint=DARK)
        with limb("UpperTorso"):
            # three bands of a sky on the front
            for k, tint in enumerate((DAWN, DAWN2, DAWN3)):
                v = 2.44 + 0.2 * k
                w = 1.24 + 0.32 * (v - b.waist) / (b.shoulder + 0.22 - b.waist)
                box(0, v, 0, w + 0.03, 0.19, 0.91, tint)
            cyl(0, 2.94, 0.45, 0.24, 0.04, DAWN, "f")
            for s in (1, -1):  # an open jacket
                box(s * 0.72, 2.7, 0, 0.34, 1.2, 1.0, SEA, (0, 0, s * -4))
            box(0, 2.7, -0.46, 1.4, 1.2, 0.1, SEA)
        with limb("LowerTorso"):  # records on his belt
            for k, (u, tint) in enumerate(((-0.72, DAWN3), (0.76, SEA))):
                with live(f"swing {u} 2.0 0.4  0 0 1  9 1.9 {1.4 * k:.1f}"):
                    with place(u, 1.66, 0.46 + 0.03 * k, (0, 26 if u > 0 else -26, 0)):
                        record(0.36, tint)
        for s in (1, -1):
            arm(b, s, SEA, up=(0.58, 0.56), low=(0.5, 0.48), cuff=SEA2)
            x = s * b.wide
            with limb(side(s) + "LowerArm"):
                for k, tint in enumerate((DAWN, DAWN3)):
                    cyl(x, 2.14 - 0.1 * k, 0, 0.36, 0.07, tint)
            leg(b, s, DARK2, up=(0.76, 0.74), low=(0.72, 0.84), hem=DAWN2)
            boot(b, s, DAWN3, high=0.4, size=1.08, sole=PAPER, toe=PAPER)
        m.rig = b.rig()
    return m


def mixer(stand=True):
    """What they sell: a mixer with four channels, out of the wall of the vault."""
    at = 1.5 if stand else 0.0
    with place(0, at, 0, (0, 0, 0)):
        for s in (1, -1):
            plate([(-0.62, 0), (0.62, 0), (0.62, 0.26), (-0.62, 0.56)], 0.14, SEA, s * 1.1, 0, 0, (0, -90, 0))
        with place(0, 0.3, 0, (14, 0, 0)):
            box(0, -0.06, 0, 2.08, 0.34, 1.2, DARK)
            box(0, 0.12, 0, 2.02, 0.04, 1.14, DARK2)
            for c in range(4):
                u = -0.78 + 0.36 * c
                for r in range(3):
                    cyl(u, 0.18, -0.42 + 0.2 * r, 0.075, 0.1, (DAWN, PAPER, DAWN3)[r])
                    box(u, 0.235, -0.45 + 0.2 * r, 0.02, 0.02, 0.06, DARK)
                box(u, 0.145, 0.32, 0.05, 0.02, 0.44, DARK)
                with live(f"bob 0 0 0.1  {3.0 + 0.7 * c:.1f} {1.5 * c:.1f}"):
                    box(u, 0.19, 0.3, 0.17, 0.1, 0.1, PAPER)
            cyl(0.74, 0.18, -0.2, 0.26, 0.1, STEEL_)  # a small vault wheel for the volume
            cyl(0.74, 0.24, -0.2, 0.07, 0.1, BRASS)
            for k in range(3):
                box(0.74, 0.25, -0.2, 0.46, 0.04, 0.04, BRASS, (0, 60 * k, 0))
            for k in range(2):
                with live(f"bob 0 0 0.08  {2.6 + k:.1f} {k}"):
                    box(0.66 + 0.18 * k, 0.19, 0.34, 0.13, 0.1, 0.1, DAWN)
    if stand:
        for s in (1, -1):
            for g in (1, -1):
                rod((s * 0.8, 0.06, g * 0.5), (s * 0.5, at, -g * 0.3), 0.06, STEEL2)
            rod((s * 0.8, 0.06, -0.62), (s * 0.8, 0.06, 0.62), 0.08, DARK)


def display():
    plinth(SEA2, DARK, DARK2, "rare")
    # the vault, open, and the morning in it
    with place(0, 2.66, -0.74):
        for k in range(10):
            a = math.tau * k / 10
            with place(0, 0, -0.02 * (k % 2), (0, 0, -math.degrees(a))):
                triangle((-0.44, 1.0, 0), (0.44, 1.0, 0), (0, 1.86 if k % 2 == 0 else 1.56, 0), 0.12, DAWN if k % 2 == 0 else DAWN2)
        cyl(0, 0, 0.0, 1.34, 0.34, STEEL2, "f")
        cyl(0, 0, 0.06, 1.18, 0.3, DAWN3, "f")
        cyl(0, 0, 0.1, 0.92, 0.28, DAWN2, "f")
        cyl(0, 0, 0.14, 0.64, 0.26, DAWN, "f")
    with place(1.28, 2.3, -0.1, (0, -74, 0)):
        door(0.92)
    for s in (1, -1):
        rod((s * 0.5, 0.84, 0.3), (s * 0.5, 1.5, 0.3), 0.07, STEEL2)
    with place(0, 1.44, 0.3, (0, 0, 0), 0.9):
        mixer(False)


ITEM = ("SM_Mixer_Rare_VaultDaybreak", mixer)
MEMBERS = (zev, sol)
