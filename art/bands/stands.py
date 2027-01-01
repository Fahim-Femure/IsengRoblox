"""What the gear of a special band stands on in front of a plot (server/lib/PlotBuilder, buildDisplays): the base they all
share, 2.64 studs across. Each band puts a piece of the place it comes from on top of it.

The plate with the number is PlotBuilder's: 0.84 x 0.3, its middle at 0.45 over the ground, 1.33 in front of the middle.
"""
from kit import *

GRADE = Paint("#B8D84A")  # epic (config/bands)
TOP = 0.84  # how high the base is


def octagon(y0, y1, across, paint):
    """Four slabs across each other have eight sides."""
    side = across * math.tan(math.pi / 8)
    for k in range(4):
        box(0, (y0 + y1) / 2, 0, across, y1 - y0, side, paint, (0, 45 * k, 0))


def plinth(wall, foot, floor):
    octagon(0, 0.2, 2.76, foot)
    octagon(0.2, 0.72, 2.56, wall)
    octagon(0.72, TOP, 2.64, floor)
    box(0, 0.45, 1.29, 1.0, 0.42, 0.06, foot)  # behind the plate
    box(0, 0.69, 1.3, 1.0, 0.05, 0.06, GRADE)
