"""The Music Store of Rent the Studio as an open guitar case, with a glowing guitar in the lid.

Only what the engine has: blocks, wedges, cylinders, balls in plain colours of config/town. The frame is that of the
building: x from the left wall as seen from the street (lot x - 4), y from the ground, z from the front (lot z - 16).
Groups: Walls, Front, Roof, Inside, Lid, Guitar, Glow. `python store.py` writes store.json.
"""
import json
import math
import shells
from shells import C, Face, Shell, unit

C.update(plush="#1D524E", tweed="#D3B98C", sand="#D8C09C", stitch="#F3E7D1")
W, D, T = 56, 120, 16  # D: hall.z1 of config/store less 16; 110 up to branch revisi-10
shells.SIZE["music_store"] = (W, D, T)
PART = 43          # the wall between the shop and the hall, 43 to 44
DOOR = (22, 34)    # the way in
HALL = (44.5, 54.5)  # the way into the hall
TOP = 18           # of the case, where the lid begins


def catmull(p, sub):
    out, n = [], len(p)
    for i in range(n):
        a, b, c, d = p[i - 1], p[i], p[(i + 1) % n], p[(i + 2) % n]
        for k in range(sub):
            t = k / sub
            out.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t
                                   + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    return out


def area(p):
    return sum(p[i - 1][0] * p[i][1] - p[i][0] * p[i - 1][1] for i in range(len(p))) / 2


def ears(p):
    """Triangles of a simple polygon, the best shaped ear first."""
    p = list(p) if area(p) > 0 else list(reversed(p))
    out = []
    cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(p) > 3:
        best = None
        for i in range(len(p)):
            a, b, c = p[i - 1], p[i], p[(i + 1) % len(p)]
            if cr(a, b, c) <= 1e-9:
                continue
            if any(q not in (a, b, c) and cr(a, b, q) >= 0 and cr(b, c, q) >= 0 and cr(c, a, q) >= 0 for q in p):
                continue
            q = cr(a, b, c) / (math.dist(a, b) ** 2 + math.dist(b, c) ** 2 + math.dist(c, a) ** 2)
            if best is None or q > best[0]:
                best = (q, i)
        i = best[1]
        out.append((p[i - 1], p[i], p[(i + 1) % len(p)]))
        p.pop(i)
    return out + [tuple(p)]


class Plane(Face):
    """A face with polygons and tubes in it."""

    def triangle(self, a, b, c, n, deep, color, mat="SmoothPlastic", **k):
        """Two wedges, back to back on the height over the longest side."""
        pts = [a, b, c]
        i = max(range(3), key=lambda q: math.dist(pts[q], pts[(q + 1) % 3]))
        a, b, c = pts[i], pts[(i + 1) % 3], pts[(i + 2) % 3]
        long = math.dist(a, b)
        ex = ((b[0] - a[0]) / long, (b[1] - a[1]) / long)
        t = (c[0] - a[0]) * ex[0] + (c[1] - a[1]) * ex[1]
        foot = (a[0] + ex[0] * t, a[1] + ex[1] * t)
        high = math.dist(foot, c)
        if high < .02:
            return
        ey = ((c[0] - foot[0]) / high, (c[1] - foot[1]) / high)
        flat = lambda e: tuple(e[0] * p + e[1] * q for p, q in zip(self.U, self.V))
        Y = flat(ey)
        for end, run in ((a, t), (b, long - t)):
            if run < .02:
                continue
            m = ((end[0] + foot[0]) / 2 + ey[0] * high / 2, (end[1] + foot[1]) / 2 + ey[1] * high / 2)
            Z = flat(((foot[0] - end[0]) / run, (foot[1] - end[1]) / run))
            self.s.put("WedgePart", self.at(m[0], m[1], n + deep / 2), (deep, high, run), shells.cross(Y, Z), Y, Z, color,
                       mat, **k)

    def poly(self, pts, n, deep, color, mat="SmoothPlastic", **k):
        for t in ears(pts):
            self.triangle(*t, n, deep, color, mat, **k)

    def tube(self, pts, n, thick, color, mat="Neon", closed=True, skip=None, **k):
        for i in range(len(pts) if closed else len(pts) - 1):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            if skip and skip((a[0] + b[0]) / 2, (a[1] + b[1]) / 2):
                continue
            g = thick * .16 / max(math.dist(a, b), .01)  # a little over each corner
            self.rod(a[0] + (a[0] - b[0]) * g, a[1] + (a[1] - b[1]) * g, b[0] + (b[0] - a[0]) * g, b[1] + (b[1] - a[1]) * g,
                     n, thick, color, mat, **k)

    def ribbon(self, pts, n, wide, deep, color, clear, closed=True):
        """Flat bars along a line: the light round the tube."""
        for i in range(len(pts) if closed else len(pts) - 1):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            self.box((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, n, math.dist(a, b), wide, deep, color, "Neon",
                     turn=math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])), clear=clear)

    def stitches(self, u0, v0, u1, v1, n, long=1.1, gap=1.1, thick=.14, color="stitch"):
        L = math.dist((u0, v0), (u1, v1))
        k = max(1, round(L / (long + gap)))
        a = math.degrees(math.atan2(v1 - v0, u1 - u0))
        for i in range(k):
            t = (i + .5) / k
            self.box(u0 + (u1 - u0) * t, v0 + (v1 - v0) * t, n, long, thick, .06, color, turn=a)


