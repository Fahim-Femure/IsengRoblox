"""What the gear of a special band stands on in front of a plot (server/lib/PlotBuilder, buildDisplays): the base they all
share, 2.64 studs across. Each band puts a piece of the place it comes from on top of it.

The plate with the number is PlotBuilder's: 0.84 x 0.3, its middle at 0.45 over the ground, 1.33 in front of the middle. On
the pool for the mythical piece it is 0.9 x 0.24, at 0.24 over the ground and 1.715 in front.
"""
from kit import *

GRADES = {"rare": Paint("#3A9AD9"), "epic": Paint("#B8D84A"), "legendary": Paint("#E07A1F"), "mythical": Paint("#A3195B")}  # config/bands
TOP = 0.84  # how high the base is
HIGH = 1.0  # the legendary one has a step more


def octagon(y0, y1, across, paint):
    """Four slabs across each other have eight sides."""
    side = across * math.tan(math.pi / 8)
    for k in range(4):
        box(0, (y0 + y1) / 2, 0, across, y1 - y0, side, paint, (0, 45 * k, 0))


def plinth(wall, foot, floor, grade="epic"):
    octagon(0, 0.2, 2.76, foot)
    octagon(0.2, 0.72, 2.56, wall)
    octagon(0.72, TOP, 2.64, floor)
    box(0, 0.45, 1.29, 1.0, 0.42, 0.06, foot)  # behind the plate
    box(0, 0.69, 1.3, 1.0, 0.05, 0.06, GRADES[grade])


def throne(wall, foot, floor, trim, lamp=None):
    """The base for legendary gear: a round stage on top of it, metal along its edges, and a lamp at four corners."""
    octagon(0, 0.14, 2.9, foot)
    octagon(0.14, 0.72, 2.56, wall)
    octagon(0.72, TOP, 2.7, trim)
    cyl(0, TOP + 0.04, 0, 1.22, 0.08, foot)
    cyl(0, (TOP + HIGH) / 2 + 0.02, 0, 1.12, HIGH - TOP, floor)
    box(0, 0.45, 1.29, 1.04, 0.44, 0.06, foot)
    for v, h in ((0.69, 0.06), (0.21, 0.06)):
        box(0, v, 1.3, 1.04, h, 0.07, GRADES["legendary"])
    for k in range(8):
        a = math.radians(45 * k + 22.5)
        if k not in (0, 7):  # not beside the plate
            cyl(1.37 * math.sin(a), 0.43, 1.37 * math.cos(a), 0.075, 0.58, trim)
    if lamp:
        for k in (1, 3, 4, 6):
            a = math.radians(45 * k + 22.5)
            with live(f"glow {2.2 + 0.3 * k:.1f} 0.35"):
                ball(1.3 * math.sin(a), TOP + 0.1, 1.3 * math.cos(a), 0.1, lamp)
