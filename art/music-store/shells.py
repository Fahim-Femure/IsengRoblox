"""The five studios of Rent the Studio, each one a giant piece of studio gear.

Only what the engine has: blocks, wedges, cylinders, balls, in plain colours of config/town. Coordinates as in
src/server/lib/Shells.luau: x from the left wall as seen from the street, y from the ground, z from the front.
Every piece has a group: Walls, Front, Roof (what client/world/Roofs takes away) and `spin` where it can move.
"""
import math

C = dict(charcoal="#2B2A2E", graphite="#45434A", walnut="#6F4429", oak="#B9844F", cream="#F3E7D1", chalk="#FAF6EF",
         amber="#F2A33A", tomato="#DE5A3E", mustard="#E9C24A", teal="#2E8C86", linen="#CDBB9E", seam="#B09F86",
         aluminium="#C4BEB6", lamp="#FFE3B0", glass="#A9D3DC", fern="#66825A")
DOOR_W, DOOR_H = 8, 9.4
SIZE = dict(garage_booth=(36, 32, 15), practice_room=(44, 36, 16), band_room=(52, 40, 18),
            recording_studio=(60, 48, 20), pro_studio=(72, 52, 22))
FLOOR = dict(garage_booth="#9A948C", practice_room="#B9844F", band_room="#A06F43", recording_studio="#C08D56",
             pro_studio="#6F4429")
SILL = 1.2
import os
KIT = os.environ.get("KIT", "walnut")  # the shells of the drums on the Band Room


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def unit(a):
    n = math.sqrt(sum(v * v for v in a))
    return tuple(v / n for v in a)


def neg(a):
    return tuple(-v for v in a)


class Shell:
    def __init__(self, kind):
        self.kind = kind
        self.w, self.d, self.t = SIZE[kind]
        self.x0, self.x1 = (self.w - DOOR_W) / 2, (self.w + DOOR_W) / 2
        self.parts, self.texts, self.group = [], [], "Walls"

    # Axes are columns: where the part's own X, Y and Z point, in (left, up, away) of the frame.
    def put(self, shape, center, size, X, Y, Z, color, mat="SmoothPlastic", clear=0, solid=False, tag=None):
        if color in C:
            color = C[color]
        x, y, z = center
        self.parts.append(dict(shape=shape, at=[-x, y, z, X[0], Y[0], Z[0], X[1], Y[1], Z[1], X[2], Y[2], Z[2]],
                               size=list(size), color=color, material=mat, clear=clear, solid=solid,
                               group=self.group, tag=tag))

    def box(self, x, y, z, w, h, d, color, mat="SmoothPlastic", **k):
        """x, z: middle; y: underside."""
        self.put("Block", (x, y + h / 2, z), (w, h, d), (1, 0, 0), (0, 1, 0), (0, 0, 1), color, mat, **k)

    def span(self, x0, x1, y0, y1, z0, z1, color, mat="SmoothPlastic", **k):
        self.box((x0 + x1) / 2, y0, (z0 + z1) / 2, x1 - x0, y1 - y0, z1 - z0, color, mat, **k)

    def drum(self, x, y, z, r, h, color, mat="SmoothPlastic", **k):
        self.put("Cylinder", (x, y + h / 2, z), (h, 2 * r, 2 * r), (0, 1, 0), (-1, 0, 0), (0, 0, 1), color, mat, **k)

    def bar(self, a, b, thick, color, mat="SmoothPlastic", **k):
        A, B = (-a[0], a[1], a[2]), (-b[0], b[1], b[2])
        v = tuple(q - p for p, q in zip(A, B))
        X = unit(v)
        up = (1, 0, 0) if abs(X[1]) > .99 else (0, 1, 0)
        Z = unit(cross(X, up))
        Y = cross(Z, X)
        n = math.sqrt(sum(q * q for q in v))
        self.put("Cylinder", tuple((p + q) / 2 for p, q in zip(a, b)), (n, thick, thick), X, Y, Z, color, mat, **k)

    def ball(self, x, y, z, r, color, mat="SmoothPlastic", **k):
        self.put("Ball", (x, y, z), (2 * r,) * 3, (1, 0, 0), (0, 1, 0), (0, 0, 1), color, mat, **k)

    def wedge(self, center, thick, rise, run, up, corner, color, mat="SmoothPlastic", **k):
        """The right angle lies at -up, +corner (directions as (right, up, away) seen from the street)."""
        Y = (-up[0], up[1], up[2])
        Z = (-corner[0], corner[1], corner[2])
        self.put("WedgePart", center, (thick, rise, run), cross(Y, Z), Y, Z, color, mat, **k)

    def face(self, name, **k):
        w, d = self.w, self.d
        if name == "front":
            return Face(self, (0, 0, 0), (1, 0, 0), (0, 1, 0))
        if name == "back":
            return Face(self, (w, 0, d), (-1, 0, 0), (0, 1, 0))
        if name == "left":
            return Face(self, (0, 0, d), (0, 0, -1), (0, 1, 0))
        if name == "right":
            return Face(self, (w, 0, 0), (0, 0, 1), (0, 1, 0))
        # A slope from (y0, z0) at the front up to (y1, z1).
        y0, z0, y1, z1 = k["at"]
        return Face(self, (0, y0, z0), (1, 0, 0), unit((0, y1 - y0, z1 - z0)))


