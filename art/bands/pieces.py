"""Pieces that several bands wear or stand beside: moons, cloaks, wings, bells, braids, shells. Each is made where
`place()` puts it, facing +f. Angles go like a clock's: 0 is up, 90 to the right of who looks at it."""
from kit import *


def crescent(R, w, paint, a0=-140, a1=140, n=12, t=0.1, u=0.0, y=0.0, f=0.0):
    """A sickle from a0 to a1, `w` wide in the middle between them."""
    step = math.radians(a1 - a0) / n
    for i in range(n):
        a = math.radians(a0) + step * (i + 0.5)
        wide = max(0.05, w * math.sin(math.pi * (i + 0.5) / n) ** 0.8)
        r = R - wide / 2
        box(u + r * math.sin(a), y + r * math.cos(a), f, 2 * R * math.sin(step / 2) * 1.04, wide, t, paint, (0, 0, -math.degrees(a)))


def moon(R, w, paint, a0=-220, a1=40, n=10, t=0.12, u=0.0, y=0.0, f=0.0):
    """The same sickle with clean edges, for a large one: three times as many parts."""
    step = math.radians(a1 - a0) / n

    def at(i):
        a, wide = math.radians(a0) + step * i, w * math.sin(math.pi * i / n) ** 0.8 if 0 < i < n else 0.0
        return [(u + r * math.sin(a), y + r * math.cos(a), f) for r in (R, R - wide)]
    for i in range(n):
        (p, q), (r, s) = at(i), at(i + 1)
        if i > 0:
            triangle(p, q, r, t, paint)
        if i < n - 1:
            triangle(q, s, r, t, paint)


def arcs(radii, paint, a0, a1, n=5, r=0.045, beat=1.8, share=0.55):
    """Sound that spreads: one arc after the other lights up, from the inside out."""
    k = len(radii)
    for i, R in enumerate(radii):
        with live(f"window {beat} {share} {1 - 0.22 * i:.2f}"):
            ring(0, 0, 0, R, r, paint, "f", n, arc=(90 + a0, 90 + a1))  # ring() begins on the left


def cloak(w0, w1, high, paint, teeth=5, tooth=0.4, t=0.1, lining=None):
    """Cloth that hangs from y = 0 down, w0 wide at the top and w1 at the bottom, where it ends in points."""
    taper(0, -high / 2, 0, high, (w1, t), (w0, t), paint)
    if lining:
        taper(0, -high / 2, t * 0.8, high, (w1 * 0.94, t * 0.7), (w0 * 0.94, t * 0.7), lining)
    step = w1 / teeth
    for i in range(teeth):
        u = -w1 / 2 + step * (i + 0.5)
        long = tooth * (1.0 if i % 2 else 0.66)
        triangle((u - step / 2, -high, 0), (u + step / 2, -high, 0), (u, -high - long, 0), t, paint)


def strips(a, b, n, long, w, paint, t=0.06, other=None):
    """A fringe along the edge from a to b: cut leather, hanging down."""
    for i in range(n):
        p = lerp(a, b, (i + 0.5) / n)
        h = long * (1.0 if i % 2 == 0 else 0.78)
        box(p[0], p[1] - h / 2, p[2], w if abs(b[0] - a[0]) > abs(b[2] - a[2]) else t, h, t if abs(b[0] - a[0]) > abs(b[2] - a[2]) else w, (other if other and i % 2 else paint))


def feather(long, w, paint, t=0.07, tip=0.34):
    """One feather from the origin up, pointed at its end."""
    body = long * (1 - tip)
    box(0, body / 2, 0, w, body, t, paint)
    triangle((-w / 2, body - 0.005, 0), (w / 2, body - 0.005, 0), (w * 0.14, long, 0), t, paint)


