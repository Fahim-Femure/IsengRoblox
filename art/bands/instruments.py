"""Guitars as the rare bands play them: the shape everybody knows (ART.md 2.2), in the colours of the band. The middle of the
body is at the origin, the neck goes up, the strings are in front."""
from kit import *

BONE, STEEL, INKY = Paint("#FAF6EF"), Paint("#BDB8B1"), Paint("#2B2A2E")


def _neck(wood, low, high, frets, f):
    box(0, (low + high) / 2, f - 0.08, 0.23, high - low, 0.18, wood)
    box(0, (low + high) / 2 - 0.06, f + 0.03, 0.2, high - low + 0.1, 0.05, INKY)
    for k in range(frets):
        box(0, low + 0.24 + (high - low - 0.4) * k / (frets - 1), f + 0.06, 0.2, 0.018, 0.02, STEEL)


def _pegs(v, f, n=3, u=0.16):
    for s in (1, -1):
        for k in range(n):
            cyl(s * u, v + 0.17 * k, f, 0.035, 0.08, STEEL, "f")


S_LINE = [(-0.62, 0.86), (-0.34, 0.5), (-0.13, 0.42), (0.13, 0.42), (0.32, 0.46), (0.56, 0.72), (0.52, 0.16), (0.68, -0.34), (0.44, -0.74), (-0.02, -0.82), (-0.5, -0.74), (-0.72, -0.32), (-0.54, 0.16)]


def s_style(body, guard, wood, head=None, pick=BONE):
    """Two horns at the neck."""
    plate(S_LINE, 0.24, body)
    plate([(-0.42, 0.36), (0.36, 0.28), (0.44, -0.3), (0.2, -0.56), (-0.16, -0.38), (-0.4, -0.06)], 0.04, guard, f=0.13)
    _neck(wood, 0.4, 2.36, 6, 0.1)
    with place(0, 2.34, 0.02):
        plate([(-0.13, 0), (0.13, 0), (0.2, 0.3), (0.3, 0.72), (-0.02, 0.76), (-0.16, 0.34)], 0.13, head or wood)
    _pegs(2.56, 0.1, 3, 0.1)
    for v in (0.18, -0.1, -0.36):
        box(0, v, 0.17, 0.44, 0.11, 0.06, pick)
    box(0, -0.56, 0.16, 0.44, 0.1, 0.09, STEEL)
    for u in (-0.05, 0, 0.05):
        box(u, 0.94, 0.19, 0.012, 2.86, 0.012, STEEL)
    for u, v in ((0.3, -0.34), (0.26, -0.5)):
        cyl(u, v, 0.18, 0.055, 0.08, pick, "f")


L_LINE = [(-0.48, 0.52), (-0.14, 0.6), (0.14, 0.42), (0.3, 0.4), (0.6, 0.58), (0.56, 0.16), (0.74, -0.3), (0.5, -0.72), (0.0, -0.84), (-0.5, -0.72), (-0.74, -0.3), (-0.56, 0.14)]


def l_style(top, back, wood, head, metal=STEEL):
    """One horn, and a top of another colour."""
    plate(L_LINE, 0.15, top, f=0.08)
    plate([(p[0] * 1.04, p[1] * 1.04) for p in L_LINE], 0.14, back, f=-0.07)
    _neck(wood, 0.42, 2.2, 6, 0.12)
    with place(0, 2.18, 0.04):
        plate([(-0.14, 0), (0.14, 0), (0.24, 0.62), (0.0, 0.52), (-0.24, 0.62)], 0.13, head)
    _pegs(2.34, 0.13, 2, 0.15)
    for v in (0.2, -0.14):
        box(0, v, 0.19, 0.48, 0.17, 0.06, metal)
    box(0, -0.42, 0.19, 0.48, 0.07, 0.08, metal)
    for u in (-0.05, 0, 0.05):
        box(u, 0.88, 0.2, 0.012, 2.6, 0.012, BONE)
    for u, v in ((0.44, -0.38), (0.34, -0.56)):
        cyl(u, v, 0.17, 0.06, 0.08, BONE, "f")


def acoustic(side, top, wood, trim, head, hole=True):
    """A hollow body like an eight."""
    for r, v in ((0.66, -0.34), (0.5, 0.36)):
        cyl(0, v, 0, r, 0.36, side, "f")
        cyl(0, v, 0.17, r - 0.05, 0.04, top, "f")
        cyl(0, v, 0, r + 0.02, 0.06, trim, "f")
    box(0, 0.06, 0, 0.84, 0.5, 0.355, side)
    box(0, 0.06, 0.17, 0.78, 0.5, 0.042, top)
    cyl(0, 0.06, 0.18, 0.2, 0.05, INKY, "f")
    box(0, -0.5, 0.21, 0.46, 0.08, 0.06, wood)
    _neck(wood, 0.56, 2.24, 6, 0.14)
    with place(0, 2.22, 0.05):
        plate([(-0.15, 0), (0.15, 0), (0.2, 0.56), (-0.2, 0.56)], 0.13, head)
    _pegs(2.4, 0.13, 2, 0.13)
    for u in (-0.05, 0, 0.05):
        box(u, 0.9, 0.21, 0.012, 2.8, 0.012, BONE)


def on_stand(draw, high=1.06, dark=INKY):
    """As it stands on the floor of the store."""
    with place(0, high, 0.0, (-7, 0, 0)):
        draw()
    for s in (1, -1):
        rod((s * 0.5, 0.05, 0.3), (0, 1.4, -0.36), 0.05, dark)
        rod((s * 0.34, high - 0.84, 0.12), (s * 0.34, high - 0.84, 0.44), 0.045, dark)
    rod((0, 0.05, -0.8), (0, 1.4, -0.36), 0.05, dark)