class Face:
    """A flat side of the house: u to the right and v up as somebody sees it who looks at it, n out of it."""

    def __init__(self, s, origin, u, v):
        self.s, self.o, self.u, self.v = s, origin, u, v
        U, V = (-u[0], u[1], u[2]), (-v[0], v[1], v[2])
        N = cross(U, V)
        self.U, self.V, self.N = U, V, N
        self.n = (-N[0], N[1], N[2])

    def at(self, u, v, n):
        return tuple(self.o[i] + self.u[i] * u + self.v[i] * v + self.n[i] * n for i in range(3))

    def box(self, u, v, n, w, h, deep, color, mat="SmoothPlastic", turn=0, **k):
        """u, v: middle; n: how far its back is from the wall; turn: counter-clockwise."""
        a = math.radians(turn)
        X = tuple(math.cos(a) * p + math.sin(a) * q for p, q in zip(self.U, self.V))
        Y = tuple(-math.sin(a) * p + math.cos(a) * q for p, q in zip(self.U, self.V))
        self.s.put("Block", self.at(u, v, n + deep / 2), (w, h, deep), X, Y, self.N, color, mat, **k)

    def disc(self, u, v, n, r, deep, color, mat="SmoothPlastic", **k):
        self.s.put("Cylinder", self.at(u, v, n + deep / 2), (deep, 2 * r, 2 * r), self.N, self.U, self.V, color, mat,
                   **k)

    def rod(self, u0, v0, u1, v1, n, thick, color, mat="SmoothPlastic", **k):
        self.s.bar(self.at(u0, v0, n), self.at(u1, v1, n), thick, color, mat, **k)

    def tri(self, u, v, n, run, rise, deep, cu, cv, color, mat="SmoothPlastic", **k):
        """A right triangle whose box has its middle at u, v; the right angle lies at (cu, cv), each 1 or -1."""
        Y = tuple(-cv * p for p in self.V)
        Z = tuple(cu * p for p in self.U)
        self.s.put("WedgePart", self.at(u, v, n + deep / 2), (deep, rise, run), cross(Y, Z), Y, Z, color, mat, **k)

    def text(self, u, v, n, text, high, color, wide=None):
        c = self.at(u, v, n)
        self.s.texts.append(dict(text=text, at=[-c[0], c[1], c[2]], U=self.U, V=self.V, N=self.N, high=high,
                                 color=C.get(color, color), wide=wide, group=self.s.group))


def sides(s, outer, lining, back=None):
    """Back and side walls, as they are now: 0.2 for the town, 0.15 for the room."""
    w, d, T = s.w, s.d, s.t
    s.group = "Walls"
    s.box(w / 2, 0, d - .1, w, T, .2, back or outer, solid=True)
    s.box(w / 2, 0, d - .275, w - .4, T, .15, lining, "Fabric")
    for x, i in ((0, 1), (w, -1)):
        s.box(x + i * .1, 0, (d - .2) / 2, .2, T, d - .2, outer, solid=True)
        s.box(x + i * .275, 0, d / 2, .15, T, d - .4, lining, "Fabric")


def wall(s, a, b, hole, color):
    """The front from x `a` to `b` with one opening, and the glass in it."""
    x0, x1, y0, y1 = hole
    a, b = max(a, .2), min(b, s.w - .2)  # the side walls end at the street
    s.span(a, b, 0, y0, 0, .6, color, solid=True)
    s.span(a, b, y1, s.t, 0, .6, color)
    s.span(a, x0, y0, y1, 0, .6, color, solid=True)
    s.span(x1, b, y0, y1, 0, .6, color, solid=True)
    s.span(x0, x1, y0, y1, .27, .37, "glass", "Glass", clear=.72, solid=True)


def frame(s, hole, color, uprights, n=.18):
    x0, x1, y0, y1 = hole
    f = s.face("front")
    f.box((x0 + x1) / 2, y0, -.3, x1 - x0 + .6, .5, .3 + n + .2, color)
    f.box((x0 + x1) / 2, y1, -.3, x1 - x0 + .6, .5, .3 + n, color)
    for i in range(uprights + 2):
        f.box(x0 + (x1 - x0) * i / (uprights + 1), (y0 + y1) / 2, -.3, .36, y1 - y0, .3 + n, color)


def door(s, color, trim):
    s.group = "Front"
    s.span(s.x0, s.x1, DOOR_H, s.t, 0, .6, color)
    s.box(s.w / 2, DOOR_H - .2, .2, DOOR_W, .3, .6, trim)
    for x in (s.x0 + .15, s.x1 - .15):
        s.box(x, 0, .22, .4, DOOR_H, .62, trim, solid=True)


def ceiling(s, color, cloud, rows):
    """As it is now: a slab, sound clouds and lamps."""
    s.group = "Roof"
    w, d, T = s.w, s.d, s.t
    s.box(w / 2, T, d / 2, w, .3, d, color)
    for i in range(rows):
        z = d * (i + .5) / rows
        s.box(w / 2, T - .9, z, w * .55, .35, d / rows * .55, cloud, "Fabric")
        for side in (-1, 1):
            s.box(w / 2 + side * w * .36, T - .12, z, .5, .12, d / rows * .6, "lamp", "Neon")