def plane(f):
    p = Plane.__new__(Plane)
    p.__dict__ = f.__dict__
    return p


def tilted(f, u, v, n, deg):
    """A frame of its own on a face: middle at (u, v), turned counter-clockwise."""
    a = math.radians(deg)
    p = plane(f)
    U = tuple(math.cos(a) * x + math.sin(a) * y for x, y in zip(f.u, f.v))
    V = tuple(-math.sin(a) * x + math.cos(a) * y for x, y in zip(f.u, f.v))
    return Plane(f.s, p.at(u, v, n), U, V)


# The outline of Side Street, the first electric guitar of the shop (art/blender/instruments/strings.py), z along it.
BODY = [(0, 0), (.42, .04), (.68, .3), (.62, .66), (.52, .92), (.6, 1.16), (.82, 1.42), (.68, 1.44), (.4, 1.24), (.16, 1.3),
        (-.14, 1.56), (-.46, 1.62), (-.62, 1.4), (-.56, 1.06), (-.6, .78), (-.78, .48), (-.72, .18), (-.42, .02)]
GUARD = [(-.34, 1.3), (-.1, 1.24), (.1, 1.12), (.42, 1.1), (.44, .8), (.46, .5), (.3, .2), (.06, .26), (-.08, .6), (-.4, .9)]
HEAD = [(-.17, 3.1), (.17, 3.1), (.28, 3.34), (.25, 3.64), (.07, 3.86), (-.15, 3.95), (-.3, 3.82), (-.25, 3.34)]


