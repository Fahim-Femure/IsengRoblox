"""Bitrate Beacon: two lighthouse keepers who make music out of worn-out game consoles. Everything about them comes in steps, like
a picture with too few pixels: the stripes of the tower, the beard, the gull."""
from people import *
from stands import plinth

TOWER, DEEP, FOAM = Paint("#2E8C86"), Paint("#1D5F5C"), Paint("#F6F1E4")
OIL, OIL2 = Paint("#EDC044"), Paint("#C9982B")
BLACK, GREY = Paint("#2B2A2E"), Paint("#4B4953")
AQUA, WARM = Paint("#4FE3E0", "n"), Paint("#FFE3B0", "n")
RED = Paint("#DE5A3E")


def wick():
    """Plays the beat pads. He is the tower: stripes from the ground up, and the lamp on top goes round."""
    b = Body(hip=1.3, hips=0.44, knee=0.74, waist=2.34, shoulder=3.72, wide=1.08, elbow=2.98, wrist=2.28, neck=4.06, head=(1.44, 1.5, 1.36), skin="fair")
    with Model("Wick") as m:
        skull(b, neck=0)
        eyes(b, apart=0.34, size=(0.22, 0.32), y=0.02, every=4.4, square=True)
        brows(b, FOAM, apart=0.36, y=0.34, w=0.46, h=0.15, lift=0.1)
        nose(b, w=0.3, h=0.3, d=0.4, y=-0.2, tint=Paint("#E59A78"))
        y, f = b.face_y, b.face_f
        with limb("Head"):
            # a beard in four rows of pixels
            px_ = 0.25
            for row, (wide, tint) in enumerate(((6, FOAM), (6, FOAM.dark(0.06)), (4, FOAM), (2, FOAM.dark(0.06)))):
                box(0, y - 0.44 - px_ * row, f - 0.06, wide * px_, px_ + 0.005, 0.42, tint)
            for s in (1, -1):
                box(s * 0.25, y - 0.34, f + 0.16, 0.5, 0.2, 0.16, FOAM)
                box(s * 0.56, y - 0.46, f + 0.14, 0.2, 0.2, 0.14, FOAM)
                box(s * 0.74, y - 0.24, 0.02, 0.14, 1.0, 0.8, FOAM.dark(0.06))
            box(0, y - 0.06, -0.68, 1.5, 1.0, 0.16, FOAM.dark(0.06))
            # the lamp room he wears for a hat
            cyl(0, y + 0.72, 0, 1.02, 0.18, BLACK)
            cyl(0, y + 0.86, 0, 0.84, 0.14, TOWER)
            with live("glow 2.5 0.2"):
                cyl(0, y + 1.28, 0, 0.46, 0.7, Paint("#BDF6F2", "n"))
            for a in range(45, 405, 90):
                u, g = 0.6 * math.cos(math.radians(a)), 0.6 * math.sin(math.radians(a))
                box(u, y + 1.28, g, 0.1, 0.76, 0.1, BLACK)
            cyl(0, y + 1.68, 0, 0.84, 0.12, BLACK)
            egg(0, y + 1.74, 0, 1.44, 0.62, 1.44, TOWER)
            cyl(0, y + 2.06, 0, 0.3, 0.2, DEEP)
            rod((0, y + 2.1, 0), (0, y + 2.5, 0), 0.06, BLACK)
            ball(0, y + 2.5, 0, 0.14, OIL)
            with live(f"spin 0 {y + 1.3:.2f} 0  0 1 0  70"):
                for s in (1, -1):  # its light, both ways
                    triangle((s * 0.4, y + 1.3, 0), (s * 2.1, y + 1.3, 0.5), (s * 2.1, y + 1.3, -0.5), 0.34, Paint("#4FE3E0", "n", 0.72))
        # the coat: the stripes of the tower, each a step wider than the one above
        n = 7
        for k in range(n):
            v, h = 0.66 + 0.49 * k, 0.49
            w = 1.9 - 0.075 * k
            with limb("LowerTorso" if v < 2.3 else "UpperTorso"):
                box(0, v + h / 2, 0, w, h + 0.004, w * 0.74, FOAM if k % 2 else TOWER)
        with limb("UpperTorso"):
            box(0, 4.0, 0, 1.5, 0.16, 1.1, DEEP)
            for k in range(2):
                box(0, 2.78 + 0.49 * k, 0.66 - 0.03 * k, 0.16, 0.16, 0.1, BLACK)
        with limb("LowerTorso"):
            for k in range(2):
                box(0, 1.3 + 0.74 * k, 0.72 - 0.03 * k, 0.16, 0.16, 0.1, BLACK)
        for s in (1, -1):
            arm(b, s, TOWER, hand=BLACK, up=(0.6, 0.56), low=(0.56, 0.62), cuff=FOAM, glove=1.06)
            with limb(side(s) + "UpperArm"):
                box(s * b.wide, b.shoulder - 0.34, 0, 0.62, 0.24, 0.64, FOAM)
            with limb(side(s) + "LowerLeg"):
                box(s * b.hips, 0.5, 0, 0.62, 0.5, 0.7, BLACK)
            boot(b, s, BLACK, high=0.3, size=1.08, sole=GREY)
        m.rig = b.rig()
    return m