# 1. A combo amplifier ---------------------------------------------------------------------------------------------
def garage_booth():
    s = Shell("garage_booth")
    w, d, T = s.w, s.d, s.t
    sides(s, "tomato", "#8E857C")
    s.group = "Front"
    a = 4.8  # from the middle of a loudspeaker to its edge
    leg = a - a * math.tan(math.pi / 8)
    f = s.face("front")
    for x0, x1, x in ((0, s.x0, 7.2), (s.x1, w, w - 7.2)):
        y = 6.6
        wall(s, x0, x1, (x - a, x + a, y - a, y + a), "linen")
        for cu in (-1, 1):
            for cv in (-1, 1):
                f.tri(x + cu * (a - leg / 2), y + cv * (a - leg / 2), -.6, leg, leg, .6, cu, cv, "linen")
        for i in range(8):  # the basket
            q = math.radians(45 * i)
            f.box(x + math.sin(q) * a, y + math.cos(q) * a, -.3, 4.35, .8, .75, "charcoal", turn=-45 * i)
        for turn in (0, 90):
            f.box(x, y, -.28, 2 * a, .3, .3, "charcoal", turn=turn)
        f.disc(x, y, -.25, 1.9, .5, "charcoal")
        f.disc(x, y, .1, 1.15, .35, "aluminium")
    door(s, "linen", "charcoal")
    s.bar((s.x0 + .2, DOOR_H - .5, 1.4), (s.x1 - .2, DOOR_H - .5, 1.4), 1.5, "aluminium")  # the rolled up door
    s.box(w / 2, DOOR_H - 1.5, .8, DOOR_W - .5, .35, .2, "aluminium")
    # The cabinet round the cloth, with its piping.
    for u in (.6, w - .6):
        f.box(u, T / 2, 0, 1.2, T, .7, "tomato")
    for u, i in ((1.32, 1), (w - 1.32, -1)):
        f.box(u, 6.9, 0, .24, 11, .4, "chalk")
    for u0, u1 in ((1.2, s.x0), (s.x1, w - 1.2)):
        f.box((u0 + u1) / 2, .5, 0, u1 - u0, 1, .5, "charcoal")
    f.box(w / 2, 13.6, 0, w - 2.4, 2.6, .55, "charcoal")
    f.box(w / 2, 12.2, 0, w - 2.4, .24, .62, "chalk")
    f.text(w / 2, 13.6, .57, "GARAGE BOOTH", 1.55, "cream", wide=20)
    ceiling(s, "#C9B79A", "#4C4A55", 2)
    # The head: the panel with the knobs leans back.
    y0, rise, run = T + .3, 6.2, 5.2
    s.span(0, w, y0, y0 + rise, run, d, "tomato")
    s.wedge((w / 2, y0 + rise / 2, run / 2), w - 2.4, rise, run, (0, 1, 0), (0, 0, 1), "charcoal")
    for x in (.6, w - .6):
        s.wedge((x, y0 + rise / 2 + .25, run / 2 - .35), 1.2, rise + .5, run + .5, (0, 1, 0), (0, 0, 1), "tomato")
    p = s.face("slope", at=(y0, 0, y0 + rise, run))
    long = math.hypot(rise, run)
    p.box(w / 2, long * .5, 0, w - 5, long * .72, .18, "cream")
    for i, u in enumerate((6, 10.2, 14.4, 18.6, 22.8, 27)):
        p.disc(u, long * .5, .18, 1.35, .9, "charcoal")
        turn = (-40, 25, 60, -10, 35, -65)[i]
        q = math.radians(turn)
        p.box(u - math.sin(q) * .72, long * .5 + math.cos(q) * .72, 1.08, .28, 1.1, .12, "chalk", turn=turn)
    p.disc(31, long * .5, .18, .95, .5, "aluminium")
    p.disc(31, long * .5, .68, .66, .35, "amber", "Neon")
    top = y0 + rise
    for x in (9, w - 9):  # the handle
        s.box(x, top, 15, 1.6, 2.2, 3, "aluminium")
    s.box(w / 2, top + 1.7, 15, 18, .9, 2.2, "charcoal")
    for x in (.7, w - .7):  # corners
        for z in (d - .7, run + .5):
            s.box(x, top - 1.5, z, 1.9, 1.9, 1.9, "aluminium")
    s.group = "Walls"
    b = s.face("back")
    b.box(w / 2, 8.2, 0, w - 5, 9.6, .3, "charcoal")
    for i in range(4):
        b.box(w / 2, 5.4 + i * 1.9, .3, w - 9, .6, .15, "graphite")
    for name in ("left", "right"):
        g = s.face(name)
        g.box(d / 2, 10.4, 0, 7.4, 3, .3, "charcoal")
        g.box(d / 2, 10.4, .3, 5.4, .8, .45, "aluminium")
        g.box(d / 2, .5, 0, d - .4, 1, .3, "charcoal")
    return s