def wing(feathers, covers=()):
    """Feathers fanned out from the origin to +u. Each: (angle from straight up, length, width, paint); `covers` the same,
    in front of them."""
    for k, (a, long, w, paint) in enumerate(feathers):
        with place(0, 0, -0.03 * k, (0, 0, -a)):
            feather(long, w, paint)
    for k, (a, long, w, paint) in enumerate(covers):
        with place(0, 0, 0.07 + 0.02 * k, (0, 0, -a)):
            feather(long, w, paint, tip=0.5)


def braid(points, r0, r1, paint, other=None, tie=None):
    """Plaited hair along points: beads that lie across each other."""
    n = len(points)
    for i, p in enumerate(points):
        r = r0 + (r1 - r0) * i / max(1, n - 1)
        q = points[min(i + 1, n - 1)] if i < n - 1 else points[i - 1]
        d = sub(q, p)
        angle = math.degrees(math.atan2(d[0], -d[1] if i < n - 1 else d[1]))
        egg(p[0], p[1], p[2], 2 * r, 1.6 * r, 1.7 * r, other if other and i % 2 else paint, (0, 0, angle + (24 if i % 2 else -24)))
    if tie:
        p = points[-1]
        ball(p[0], p[1] - r1, p[2], r1 * 0.8, tie)


def bell(r, high, paint, rim, clapper=None, top=True):
    """A bell that hangs from the origin, its mouth `r` wide, `high` tall."""
    if top:
        ball(0, -0.04 * high, 0, 0.2 * r, rim)
    cyl(0, -high * 0.17, 0, r * 0.46, high * 0.22, paint)
    cyl(0, -high * 0.45, 0, r * 0.6, high * 0.38, paint)
    cyl(0, -high * 0.76, 0, r * 0.78, high * 0.28, paint)
    cyl(0, -high * 0.94, 0, r, high * 0.14, rim)
    if clapper:
        ball(0, -high * 1.02, 0, r * 0.34, clapper)


def scallop(R, ribs, paint, other, t=0.16, spread=150, rim=None):
    """A shell that opens upwards from the origin: ribs like a fan."""
    step = spread / ribs
    for i in range(ribs):
        a = -spread / 2 + step * (i + 0.5)
        long = R * (1 - 0.0011 * abs(a) ** 1.25)
        w = 2 * long * math.tan(math.radians(step / 2)) * 1.06
        with place(0, 0, 0, (0, 0, -a)):
            tint = other if i % 2 else paint
            triangle((-w / 2, long, 0), (w / 2, long, 0), (0, 0, 0), t * (1.0 if i % 2 else 1.3), tint)
            egg(0, long, 0, w, w * 0.62, t * (1.0 if i % 2 else 1.3), rim or tint)


def rivets(points, r, paint, axis="f", h=0.05):
    for u, y, f in points:
        cyl(u, y, f, r, h, paint, axis)


def star(r, paint, t=0.06, slim=0.3, turned=0.0):
    """A star with four points, that glitters."""
    for k in range(2):
        a = turned + 90 * k
        with place(0, 0, 0, (0, 0, a)):
            for s in (1, -1):
                triangle((-r * slim, 0, 0), (r * slim, 0, 0), (0, s * r, 0), t, paint)


def swirl(r, w, paint, turns=1.7, n=14, t=0.1):
    """A line that winds from the middle out to `r`, `w` wide: what goes round on a lollipop."""
    def at(i):
        k = math.sqrt(i / n)  # sticks of the same length
        return (r * k * math.sin(math.tau * turns * k), r * k * math.cos(math.tau * turns * k), 0)
    for i in range(n):
        bar(at(i), at(i + 1), w, t, paint, up=(0, 0, 1), over=w * 0.22)


def orbit(R, paints, r, speed, y=0.0, rise=0.3, tilt=(0, 0, 0)):
    """Small lights that circle the origin."""
    n = len(paints)
    with place(0, y, 0, tilt):
        with live(f"spin 0 0 0  0 1 0  {speed}"):
            for i, p in enumerate(paints):
                a = math.tau * i / n
                ball(R * math.sin(a), rise * math.sin(a * 2 + 0.6), R * math.cos(a), r * (1.0 if i % 2 == 0 else 0.72), p)