def bo():
    """Plays the synth. Short and wide in a yellow oilskin, with a console for a chest and a gull that came with the house."""
    b = Body(hip=1.06, hips=0.5, knee=0.62, waist=1.5, shoulder=2.58, wide=1.34, elbow=1.98, wrist=1.4, neck=2.86, head=(1.74, 1.4, 1.52), skin="tan")
    with Model("Bo") as m:
        skull(b, neck=0)
        eyes(b, apart=0.42, size=(0.26, 0.36), y=-0.04, every=3.3, square=True)
        brows(b, Paint("#6B3F22"), apart=0.42, y=0.27, w=0.34, h=0.11)
        nose(b, w=0.22, h=0.2, d=0.3, y=-0.24)
        y, f = b.face_y, b.face_f
        with limb("Head"):
            for s in (1, -1):
                box(s * 0.62, y - 0.3, f - 0.03, 0.22, 0.14, 0.1, Paint("#F08A74"))  # square cheeks
                box(s * 0.82, y - 0.02, 0.0, 0.14, 0.62, 0.66, Paint("#6B3F22"))
            box(0, y - 0.44, f - 0.01, 0.5, 0.1, 0.08, Paint("#5B2A2A"))  # his grin, two rows
            box(0, y - 0.52, f - 0.01, 0.3, 0.08, 0.08, Paint("#5B2A2A"))
            box(0, y - 0.42, f + 0.015, 0.36, 0.05, 0.06, WHITE)
            # the sou'wester: short in front, long down the neck
            with place(0, y + 0.5, 0, (-11, 0, 0)):
                cyl(0, 0, -0.2, 1.38, 0.12, OIL)
                egg(0, 0.02, -0.06, 2.14, 1.56, 2.02, OIL)
                cyl(0, 0.1, -0.06, 1.08, 0.12, OIL2)
            # the gull that lives on it, all corners
            with live("bob 0 0.07 0  1.3 0"):
                with place(-0.16, y + 1.22, -0.06, (0, 24, 0), 1.25):
                    box(0, 0.22, -0.1, 0.5, 0.44, 0.86, FOAM)
                    box(0, 0.66, 0.24, 0.4, 0.46, 0.42, FOAM)
                    box(0, 0.6, 0.54, 0.16, 0.14, 0.24, Paint("#F2A33A"))
                    for s in (1, -1):
                        box(s * 0.28, 0.26, -0.18, 0.1, 0.3, 0.78, Paint("#9FB4B6"))
                        box(s * 0.205, 0.74, 0.34, 0.03, 0.1, 0.1, BLACK)
                    box(0, 0.3, -0.62, 0.3, 0.14, 0.3, BLACK)
        with limb("UpperTorso"):
            taper(0, 2.14, 0, 1.28, (2.2, 1.44), (1.72, 1.1), OIL)
            cyl(0, 2.82, 0, 0.66, 0.26, OIL2)
            # the console on its strap
            for s in (1, -1):
                bar((s * 0.46, 2.3, 0.78), (s * 0.62, 2.9, 0.34), 0.14, 0.06, BLACK, up=(0, 0.4, 1))
            box(0, 1.84, 0.86, 1.18, 1.42, 0.26, GREY)
            box(0, 2.16, 1.0, 0.94, 0.66, 0.06, BLACK)
            box(0, 2.16, 1.02, 0.8, 0.54, 0.06, Paint("#123F40"))
            with live("glow 0.9 0.35"):  # a heart out of pixels
                q = 0.09
                for u, v, w in ((-1.5, 1.5, 2), (1.5, 1.5, 2), (0, 0.5, 7), (0, -0.5, 5), (0, -1.5, 3), (0, -2.4, 1)):
                    box(u * q, 2.18 + v * q, 1.05, w * q, q, 0.05, AQUA)
            box(-0.3, 1.48, 1.0, 0.36, 0.12, 0.08, FOAM)
            box(-0.3, 1.48, 1.0, 0.12, 0.36, 0.08, FOAM)
            cyl(0.16, 1.4, 1.0, 0.1, 0.08, RED, "f")
            cyl(0.4, 1.56, 1.0, 0.1, 0.08, AQUA, "f")
        with limb("LowerTorso"):
            taper(0, 1.14, 0, 0.82, (2.56, 1.66), (2.2, 1.44), OIL)
            box(0, 0.78, 0, 2.58, 0.12, 1.7, OIL2)
        for s in (1, -1):
            arm(b, s, OIL, up=(0.78, 0.72), low=(0.7, 0.78), cuff=OIL2, glove=1.1)
            leg(b, s, BLACK, up=(0.74, 0.7), low=(0.7, 0.74))
            boot(b, s, BLACK, high=0.6, size=1.16, sole=Paint("#3FB9B5"), lift=0.04)
        m.rig = b.rig()
    return m