# 2. A metronome over a keyboard -------------------------------------------------------------------------------------
def practice_room():
    s = Shell("practice_room")
    w, d, T = s.w, s.d, s.t
    sides(s, "teal", "#5E7F7B")
    s.group = "Front"
    f = s.face("front")
    for a, b in ((0, s.x0), (s.x1, w)):
        hole = (a + 1.7, b - 1.7, 2.2, 9.2)
        wall(s, a, b, hole, "teal")
        frame(s, hole, "cream", 3)
        f.box((a + b) / 2, .75, 0, b - a, 1.5, .35, "charcoal")
    door(s, "teal", "cream")
    # The keys: an awning, over the whole front.
    s.group = "Roof"
    p = s.face("slope", at=(12.9, -2.9, 15.4, .3))
    long = math.hypot(2.5, 3.2)
    n = 15
    each = w / n
    p.box(w / 2, long / 2, -.5, w + .4, long, .5, "charcoal")
    for i in range(n):
        p.box((i + .5) * each, long / 2 - .1, 0, each - .2, long + .2, .4, "chalk")
    for i in range(1, n):
        if i % 7 not in (3, 0):
            p.box(i * each, long * .66, .4, each * .56, long * .68, .4, "charcoal")
    ceiling(s, "cream", "#3F5A57", 3)
    s.span(.6, w - .6, T + .3, T + .6, .6, d - .6, "graphite")
    for x0, x1, z0, z1 in ((-.3, w + .3, -.3, .7), (-.3, w + .3, d - .7, d + .3), (-.3, .7, .7, d - .7),
                           (w - .7, w + .3, .7, d - .7)):
        s.span(x0, x1, T, T + 2, z0, z1, "cream")
    f.box(w / 2, T + 1.55, .3, 23, 3.1, .5, "charcoal")
    f.text(w / 2, T + 1.55, .82, "PRACTICE ROOM", 1.6, "cream", wide=20.5)
    # The metronome.
    cx, z0, z1 = w / 2, 6.5, 16.5
    zc, deep = (z0 + z1) / 2, z1 - z0
    y = T + .6
    s.span(cx - 9.4, cx + 9.4, y, y + 2.6, z0 - .8, z1 + .8, "charcoal")
    y += 2.6
    high, low, tip = 20, 15.6, 6
    s.span(cx - tip / 2, cx + tip / 2, y, y + high, z0, z1, "walnut")
    run = (low - tip) / 2
    m = Face(s, (0, 0, z0), (1, 0, 0), (0, 1, 0))
    for i in (-1, 1):
        s.wedge((cx + i * (tip + run) / 2, y + high / 2, zc), deep, high, run, (0, 1, 0), (-i, 0, 0), "walnut")
    fh, flow, ftip = 16.4, 12.4, 4.6
    frun = (flow - ftip) / 2
    m.box(cx, y + 1.4 + fh / 2, 0, ftip, fh, .3, "cream")
    for i in (-1, 1):
        m.tri(cx + i * (ftip + frun) / 2, y + 1.4 + fh / 2, 0, frun, fh, .3, -i, -1, "cream")
    m.box(cx, y + 9.8, .3, .9, 14, .12, "charcoal")
    for i in range(6):
        v = y + 5.4 + i * 2
        wide = 3.1 if i % 2 == 0 else 1.7
        for side in (-1, 1):
            m.box(cx + side * (.9 + wide * .28), v, .3, wide * .5, .34, .1, "charcoal")
    q = math.radians(17)
    px, py = cx, y + 2.6
    m.rod(px, py, px + math.sin(q) * 18.6, py + math.cos(q) * 18.6, .95, .5, "aluminium", tag="pendulum")
    m.box(px + math.sin(q) * 11.4, py + math.cos(q) * 11.4, .6, 3.4, 2.6, .9, "amber", turn=-17, tag="pendulum")
    m.disc(px, py, .3, 1.15, 1, "tomato")
    s.span(cx - tip / 2 - .5, cx + tip / 2 + .5, y + high, y + high + 1.3, z0 - .5, z1 + .5, "charcoal")
    s.box(cx, y + 2, z1 + .1, 8, 10, .3, "charcoal")
    s.bar((cx + 6, y + 5, zc), (cx + 9.4, y + 5, zc), .9, "aluminium")  # the key that winds it up
    s.box(cx + 9.6, y + 3.4, zc, .7, 3.2, 1.5, "amber")
    # A practice pad and its sticks, for who looks down.
    s.drum(w - 10, T + .6, d - 9.5, 5, .9, "charcoal")
    s.drum(w - 10, T + 1.5, d - 9.5, 4.2, .25, "linen")
    s.bar((w - 14.5, T + 2.1, d - 12), (w - 5.6, T + 2.1, d - 8.4), .55, "oak")
    s.bar((w - 14, T + 2.1, d - 7.4), (w - 5.4, T + 2.1, d - 10.4), .55, "oak")
    # Sampler pads on both sides, a scale of bars at the back.
    s.group = "Walls"
    for name in ("left", "right"):
        g = s.face(name)
        g.box(d / 2, 7.6, 0, 23.4, 12, .25, "charcoal")
        for i, color in enumerate(("cream", "amber", "cream", "tomato", "mustard", "cream", "tomato", "cream")):
            g.box(d / 2 + (i % 4 - 1.5) * 5.6, 4.8 + i // 4 * 5.6, .25, 4.7, 4.7, .4, color)
    b = s.face("back")
    for i, h in enumerate((3, 5, 8, 11, 9, 12, 7, 4)):
        b.box(w / 2 + (i - 3.5) * 4.6, 1.6 + h / 2, 0, 3.2, h, .3, "amber" if h > 10 else "cream")
    return s


# 3. A drum, with the whole kit on it ----------------------------------------------------------------------------------
def band_room():
    s = Shell("band_room")
    w, d, T = s.w, s.d, s.t
    sides(s, "mustard", "#5A2F33")
    s.group = "Front"
    f = s.face("front")
    for a, b in ((0, s.x0), (s.x1, w)):
        hole = (a + 2.5, b - 2.5, 2.3, 9.2)
        wall(s, a, b, hole, "mustard")
        frame(s, hole, "charcoal", 3)
        for i in range(3):  # air holes with a light behind them
            u = (a + b) / 2 + (i - 1) * 5.6
            f.disc(u, 13, 0, 1.75, .35, "charcoal")
            f.disc(u, 13, .2, 1.25, .25, "lamp", "Neon")
    door(s, "mustard", "charcoal")
    for side in (-1, 1):  # crossed sticks over the door
        f.rod(w / 2 - side * 4, 11.9 + .2, w / 2 + side * 3.6, 15.9, .5 + .25 * side, .62, "oak")
        f.disc(w / 2 + side * 3.75, 15.98, .15 + .25 * side, .58, .7, "chalk")
    # Hoops and lugs of the shell the house is.
    lugs = [(f, u) for u in (1.2, s.x0 - 1.2, s.x1 + 1.2, w - 1.2)]
    s.group = "Front"
    for a, b in ((-.5, s.x0), (s.x1, w + .5)):
        f.box((a + b) / 2, .8, 0, b - a, 1.6, .5, "chalk")
    for g, u in lugs:
        g.rod(u, 1.6, u, T - 1.4, .42, .4, "aluminium")
        g.box(u, 9.2, 0, 1.2, 2.8, .7, "aluminium")
    s.group = "Walls"
    for name, long in (("left", d), ("right", d), ("back", w)):
        g = s.face(name)
        g.box(long / 2, .8, 0, long, 1.6, .5, "chalk")
        n = 4 if long == d else 5
        for i in range(n):
            u = long * (i + .5) / n
            g.rod(u, 1.6, u, T - 1.4, .42, .4, "aluminium")
            g.box(u, 9.2, 0, 1.2, 2.8, .7, "aluminium")
    ceiling(s, "#3B3138", "#A83F3A", 3)
    s.span(-.7, w + .7, T - 1.4, T + 1, -.7, .5, "chalk")
    s.span(-.7, w + .7, T - 1.4, T + 1, d - .3, d + .7, "chalk")
    for x0, x1 in ((-.7, .3), (w - .3, w + .7)):
        s.span(x0, x1, T - 1.4, T + 1, .5, d - .3, "chalk")
    s.span(.3, w - .3, T + .3, T + .6, .7, d - .3, "graphite")
    y = T + .6
    s.span(4, w - 4, y, y + 1, 3, 32, "charcoal")
    y += 1
    # The kick drum.
    r, cx, cy = 7.4, w / 2, y + 7.9
    k = Face(s, (0, 0, 5), (1, 0, 0), (0, 1, 0))
    k.disc(cx, cy, -11, r, 11, KIT)
    k.disc(cx, cy, -.4, r + .5, 1.2, "chalk")
    k.disc(cx, cy, -11.8, r + .5, 1.2, "chalk")
    k.disc(cx, cy, .8, r - .4, .15, "cream")
    k.disc(cx, cy, .95, 5.9, .08, KIT)
    k.disc(cx, cy, 1.03, 5.45, .08, "cream")
    k.text(cx, cy + 1.35, 1.13, "BAND", 2.5, "charcoal", wide=7.4)
    k.text(cx, cy - 1.35, 1.13, "ROOM", 2.5, "charcoal", wide=7.4)
    for i in (-1, 1):
        s.bar((cx + i * 5.6, cy - 4, 7), (cx + i * 9, y, 4.4), .6, "aluminium")
        # Rack toms, leaning to the drummer.
        tx, ty, tz = cx + i * 4.6, cy + r + 1.6, 10.6
        dx, dy, dz = i * .06, .94, .34
        s.bar((tx, ty, tz), (tx + dx * 4.6, ty + dy * 4.6, tz + dz * 4.6), 8, KIT)
        for q in (.2, 4.4):
            s.bar((tx + dx * (q - .4), ty + dy * (q - .4), tz + dz * (q - .4)),
                  (tx + dx * (q + .4), ty + dy * (q + .4), tz + dz * (q + .4)), 8.6, "chalk")
        s.bar((cx + i * 1.2, cy + r - 1, 11.4), (cx + i * 3, ty + 1.4, 11.6), .7, "aluminium")
        # Floor toms.
        fx, fz = cx + i * 14.6, 15.5
        s.drum(fx, y + 2.2, fz, 5.3, 7.4, KIT)
        for q in (2.1, 8.9):
            s.drum(fx, y + q, fz, 5.7, .8, "chalk")
        for k3 in range(3):
            g = math.radians(120 * k3 + 30)
            s.drum(fx + 5.5 * math.cos(g), y, fz + 5.5 * math.sin(g), .32, 6, "aluminium")
        # Cymbals.
        px, pz, top = cx + i * 17.2, 25.5, y + 19.6 + i
        s.drum(px, y, pz, .4, top - y, "aluminium")
        for k3 in range(3):
            g = math.radians(120 * k3 + 90)
            s.bar((px, y + 4, pz), (px + 3.6 * math.cos(g), y + .2, pz + 3.6 * math.sin(g)), .45, "aluminium")
        n = unit((-i * .2, 1, -.2))
        s.bar((px, top, pz), tuple(p + q * .4 for p, q in zip((px, top, pz), n)), 12.6, "amber", tag="cymbal")
        s.bar(tuple(p + q * .4 for p, q in zip((px, top, pz), n)),
              tuple(p + q * 1.1 for p, q in zip((px, top, pz), n)), 3, "mustard", tag="cymbal")
    s.drum(cx, y, 26.5, .7, 3.6, "aluminium")  # the stool
    s.drum(cx, y + 3.6, 26.5, 2.7, 1.3, "charcoal")
    return s


# 4. A tape machine --------------------------------------------------------------------------------------------------
def recording_studio():
    s = Shell("recording_studio")
    w, d, T = s.w, s.d, s.t
    sides(s, "walnut", "#CDB792", back="cream")
    s.group = "Front"
    f = s.face("front")
    for a, b, i in ((0, s.x0, 1), (s.x1, w, -1)):
        x0, x1 = (a + 3.4, b - 2.4) if i == 1 else (a + 2.4, b - 3.4)
        hole = (x0, x1, 2.4, 9.4)
        wall(s, a, b, hole, "cream")
        frame(s, hole, "walnut", 3)
        f.box((a + b) / 2, .75, 0, b - a, 1.5, .35, "charcoal")
        # A level meter with a needle.
        u, v = (x0 + x1) / 2, 14.9
        f.box(u, v, 0, 13.4, 6.8, .4, "charcoal")
        f.box(u, v, .4, 12.2, 5.6, .12, "lamp", "Neon")
        for j in range(7):
            q = math.radians(-48 + 16 * j)
            f.box(u + math.sin(q) * 5.9, v - 3.2 + math.cos(q) * 5, .52, .34, .95, .08,
                  "tomato" if j > 4 else "charcoal", turn=-math.degrees(q) * .85)
        q = math.radians(22 if i == 1 else 8)
        f.rod(u, v - 2.6, u + math.sin(q) * 4.7, v - 2.6 + math.cos(q) * 4.7, .72, .26, "charcoal", tag="needle")
        f.disc(u, v - 2.55, .52, .8, .3, "charcoal")
    door(s, "cream", "walnut")
    f.box(w / 2, 14.9, 0, 15.4, 3.8, .5, "charcoal")  # the buttons of the tape machine
    for i in range(5):
        u = w / 2 + (i - 2) * 2.86
        f.box(u, 14.9, .5, 2.4, 2.8, 1.1, "tomato" if i == 4 else "chalk")
        if i == 4:
            f.disc(u, 14.9, 1.6, .65, .08, "chalk")
        elif i == 2:
            f.tri(u - .1, 15.2, 1.6, 1.2, .62, .08, -1, -1, "charcoal")
            f.tri(u - .1, 14.6, 1.6, 1.2, .62, .08, -1, 1, "charcoal")
        elif i == 3:
            f.box(u, 14.9, 1.6, 1, 1, .08, "charcoal")
        else:  # back and forward: an arrow against a line
            q = 1 if i == 1 else -1
            f.tri(u - q * .15, 15.2, 1.6, .95, .62, .08, -q, -1, "charcoal")
            f.tri(u - q * .15, 14.6, 1.6, .95, .62, .08, -q, 1, "charcoal")
            f.box(u + q * .52, 14.9, 1.6, .28, 1.24, .08, "charcoal")
    ceiling(s, "#E7DCC4", "#7C8C6A", 4)
    # The deck, upright at the front, falling away to the back.
    y, high, thick, tail = T + .3, 19, 6, 4.4
    s.span(1.4, w - 1.4, y, y + high, 0, thick, "cream")
    s.span(1.4, w - 1.4, y, y + tail, thick, d, "cream")
    s.wedge((w / 2, y + tail + (high - tail) / 2, (thick + d) / 2), w - 2.8, high - tail, d - thick, (0, 1, 0),
            (0, 0, -1), "cream")
    for x in (.575, w - .575):
        s.span(x - .825, x + .825, y - .3, y + high + .8, -.7, thick, "walnut")
        s.span(x - .825, x + .825, y - .3, y + tail + .8, thick, d, "walnut")
        s.wedge((x, y + tail + .8 + (high - tail) / 2, (thick + d) / 2), 1.65, high - tail, d - thick, (0, 1, 0),
                (0, 0, -1), "walnut")
    f.box(w / 2, y + high / 2, 0, w - 5, high - 1.8, .3, "charcoal")
    reels = (14.6, w - 14.6)
    v = y + 10.2
    for i, u in enumerate(reels):
        f.disc(u, v, .3, 6.3 if i == 0 else 5, 1, "walnut")
        f.disc(u, v, 1.3, 7.5, .3, "aluminium")
        for j in range(3):
            q = math.radians(120 * j + (10 if i == 0 else 48))
            f.disc(u + math.sin(q) * 4.35, v + math.cos(q) * 4.35, 1.5, 1.95, .14, "charcoal", tag="reel")
        f.disc(u, v, 1.55, 1.75, .35, "amber")
        f.disc(u, v, 1.9, .6, .2, "charcoal")
    # The tape goes past the heads.
    low = y + 3.4
    for u in (23.4, w - 23.4):
        f.disc(u, low, .3, 1, 1.2, "aluminium")
    f.box(w / 2, low + .5, .3, 9.6, 3.2, 1.5, "aluminium")
    f.box(w / 2, low + 1.2, 1.8, 7.6, .8, .1, "tomato")
    f.rod(reels[0] - 1.4, v - 7, 23.4, low - .9, .8, .32, "walnut")
    f.rod(w - reels[0] + 1.4, v - 5.6, w - 23.4, low - .9, .8, .32, "walnut")
    f.rod(23.4, low - .95, w - 23.4, low - .95, .8, .32, "walnut")
    f.box(w / 2, y + 14.4, .3, 14.6, 5.2, .35, "cream")
    f.text(w / 2, y + 15.6, .67, "RECORDING", 1.75, "charcoal", wide=12.8)
    f.text(w / 2, y + 13.3, .67, "STUDIO", 1.75, "charcoal", wide=12.8)
    # Slots in the slope, for who looks down.
    p = Face(s, (w, y + tail, d), (-1, 0, 0), unit((0, high - tail, thick - d)))
    long = math.hypot(high - tail, d - thick)
    for i in range(5):
        p.box(w / 2, long * .24 + i * 4.6, 0, w - 22, 1.5, .16, "charcoal")
    s.group = "Walls"
    b = s.face("back")
    b.box(w / 2, .75, 0, w, 1.5, .3, "charcoal")
    b.box(w / 2, 10.5, 0, w - 14, 9, .25, "charcoal")
    for i in range(4):
        b.box(w / 2, 7.5 + 2 * i, .25, w - 19, .8, .15, "graphite")
    for name in ("left", "right"):
        g = s.face(name)
        g.box(d / 2, .75, 0, d - .4, 1.5, .3, "charcoal")
        g.box(d / 2, 11.4, 0, 12, 3.6, .25, "charcoal")
        g.box(d / 2, 11.4, .25, 9.4, 1, .5, "aluminium")
    return s


# 5. A mixing desk under a microphone -----------------------------------------------------------------------------------
def pro_studio():
    s = Shell("pro_studio")
    w, d, T = s.w, s.d, s.t
    sides(s, "charcoal", "#3A3540")
    s.group = "Front"
    f = s.face("front")
    for a, b, i in ((0, s.x0, -1), (s.x1, w, 1)):
        hole = (a + 2.4, b - 2.4, 1.6, 9.5)
        wall(s, a, b, hole, "charcoal")
        frame(s, hole, "amber", 4)
        # Level lights, louder away from the door.
        start = s.x0 - 1.8 if i < 0 else s.x1 + 1.8
        f.box((a + b) / 2, 15.4, 0, b - a - 1.6, 5.4, .3, "graphite")
        for j in range(10):
            color = "lamp" if j < 6 else "amber" if j < 8 else "tomato"
            f.box(start + i * (j + .5) * 2.88, 15.4, .3, 2.1, 3.8, .3, color, "Neon")
    door(s, "charcoal", "amber")
    f.box(w / 2, 15.4, 0, 10, 5.4, .45, "cream")
    f.disc(w / 2, 15.4, .45, 2.1, .3, "charcoal")
    f.disc(w / 2, 15.4, .7, 1.45, .25, "tomato", "Neon")
    ceiling(s, "#2F2B34", "#6A6272", 4)
    y = T + .3
    # The desk.
    rise, run, front = 11, 13.5, -1.4
    s.span(0, w, y - .3, y + .7, front, 0, "cream")
    y += .7
    s.span(1.5, w - 1.5, y - .7, y + rise, front + run, d - 1.5, "charcoal")
    s.wedge((w / 2, y + rise / 2, front + run / 2), w - 3, rise, run, (0, 1, 0), (0, 0, 1), "graphite")
    for x in (.75, w - .75):
        s.span(x - .75, x + .75, y - .7, y + rise + .9, front + run, d - 1, "cream")
        s.wedge((x, y + rise / 2 + .45, front + run / 2 - .35), 1.5, rise + .9, run + .7, (0, 1, 0), (0, 0, 1), "cream")
    p = s.face("slope", at=(y, front, y + rise, front + run))
    long = math.hypot(rise, run)
    heights = (4.6, 7.2, 5.4, 8.6, 6.4, 8, 5, 6.8, 4)
    caps = ("cream", "cream", "amber", "cream", "tomato", "cream", "amber", "cream", "cream")
    for i in range(9):
        u = w / 2 + (i - 4) * 7.4
        p.box(u, 6.2, 0, .9, 8.6, .14, "charcoal")
        p.box(u, heights[i], .14, 4, 2.1, 1.3, caps[i], tag="fader")
        p.disc(u, 13.6, 0, 1.75, 1.1, ("teal", "cream", "teal")[i % 3])
        q = (-50, 30, 65, -15, 0, 40, -60, 20, -30)[i]
        p.box(u - math.sin(math.radians(q)) * .95, 13.6 + math.cos(math.radians(q)) * .95, 1.1, .34, 1.4, .1,
              "charcoal", turn=q)
    # The bridge with the name.
    top = y + rise
    s.span(12, w - 12, top, top + 5, front + run + .4, front + run + 4.4, "charcoal")
    g = Face(s, (0, 0, front + run + .4), (1, 0, 0), (0, 1, 0))
    g.box(w / 2, top + 2.5, 0, 44, 3.6, .25, "cream")
    g.text(w / 2, top + 2.5, .27, "PRO STUDIO", 2.5, "charcoal", wide=26)
    # The microphone: two half rounds with a block between them, ribs in front and behind.
    cx, cz, deep, r = w / 2, 33, 11, 9
    s.drum(cx, top, cz, 9.5, 1.4, "graphite")
    s.drum(cx, top + 1.4, cz, 7.2, 1.2, "amber")
    s.drum(cx, top + 2.6, cz, 2.2, 6, "aluminium")
    s.box(cx, top + 6.4, cz, 7, 3.4, 7, "charcoal")
    low = top + 8 + r
    high = low + 13
    m = Face(s, (0, 0, cz - deep / 2), (1, 0, 0), (0, 1, 0))
    back = Face(s, (2 * cx, 0, cz + deep / 2), (-1, 0, 0), (0, 1, 0))
    for v in (low, high):
        m.disc(cx, v, -deep, r, deep, "aluminium")
    s.span(cx - r, cx + r, low, high, cz - deep / 2, cz + deep / 2, "aluminium")
    mid = (low + high) / 2
    for g in (m, back):
        g.disc(cx, high, 0, r - 1.1, .22, "charcoal")
        g.disc(cx, low, 0, r - 1.1, .22, "charcoal")
        g.box(cx, mid, 0, 2 * r - 2.2, high - low, .22, "charcoal")
        for i in range(-2, 3):
            u = i * 2.9
            half = math.sqrt((r - .6) ** 2 - (abs(u) + .7) ** 2)
            g.box(cx + u, mid, .22, 1.4, high - low + 2 * half, .7, "chalk")
        g.box(cx, mid, 0, 2 * r + 1.4, 4.2, 1.5, "amber")
    s.span(cx - r - .7, cx + r + .7, mid - 2.1, mid + 2.1, cz - deep / 2, cz + deep / 2, "amber")
    m.disc(cx, mid, 1.5, 1.5, .4, "charcoal")
    m.disc(cx, mid, 1.9, 1, .25, "tomato", "Neon")
    s.group = "Walls"
    for name in ("left", "right"):
        g = s.face(name)
        for i in range(2):
            v = 6.4 + i * 8.6
            g.box(d / 2, v, 0, d - 8, 7.4, .35, "graphite")
            for q in (-1, 1):
                g.box(d / 2 + q * (d / 2 - 6), v, .35, .9, 5.4, .5, "aluminium")
            for q in range(2):
                g.disc(d / 2 - 11.4 + q * 6.4, v, .35, 2.3, .55, ("cream", "amber", "teal")[(i + q) % 3])
            g.box(d / 2 + 7.2, v, .35, 14, 1.8, .15, "lamp" if i else "amber", "Neon")
    b = s.face("back")
    for i in range(3):
        b.box(w / 2, 5 + i * 5.8, 0, w - 8, 4.8, .35, "graphite")
        b.box(w / 2, 5 + i * 5.8, .35, w - 20, 1, .12, "charcoal")
    return s


KINDS = dict(garage_booth=garage_booth, practice_room=practice_room, band_room=band_room,
             recording_studio=recording_studio, pro_studio=pro_studio)

if __name__ == "__main__":
    import collections
    import json
    import sys
    out = {}
    for name, make in KINDS.items():
        s = make()
        out[name] = dict(size=SIZE[name], floor=FLOOR[name], parts=s.parts, texts=s.texts)
        g = collections.Counter(p["group"] for p in s.parts)
        top = max(p["at"][1] + sum(abs(p["at"][6 + i]) * p["size"][i] / 2 for i in range(3)) for p in s.parts)
        lo = [min(p["at"][a] - sum(abs(p["at"][3 + 3 * a + i]) * p["size"][i] / 2 for i in range(3)) for p in s.parts)
              for a in (0, 2)]
        hi = [max(p["at"][a] + sum(abs(p["at"][3 + 3 * a + i]) * p["size"][i] / 2 for i in range(3)) for p in s.parts)
              for a in (0, 2)]
        w, d, _ = SIZE[name]
        print(f"{name:17} {len(s.parts):4} {dict(g)} top {top:.1f}  over: right {-w - lo[0]:.2f}* left {hi[0]:.2f} "
              f"front {-lo[1]:.2f} back {hi[1] - d:.2f}")
    json.dump(out, open(sys.argv[1] if len(sys.argv) > 1 else "shells.json", "w"))