def grown(shapes, by, tol):
    """One outline round several, `by` studs further out (drawn large, then traced)."""
    import cv2
    import numpy as np
    K, O = 40, 40  # pixels a stud, and the middle
    im = np.zeros((2 * O * K, 2 * O * K), np.uint8)
    for p in shapes:
        cv2.fillPoly(im, [np.array([((x + O) * K, (y + O) * K) for x, y in p]).round().astype(np.int32)], 255)
    r = round(by * K)
    im = cv2.dilate(im, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1)))
    c = max(cv2.findContours(im, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=cv2.contourArea)
    return [(x / K - O, y / K - O) for x, y in cv2.approxPolyDP(c, tol * K, True)[:, 0].tolist()]


def along(p, n):
    """`n` points at equal distances on a closed line."""
    d = [math.dist(p[i], p[(i + 1) % len(p)]) for i in range(len(p))]
    out = []
    for k in range(n):
        t, i = sum(d) * (k + .5) / n, 0
        while t > d[i]:
            t -= d[i]
            i += 1
        a, b = p[i], p[(i + 1) % len(p)]
        out.append((a[0] + (b[0] - a[0]) * t / d[i], a[1] + (b[1] - a[1]) * t / d[i]))
    return out


def slim(p, by):
    """The outline with fewer points: none further than `by` from the old line."""
    def dp(q):
        a, b = q[0], q[-1]
        n = math.dist(a, b) or 1e-9
        d = [abs((b[0] - a[0]) * (a[1] - c[1]) - (a[0] - c[0]) * (b[1] - a[1])) / n for c in q[1:-1]]
        if not d or max(d) < by:
            return [a, b]
        i = d.index(max(d)) + 1
        return dp(q[:i + 1])[:-1] + dp(q[i:])
    i = max(range(len(p)), key=lambda k: math.dist(p[0], p[k]))
    return dp(p[:i + 1])[:-1] + dp(p[i:] + p[:1])[:-1]


def guitar(f, k, lit=True):
    """Lies along u of the frame `f`, the body at the left, its middle at 0, 0."""
    s = f.s
    m = lambda pts: [((z - 1.94) * k, x * k) for x, z in pts]
    body, guard, head = m(catmull(BODY, 2)), m(catmull(GUARD, 2)), m(HEAD)
    s.group = "Guitar"
    z = lambda v: (v - 1.94) * k
    f.poly(slim(body, .45), .9, 1.3, "tomato")
    f.poly(slim(guard, .2), 2.2, .2, "cream")
    f.box((z(1.08) + z(3.12)) / 2, 0, 1.5, z(3.12) - z(1.08), .3 * k, 1, "walnut")
    f.poly(head, 1.2, 1.1, "oak")
    for i in range(1, 8):  # frets
        f.box(z(1.3) + (z(3.05) - z(1.3)) * (1 - (1 - i / 8) ** 1.15), 0, 2.5, .3, .29 * k, .12, "aluminium")
    for q in (.66, 1.0):  # pickups
        f.box(z(q), 0, 2.35, .14 * k, .5 * k, .55, "charcoal")
    f.box(z(.34), 0, 2.2, .13 * k, .5 * k, .6, "aluminium")
    for x, q in ((-.52, .62), (-.44, .34)):
        f.disc(z(q), x * k, 2.2, .085 * k, .8, "charcoal")
        f.disc(z(q), x * k, 3.0, .055 * k, .1, "amber")
    for q in (3.34, 3.5, 3.66):  # pegs
        for sg in (-1, 1):
            f.box(z(q), sg * .33 * k, 1.5, .07 * k, .12 * k, .5, "aluminium")
    s.group = "Glow"
    c, n = (area(body) > 0 and 1 or -1), 2.35
    over = lambda x, y: abs(y) < .15 * k and z(1) < x < z(3.25)  # where the neck lies
    f.tube(slim(body, .06), n, .62, "amber" if lit else "#7A6750", "Neon" if lit else "SmoothPlastic", skip=over)
    f.tube(head, n - .1, .46, "amber" if lit else "#7A6750", "Neon" if lit else "SmoothPlastic", skip=over)
    for sg in (-1, 1):  # both edges of the neck
        f.rod(z(1.54 if sg < 0 else 1.27), sg * .165 * k, z(3.13), sg * .165 * k, n, .46, "amber" if lit else "#7A6750",
              "Neon" if lit else "SmoothPlastic")
    for i in range(4):  # the strings
        x = (i - 1.5) * .066 * k
        f.rod(z(.36), x, z(3.3), x * .9, 3.05, .16, "lamp" if lit else "aluminium", "Neon" if lit else "SmoothPlastic", tag="string")
    # Light round the tube: the same outline, wider and see-through, and lamps along it.
    whole = [body, head, [(z(1), -.165 * k), (z(3.2), -.165 * k), (z(3.2), .165 * k), (z(1), .165 * k)]]
    s.lamps = []
    if lit:
        s.halo = dict(line=grown(whole, .3, .12), frame=f)
        s.lamps = [f.at(x, y, 2.8) for x, y in along(grown(whole, 2.2, .1), 12)]


def strap(f, u, y0, y1, buckle):
    f.box(u, (y0 + y1) / 2, 0, 2.4, y1 - y0, .4, "walnut")
    f.box(u, buckle, .4, 3.4, 3.2, .3, "amber")
    f.box(u, buckle, .7, 2.0, 1.8, .06, "walnut")


def corner(s, x, y, z, a, b, c):
    s.box(x, y, z, a, b, c, "amber")


def sticker(f, u, v, kind, deg):
    """Souvenirs of the four cities, as on a case that has been on tour."""
    p = tilted(f, u, v, 0, deg)
    if kind == "rock":
        p.disc(0, 0, .02, 4.3, .12, "chalk")
        p.disc(0, 0, .14, 3.9, .08, "tomato")
        bolt = [(.9, 2.9), (-1.5, .1), (-.2, .1), (-.9, -2.0), (1.6, .8), (.25, .8)]
        p.poly([(x, y + .55) for x, y in bolt], .22, .08, "mustard")
        p.text(0, -2.35, .24, "ROCK CITY", .95, "chalk", wide=5.2)
    elif kind == "jazz":
        p.box(0, 0, .02, 10.4, 6.6, .12, "chalk")
        p.box(0, 0, .14, 9.8, 6, .08, "charcoal")
        p.disc(-2.3, .75, .22, 1.8, .08, "mustard")
        p.disc(-1.55, 1.2, .3, 1.5, .06, "charcoal")
        p.box(1.9, .75, .22, .3, 2.9, .08, "chalk")
        p.disc(1.35, -.6, .22, .66, .08, "chalk")
        p.box(2.7, 1.9, .22, 1.8, .5, .08, "chalk", turn=-18)
        p.text(0, -2.2, .24, "JAZZ CITY", .8, "chalk", wide=8)
    elif kind == "electro":
        p.box(0, 0, .02, 9.6, 6.6, .12, "chalk")
        p.box(0, 0, .14, 9.0, 6, .08, "teal")
        for i, h in enumerate((1.2, 2.4, 3.3, 1.8, 2.9, 1.4, 2.2)):
            p.box(-3.3 + i * 1.1, .55, .22, .6, h, .08, "chalk" if i % 3 else "amber")
        p.text(0, -2.25, .24, "ELECTRO CITY", .85, "chalk", wide=7.8)
    elif kind == "pop":
        p.disc(0, 0, .02, 4.3, .12, "chalk")
        p.disc(0, 0, .14, 3.9, .08, "mustard")
        star = []
        for i in range(10):
            r, a = (2.35, 1.0)[i % 2], math.pi / 2 + math.pi * i / 5
            star.append((math.cos(a) * r, math.sin(a) * r + .7))
        p.poly(star, .22, .08, "tomato")
        p.text(0, -2.3, .24, "POP CITY", .95, "charcoal", wide=5.2)
    elif kind == "record":
        for r, c, h in ((4.2, "chalk", .1), (3.9, "charcoal", .16), (1.6, "amber", .22), (.35, "chalk", .28)):
            p.disc(0, 0, .02, r, h, c)
    elif kind == "fragile":
        p.box(0, 0, .02, 9.4, 3.4, .12, "tomato")
        p.text(0, 0, .16, "FRAGILE", 1.6, "chalk", wide=8)


def build(lit=True):
    s = Shell("music_store")
    P = lambda name: plane(s.face(name))
    # Walls: tweed outside, slats and plush inside --------------------------------------------------------------------
    s.group = "Walls"
    for x0, x1 in ((0, 1), (W - 1, W)):
        s.span(x0, x1, 0, T, 2, D, "tweed", solid=True)
    s.span(1, W - 1, 0, T, D - 1, D, "tweed", solid=True)
    s.span(1, HALL[0], 0, T, PART, PART + 1, "tweed", solid=True)
    s.span(HALL[1], W - 1, 0, T, PART, PART + 1, "tweed", solid=True)
    s.span(HALL[0], HALL[1], 10, T, PART, PART + 1, "tweed", solid=True)
    for name in ("left", "right"):
        f = P(name)
        z = lambda q: D - q if name == "left" else q  # from the front to u
        lo, hi = sorted((z(3), z(D)))
        f.box(D / 2 + (1 if name == "right" else -1), .7, 0, D - 2, 1.4, .5, "charcoal")
        f.box(D / 2 + (1 if name == "right" else -1), T - .5, 0, D - 2, 1, .5, "walnut")
        f.box(D / 2 + (1 if name == "right" else -1), 1.62, 0, D - 2, .24, .4, "amber")
        f.box(D / 2 + (1 if name == "right" else -1), T - 1.15, 0, D - 2, .24, .4, "amber")
        for q in (19, 37, 55, 73, 91):
            strap(f, z(q), 1.8, T - 1.3, 9.4)
        for a, b in ((z(103.5), z(110)), ):  # leather over the far corner
            f.box((a + b) / 2, T / 2, 0, abs(a - b), T, .45, "walnut")
        kinds = {"left": ("electro", "rock", "fragile", "jazz", "pop"), "right": ("fragile", "electro", "rock", "record", "jazz")}[name]
        for q, kind, deg, v in zip((11, 28, 46, 64, 82), kinds, (5, 8, -6, 5, -9), (8.4, 8.6, 6.6, 8.8, 7.8)):
            if kind:
                sticker(f, z(q), v, kind, deg)
    b = P("back")
    b.box(W / 2, .7, 0, W, 1.4, .5, "charcoal")
    b.box(W / 2, T - .5, 0, W, 1, .5, "walnut")
    for u in (3.25, W - 3.25):
        b.box(u, T / 2, 0, 6.5, T, .45, "walnut")
    for u in (17, 39):
        b.box(u, T / 2, 0, 2.4, T - 2.4, .4, "walnut")  # nobody passes here: no buckles, a small sticker
    sticker(b, 28, 8, "fragile", -7)
    for x in (.1, W - .1):  # brass on the far corners
        for y in (1.3, T - 1.2):
            corner(s, x, y - 1.3, D - .1, 2.6, 2.6, 2.6)
    # Inside: a wall of slats to hang things on, plush above it, a line of light between.
    s.group = "Inside"

    def lining(f, u0, u1, n, v0=0):
        mid, w = (u0 + u1) / 2, u1 - u0
        if v0 < 9:
            f.box(mid, 8, n, w, 16, .06, "walnut")
            for i in range(3):
                f.box(mid, 2.16 + i * 4.24, n + .06, w, 4.0, .12, "sand")
        else:
            f.box(mid, 13, n, w, 6, .06, "walnut")
            f.box(mid, 11.4, n + .06, w, 2.8, .12, "sand")
        f.box(mid, 12.9, n, w, .34, .5, "walnut")
        f.box(mid, 13.2, n + .06, w, .16, .26, "lamp", "Neon")
        k = max(1, round(w / 24))
        for i in range(k):  # padded, as in the case of a guitar
            f.box(u0 + w * (i + .5) / k, 14.6, n + .06, w / k - .25, 2.5, .22, "plush", "Fabric")

    inl = Plane(s, (1, 0, 2), (0, 0, 1), (0, 1, 0))      # the left wall seen from inside: u away from the street
    inr = Plane(s, (W - 1, 0, D - 1), (0, 0, -1), (0, 1, 0))
    for f, sg in ((inl, 1), (inr, -1)):
        a = (lambda q: q - 2) if sg > 0 else (lambda q: D - 1 - q)
        for q0, q1 in ((2, PART), (PART + 1, D - 1)):
            lo, hi = sorted((a(q0), a(q1)))
            lining(f, lo, hi, 0)
    p = Plane(s, (0, 0, PART), (1, 0, 0), (0, 1, 0))     # what one sees coming in
    lining(p, 1, HALL[0], 0)
    lining(p, HALL[0], HALL[1], 0, 10)
    p = Plane(s, (W, 0, PART + 1), (-1, 0, 0), (0, 1, 0))
    lining(p, W - HALL[0], W - 1, 0)
    lining(p, W - HALL[1], W - HALL[0], 0, 10)
    p = Plane(s, (0, 0, D - 1), (1, 0, 0), (0, 1, 0))
    lining(p, 1, W - 1, 0)

    # The roof: glass as now, a frame of leather; over the hall the neck of a guitar with frets and dots ---------------
    s.group = "Roof"
    for x0, x1, z0, z1 in ((0, 4, 4, 44), (52, 56, 4, 44), (4, 52, 40, 44), (0, 56, 2, 4)):
        s.span(x0, x1, T, T + .6, z0, z1, "walnut", solid=True)
    x = 0
    for a, c in ((8, 16), (24, 32), (40, 48), (56, 56)):
        s.span(x, a, T, T + .6, 44, D, "walnut", solid=True)
        x = c
    for i in range(6):
        s.span(0, W, T + .6, T + .95, 54.7 + i * 11, 55 + i * 11 + .3, "aluminium")
    for i, xs in ((0, (20, 36)), (1, (20, 36)), (2, (20, 36)), (3, (20, 36)), (4, (20, 36)), (5, (20, 36))):
        for x in xs if i % 2 == 0 else ():
            s.drum(x, T + .6, 49.5 + i * 11, 2, .2, "cream")

    # The front: the lower half of the case ----------------------------------------------------------------------------
    s.group = "Front"
    f = P("front")
    for a, c in ((0, 4), (20, 22), (34, 36), (52, 56)):
        s.span(a, c, 0, 11.4, 0, 2, "tweed", solid=True)
    s.span(0, W, 11.4, TOP, 0, 2, "tweed", solid=True)
    for a in (4, 36):
        s.span(a, a + 16, 0, 2.2, 0, 2, "tweed", solid=True)
        s.span(a, a + 16, 2.2, 11.4, .5, .6, "glass", "SmoothPlastic", clear=.8, solid=True)
        for v in (2.3, 11.3):  # leather round the window
            f.box(a + 8, v, -.35, 17.4, .8, .8, "walnut")
        for u in (a - .3, a + 16.3):
            f.box(u, 6.8, -.35, .8, 9.8, .8, "walnut")
        f.box(a + 8, 6.8, -.45, .35, 8.4, .5, "walnut")
        f.box(a + 8, 1.95, .45, 17.4, .3, .5, "amber")
        for u in (a - .3, a + 16.3):
            for v in (2.3, 11.3):
                f.box(u, v, .45, 1.3, 1.3, .25, "amber")
    for u in (DOOR[0] - .2, DOOR[1] + .2):
        f.box(u, 5.7, -.6, .7, 11.4, 1.1, "walnut")
    f.box(W / 2, 11.5, -.6, 13.1, .5, 1.1, "walnut")
    for u0, u1 in ((3, 22 - .55), (34.55, 53)):
        f.box((u0 + u1) / 2, .7, 0, u1 - u0, 1.4, .3, "charcoal")
    # Leather over the ends, sewn on, with brass at the corners.
    for u, i in ((0, 1), (W, -1)):
        f.box(u + i * 1.5, TOP / 2, 0, 3, TOP, .4, "walnut")
        f.stitches(u + i * 2.6, 2.6, u + i * 2.6, TOP - 2.6, .4, 1.4, 1.4)
        for v in (1.3, TOP - 1.3):
            f.box(u + i * 1.2, v, .4, 3, 2.6, .3, "amber")
        g = P("left" if i > 0 else "right")
        c = D - 1.5 if i > 0 else 1.5
        g.box(c, TOP / 2, 0, 3, TOP, .55, "walnut")
        g.box(D - 4 if i > 0 else 4, TOP / 2 - 1, 0, 2, TOP - 2, .6, "walnut")
        for v in (1.3, TOP - 1.3):
            g.box(D - 1.3 if i > 0 else 1.3, v, .55, 3.2, 2.6, .3, "amber")
    f.box(W / 2, TOP - .3, 0, W - 6, .6, .45, "amber")  # the steel rim where the lid closes
    # The name on a patch of leather.
    f.box(W / 2, 15.3, 0, 27, 4.0, .45, "walnut")
    for v in (13.65, 16.95):
        f.stitches(W / 2 - 12.8, v, W / 2 + 12.8, v, .45, 1.9, 1.9)
    f.text(W / 2, 15.3, .47, "MUSIC STORE", 2.15, "cream", wide=23.5)
    # Two latches with a lock.
    for u in (8.6, W - 8.6):
        f.box(u, 15.1, 0, 4.4, 4.2, .45, "amber")
        f.rod(u - 1.7, 16.7, u + 1.7, 16.7, .75, .8, "aluminium")
        f.box(u, 15.3, .45, 2.0, 2.6, .35, "aluminium")
        f.disc(u, 14.1, .45, 1.0, .36, "aluminium")
        f.disc(u, 14.1, .81, .5, .12, "amber")
    # The handle is the roof over the door.
    way = [(DOOR[0] - 1.4, 12.5, -1.0), (DOOR[0] + 1.2, 11.9, -2.9), (DOOR[1] - 1.2, 11.9, -2.9), (DOOR[1] + 1.4, 12.5, -1.0)]
    for a, c in zip(way, way[1:]):
        s.bar(a, c, 1.5, "walnut")
    for q in way[1:3]:
        s.ball(*q, .75, "walnut")
    s.bar((DOOR[0] + 2.2, 11.9, -2.9), (DOOR[1] - 2.2, 11.9, -2.9), 1.95, "oak")
    for u in (DOOR[0] + 2.2, DOOR[1] - 2.2):
        s.bar((u - .25, 11.9, -2.9), (u + .25, 11.9, -2.9), 2.2, "amber")
    for u in (DOOR[0] - 1.5, DOOR[1] + 1.5):
        f.box(u, 12.5, .3, 2.1, 1.7, .5, "amber")
        f.disc(u, 12.5, .8, .6, .5, "amber")

    # The lid, leaning back a little ------------------------------------------------------------------------------------
    s.group = "Lid"
    lean, H, deep = math.radians(8), 24, 3.6
    f = Plane(s, (0, TOP - .6, 5.2), (1, 0, 0), (0, math.cos(lean), math.sin(lean)))
    f.box(W / 2, H / 2, -2.2, W, H, 2.2, "tweed")
    f.box(W / 2, H / 2, 0, W - 2, H - 2, .1, "plush", "Fabric")
    n = 20
    for i in range(n):
        u = 1 + (W - 2) * (i + .5) / n
        f.rod(u, 1, u, H - 1, -.75, (W - 2) / n, "plush", "Fabric")
    for v in (.5, H - .5):
        f.box(W / 2, v, 0, W, 1, deep, "tweed")
        f.box(W / 2, v, deep, W, 1.1, .25, "walnut")
    for u in (.5, W - .5):
        f.box(u, H / 2, 0, 1, H - 2, deep, "tweed")
        f.box(u, H / 2, deep, 1.1, H - 2, .25, "walnut")
    for u, i in ((0, 1), (W, -1)):  # leather and brass on the corners
        for v, j in ((0, 1), (H, -1)):
            f.box(u + i * 1.5, v + j * 1.3, -2.35, 3.5, 3.1, deep + 2.4, "walnut")
            f.box(u + i * .9, v + j * .8, deep + .05, 2.6, 2.4, .35, "amber")
    for u in (8.6, W - 8.6):  # the hooks for the latches
        f.box(u, H + .15, 1.2, 3.2, .7, 1.8, "amber")
    q = plane(f)
    for u in (14, 42):  # straps over the back
        f.box(u, H / 2, -2.55, 2.4, H, .35, "walnut")
        f.box(u, H + .15, -2.55, 2.4, .35, deep + 2.4, "walnut")
    for u in (1.6, W - 1.6):  # the arms that hold it
        a = f.at(u, 14, -2)
        s.bar(a, (u, T + .6, 17), .6, "aluminium")
    guitar(tilted(f, W / 2 + .6, H / 2 + 1, 0, 6), 11.7, lit)
    if lit:
        s.halo.update(plush=f, H=H)
    return s


if __name__ == "__main__":
    s = build()
    import collections
    json.dump(dict(size=(W, D, T), parts=s.parts, texts=s.texts), open("store.json", "w"))
    print(len(s.parts), dict(collections.Counter(p["group"] for p in s.parts)))