def controller():
    """What they sell: a beat controller with a lamp on it and a screen of eight dots by twelve."""
    box(0, 0.16, 0, 2.0, 0.3, 1.9, TOWER)
    box(0, 0.03, 0, 2.1, 0.08, 2.0, DEEP)
    box(0, 0.32, 0.26, 1.72, 0.04, 1.22, BLACK)
    tints = "atfa fatt tfma ftaf".split()
    look = {"a": AQUA, "t": Paint("#8FD8D2"), "f": FOAM, "m": OIL}
    for row in range(3):
        for col in range(4):
            tint = look[tints[row][col]]
            box(-0.63 + 0.42 * col, 0.38, -0.12 + 0.4 * row, 0.34, 0.12, 0.32, tint)
    with place(0, 0.66, -0.72, (-16, 0, 0)):  # the screen, raised
        box(0, 0.1, 0, 1.9, 0.96, 0.2, BLACK)
        box(0, 0.1, 0.1, 1.7, 0.78, 0.04, Paint("#123F40"))
        with live("glow 1.1 0.35"):
            for k, h in enumerate((1, 2, 4, 3, 5, 6, 4, 2, 3, 1)):
                box(-0.675 + 0.15 * k, -0.22 + 0.05 * h, 0.13, 0.11, 0.1 * h, 0.03, AQUA)
    with place(0.0, 1.22, -0.84):  # and the lamp
        cyl(0, 0.05, 0, 0.42, 0.1, BLACK)
        with live("glow 2.5 0.25"):
            cyl(0, 0.3, 0, 0.24, 0.42, Paint("#BDF6F2", "n"))
        for a in range(45, 405, 90):
            box(0.3 * math.cos(math.radians(a)), 0.3, 0.3 * math.sin(math.radians(a)), 0.06, 0.44, 0.06, BLACK)
        cyl(0, 0.54, 0, 0.38, 0.08, BLACK)
        egg(0, 0.57, 0, 0.64, 0.4, 0.64, OIL)
        ball(0, 0.82, 0, 0.08, BLACK)
        with live("spin 0 0.3 0  0 1 0  70"):
            for s in (1, -1):
                triangle((s * 0.24, 0.3, 0), (s * 1.0, 0.3, 0.24), (s * 1.0, 0.3, -0.24), 0.18, Paint("#4FE3E0", "n", 0.72))


def display():
    plinth(TOWER, BLACK, DEEP)
    rock = Paint("#5E6570")
    for u, v, f, w, h, d, tint in (  # a rock in the sea, in large pixels
            (0, 1.2, -0.1, 1.5, 0.7, 1.4, rock), (-0.5, 1.0, 0.5, 0.7, 0.34, 0.6, rock.light(0.12)), (0.6, 1.02, -0.5, 0.7, 0.4, 0.7, rock.dark(0.12)), (0.3, 1.7, -0.2, 1.1, 0.4, 1.0, rock.light(0.08)), (-0.5, 1.56, -0.3, 0.5, 0.3, 0.7, rock.dark(0.1))):
        box(u, v, f, w, h, d, tint)
    for k in range(8):  # waves
        with place(0, 0.84, 0, (0, 45 * k, 0)):
            h = 0.2 if k % 2 else 0.34
            box(0, h / 2, 1.12, 0.9, h, 0.26, Paint("#3FA9A4") if k % 2 else Paint("#5CC8C2"))
            box(0.14, h + 0.04, 1.12, 0.42, 0.1, 0.27, FOAM)
    with place(0.06, 1.9, 0.06, (0, 0, 0), 0.98):
        controller()


ITEM = ("SM_Controller_Epic_BitrateBeacon", controller)
MEMBERS = (bo, wick)
