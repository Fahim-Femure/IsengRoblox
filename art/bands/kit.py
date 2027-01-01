"""Shapes for the special bands (D75), as plain Roblox parts. No Blender and nothing else to install.

A model is a list of parts. Everything is placed as somebody in front of it sees it: u to the right, y up, f towards
them (so the front is +f, and the figure's own left hand is at +u). The game looks along -Z; `Model.lines` turns it round.

    with limb("Head"):                      the R15 part these shapes move with (client/world/Pose)
        box(0, 4.6, 0, 1.4, 1.5, 1.3, SKIN)  middle, width, height, depth, paint, rot=(x, y, z) in degrees
        with live("spin 0 5 0  0 1 0  40"):  and what they do by themselves (client/world/Live)
            ...
"""
import math
from contextlib import contextmanager

LIMBS = (
    "Head", "UpperTorso", "LowerTorso",
    "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot",
)
SMALL = 0.03  # studs; what is smaller in every direction is left out


# ------------------------------------------------------------------ vectors and matrices (rows)
def add(a, b): return (a[0] + b[0], a[1] + b[1], a[2] + b[2])
def sub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def mul(a, k): return (a[0] * k, a[1] * k, a[2] * k)
def dot(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def length(a): return math.sqrt(dot(a, a))
def lerp(a, b, t): return tuple(x + (y - x) * t for x, y in zip(a, b))


def unit(a):
    n = length(a)
    return mul(a, 1 / n) if n > 1e-9 else (0.0, 1.0, 0.0)


def cols(x, y, z):
    """Rotation with these axes."""
    return ((x[0], y[0], z[0]), (x[1], y[1], z[1]), (x[2], y[2], z[2]))


def turn(rot):
    """Rotation from degrees about x, then y, then z."""
    rx, ry, rz = (math.radians(a) for a in rot)
    cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
    return (
        (cz * cy, cz * sy * sx - sz * cx, cz * sy * cx + sz * sx),
        (sz * cy, sz * sy * sx + cz * cx, sz * sy * cx - cz * sx),
        (-sy, cy * sx, cy * cx),
    )


def matmul(a, b):
    return tuple(tuple(sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)) for i in range(3))


def apply(m, v):
    return tuple(m[i][0] * v[0] + m[i][1] * v[1] + m[i][2] * v[2] for i in range(3))


ONE = ((1, 0, 0), (0, 1, 0), (0, 0, 1))


def along(d, up=None):
    """Rotation whose x axis is `d`: a Roblox cylinder lies along its x."""
    x = unit(d)
    up = up or ((0, 1, 0) if abs(x[1]) < 0.9 else (0, 0, 1))
    y = sub(up, mul(x, dot(up, x)))
    y = unit(y)
    return cols(x, y, cross(x, y))


# ------------------------------------------------------------------ paint
class Paint:
    """kind: s smooth plastic, n neon, m metal, g glass, f fabric. clear: 0 solid .. 1 not there."""

    def __init__(self, color, kind="s", clear=0.0):
        self.color, self.kind, self.clear = color.lstrip("#").upper(), kind, clear

    def code(self):
        return f"{self.kind}{self.color}{round(self.clear * 100):02d}"

    def mix(self, other, t):
        a, b = (tuple(int(p.color[i:i + 2], 16) for i in (0, 2, 4)) for p in (self, other))
        return Paint("".join(f"{round(x + (y - x) * t):02X}" for x, y in zip(a, b)), self.kind, self.clear)

    def dark(self, t=0.25): return self.mix(Paint("#15131A"), t)
    def light(self, t=0.25): return self.mix(Paint("#FFF8EC"), t)
    def faded(self, clear): return Paint(self.color, self.kind, clear)
    def neon(self): return Paint(self.color, "n", self.clear)
    def metal(self): return Paint(self.color, "m", self.clear)


# ------------------------------------------------------------------ the model being made
class Part:
    __slots__ = ("kind", "size", "rot", "at", "paint", "limb", "live")

    def __init__(self, kind, size, rot, at, paint, limb, live):
        self.kind, self.size, self.rot, self.at, self.paint, self.limb, self.live = kind, size, rot, at, paint, limb, live


class Model:
    def __init__(self, name):
        self.name, self.parts, self.rig, self.top = name, [], None, None

    def __enter__(self):
        STATE.update(model=self, place=(ONE, (0, 0, 0), 1.0, False), limb=None, live="")
        return self

    def __exit__(self, *_):
        STATE["model"] = None

    def points(self, pick=lambda p: True):
        for p in self.parts:
            if pick(p):
                h = [s / 2 for s in p.size]
                for c in corners(p.kind, h):
                    yield add(p.at, apply(p.rot, c))

    def box(self, pick=lambda p: True):
        pts = list(self.points(pick))
        return tuple(min(p[i] for p in pts) for i in range(3)), tuple(max(p[i] for p in pts) for i in range(3))


STATE = {"model": None, "place": (ONE, (0, 0, 0), 1.0, False), "limb": None, "live": ""}


def corners(kind, h):
    if kind in "SE":
        out = []
        for i in range(8):
            a = math.pi * i / 4
            for b in (-1.1, -0.5, 0, 0.5, 1.1):
                out.append((h[0] * math.cos(a) * math.cos(b), h[1] * math.sin(b), h[2] * math.sin(a) * math.cos(b)))
        return out + [(0, h[1], 0), (0, -h[1], 0)]
    if kind == "C":
        return [(x, math.cos(math.pi * k / 6) * h[1], math.sin(math.pi * k / 6) * h[2]) for x in (-h[0], h[0]) for k in range(12)]
    if kind == "W":
        return [(x, y, z) for x in (-h[0], h[0]) for y, z in ((-h[1], -h[2]), (-h[1], h[2]), (h[1], h[2]))]
    if kind == "K":
        return [(x, -h[1], z) for x in (-h[0], h[0]) for z in (-h[2], h[2])] + [(h[0], h[1], -h[2])]
    return [(x, y, z) for x in (-h[0], h[0]) for y in (-h[1], h[1]) for z in (-h[2], h[2])]


def put(kind, size, rot, at, paint):
    """One part, in the place that is set now."""
    if max(size) < SMALL or min(size) <= 0:
        return
    base, where, scale, flipped = STATE["place"]
    size = tuple(max(s * scale, 0.02) for s in size)
    at = add(where, mul(apply(base, at), scale))
    rot = matmul(base, rot)
    if flipped:  # the left and the right of the whole group are exchanged: `base` holds the mirror
        if kind == "K":  # a corner has no plane that halves it like that: a quarter turn and the other way round
            rot = matmul(rot, ((-1, 0, 0), (0, 1, 0), (0, 0, 1)))
            rot = matmul(rot, ((0, 0, 1), (0, 1, 0), (-1, 0, 0)))
            size = (size[2], size[1], size[0])
        else:
            rot = matmul(rot, ((-1, 0, 0), (0, 1, 0), (0, 0, 1)))
    STATE["model"].parts.append(Part(kind, size, rot, at, paint, STATE["limb"], STATE["live"]))


@contextmanager
def limb(name):
    assert name in LIMBS, name
    before, STATE["limb"] = STATE["limb"], name
    yield
    STATE["limb"] = before


@contextmanager
def live(what):
    """What the parts inside do by themselves (client/world/Live has the list). Points and directions are those of the
    place it is called in."""
    words = what.split()
    base, where, scale, flipped = STATE["place"]
    if words[0] in ("smoke", "spark"):  # how many a second, and the colour
        before = STATE["live"]
        STATE["live"] = (before + " | " if before else "") + what
        yield
        STATE["live"] = before
        return
    n = [float(w) for w in words[1:]]
    if words[0] in ("spin", "swing", "hang"):
        n[:3] = add(where, mul(apply(base, n[:3]), scale))
        if words[0] != "hang":
            n[3:6] = mul(apply(base, n[3:6]), -1 if flipped else 1)
    elif words[0] == "bob":
        n[:3] = mul(apply(base, n[:3]), scale)
    before = STATE["live"]
    # One in another: both, the outer one first.
    STATE["live"] = (before + " | " if before else "") + " ".join([words[0]] + [num(v) for v in n])
    yield
    STATE["live"] = before


@contextmanager
def place(u=0, y=0, f=0, rot=(0, 0, 0), scale=1.0):
    """What is made inside stands here: shapes around their own origin are easier to think of."""
    before = STATE["place"]
    base, where, k, flipped = before
    STATE["place"] = (matmul(base, turn(rot)), add(where, mul(apply(base, (u, y, f)), k)), k * scale, flipped)
    yield
    STATE["place"] = before


@contextmanager
def mirrored(yes=True):
    """The same on the other side: u becomes -u."""
    before = STATE["place"]
    if yes:
        base, where, k, flipped = before
        STATE["place"] = (matmul(base, ((-1, 0, 0), (0, 1, 0), (0, 0, 1))), where, k, not flipped)
    yield
    STATE["place"] = before


# ------------------------------------------------------------------ shapes
def box(u, y, f, w, h, d, paint, rot=(0, 0, 0)):
    put("B", (w, h, d), turn(rot), (u, y, f), paint)


def slab(u0, u1, y0, y1, f0, f1, paint):
    """A box from here to there."""
    box((u0 + u1) / 2, (y0 + y1) / 2, (f0 + f1) / 2, abs(u1 - u0), abs(y1 - y0), abs(f1 - f0), paint)


def ball(u, y, f, r, paint):
    put("S", (2 * r,) * 3, ONE, (u, y, f), paint)


def egg(u, y, f, w, h, d, paint, rot=(0, 0, 0)):
    """An ellipsoid, this wide, high and deep."""
    put("E", (w, h, d), turn(rot), (u, y, f), paint)


AXES = {"u": (1, 0, 0), "y": (0, 1, 0), "f": (0, 0, 1)}


def cyl(u, y, f, r, h, paint, axis="y", rot=(0, 0, 0)):
    put("C", (h, 2 * r, 2 * r), matmul(turn(rot), along(AXES[axis])), (u, y, f), paint)


def rod(a, b, r, paint, over=0.0):
    """A round stick from a to b, `over` longer at both ends."""
    d = sub(b, a)
    if length(d) > 1e-4:
        put("C", (length(d) + 2 * over, 2 * r, 2 * r), along(d), mul(add(a, b), 0.5), paint)


def bar(a, b, w, t, paint, up=None, over=0.0):
    """A flat stick from a to b: `t` thick in the direction `up`, `w` wide across it."""
    d = sub(b, a)
    if length(d) > 1e-4:
        put("B", (length(d) + 2 * over, t, w), along(d, up), mul(add(a, b), 0.5), paint)


def wedge(u, y, f, w, h, d, paint, rot=(0, 0, 0)):
    """A ramp `w` wide that is `h` high at its back (-f) and comes down to the front."""
    # A WedgePart is high at its local +z, which is the back here when it is turned round.
    put("W", (w, h, d), matmul(turn(rot), turn((0, 180, 0))), (u, y, f), paint)


def corner(p, a, b, depth, paint):
    """A right-angled triangle with the corner at p, the legs to a and b, `depth` thick across them: one wedge."""
    y, z = sub(a, p), sub(b, p)
    hy, hz = length(y), length(z)
    if hy < 0.012 or hz < 0.012:
        return
    # The right angle of a WedgePart is at -y, +z.
    y, z = mul(y, 1 / hy), mul(z, -1 / hz)
    z = unit(sub(z, mul(y, dot(y, z))))  # if it is not quite square
    put("W", (depth, hy, hz), cols(cross(y, z), y, z), mul(add(a, b), 0.5), paint)


def triangle(a, b, c, depth, paint):
    """Any triangle in space, `depth` thick: one wedge if it has a right angle, otherwise two."""
    for p, q, r in ((a, b, c), (b, c, a), (c, a, b)):
        if abs(dot(unit(sub(q, p)), unit(sub(r, p)))) < 0.004:
            corner(p, q, r, depth, paint)
            return
    sides = sorted(((a, b, c), (b, c, a), (c, a, b)), key=lambda s: -length(sub(s[1], s[0])))
    a, b, c = sides[0]
    ab = unit(sub(b, a))
    foot = add(a, mul(ab, dot(sub(c, a), ab)))
    corner(foot, c, a, depth, paint)
    corner(foot, c, b, depth, paint)


def _inside(p, a, b, c):
    def side(p, q, r): return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
    return side(a, b, p) > 1e-9 and side(b, c, p) > 1e-9 and side(c, a, p) > 1e-9


def _ears(pts):
    """Cuts an outline into triangles."""
    area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1]))
    left = list(pts) if area > 0 else list(reversed(pts))
    out = []
    while len(left) > 3:
        best = None
        for i in range(len(left)):
            a, b, c = left[i - 1], left[i], left[(i + 1) % len(left)]
            turn_ = (b[0] - a[0]) * (c[1] - b[1]) - (b[1] - a[1]) * (c[0] - b[0])
            if turn_ <= 1e-9 or any(_inside(p, a, b, c) for p in left if p not in (a, b, c)):
                continue
            sides = [math.dist(a, b), math.dist(b, c), math.dist(c, a)]
            s = sum(sides) / 2
            thin = math.sqrt(max(0, s * (s - sides[0]) * (s - sides[1]) * (s - sides[2]))) / max(sides) ** 2
            if best is None or thin > best[0]:
                best = (thin, i)
        if best is None:
            break
        i = best[1]
        out.append((left[i - 1], left[i], left[(i + 1) % len(left)]))
        del left[i]
    return out + [tuple(left)]


def plate(pts, depth, paint, u=0, y=0, f=0, rot=(0, 0, 0)):
    """An outline of points (u, y), `depth` thick from front to back."""
    with place(u, y, f, rot):
        if len(pts) == 4:
            a, b, c, d = pts
            ab, ad = (b[0] - a[0], b[1] - a[1]), (d[0] - a[0], d[1] - a[1])
            if abs(ab[0] * ad[0] + ab[1] * ad[1]) < 1e-3 and math.dist((a[0] + c[0], a[1] + c[1]), (b[0] + d[0], b[1] + d[1])) < 1e-3:
                angle = math.degrees(math.atan2(ab[1], ab[0]))
                box((a[0] + c[0]) / 2, (a[1] + c[1]) / 2, 0, math.hypot(*ab), math.hypot(*ad), depth, paint, (0, 0, angle))
                return
        for a, b, c in _ears([tuple(p) for p in pts]):
            triangle((*a, 0), (*b, 0), (*c, 0), depth, paint)


def taper(u, y, f, h, low, high, paint, rot=(0, 0, 0), shift=(0, 0)):
    """A block whose top differs from its bottom: `low` and `high` are (width, depth), y is the middle. `shift`: how far
    the top is moved (u, f)."""
    with place(u, y, f, rot):
        w0, d0 = low
        w1, d1 = high
        if shift != (0, 0):  # leaning: thin enough layers look the same
            n = 4
            for i in range(n):
                t = (i + 0.5) / n
                box(shift[0] * (t - 0.5), h * (t - 0.5), shift[1] * (t - 0.5), w0 + (w1 - w0) * t, h / n + 0.01, d0 + (d1 - d0) * t, paint)
            return
        up = 1
        if w0 < w1 or d0 < d1:  # the wide side goes down: everything upside down
            if w0 <= w1 and d0 <= d1:
                up, (w0, d0), (w1, d1) = -1, (w1, d1), (w0, d0)
            else:
                box(0, 0, 0, (w0 + w1) / 2, h, (d0 + d1) / 2, paint)
                return
        flip = turn((0, 0, 0 if up == 1 else 180))
        a, b = (w0 - w1) / 2, (d0 - d1) / 2

        def one(kind, size, rot_, at):
            put(kind, size, matmul(flip, rot_), apply(flip, at), paint)
        one("B", (w1, h, d1), ONE, (0, 0, 0))
        if b > 0.01:
            for s in (1, -1):  # front and back: high at the middle
                one("W", (w1, h, b), turn((0, 180 if s == 1 else 0, 0)), (0, 0, s * (d1 + b) / 2))
        if a > 0.01:
            for s in (1, -1):
                one("W", (d1, h, a), turn((0, -90 if s == 1 else 90, 0)), (s * (w1 + a) / 2, 0, 0))
        if a > 0.01 and b > 0.01:
            # The high corner of a CornerWedgePart is at +x, -z.
            for su, sf, angle in ((-1, 1, 0), (1, 1, 90), (1, -1, 180), (-1, -1, 270)):
                size = (a, h, b) if angle % 180 == 0 else (b, h, a)
                one("K", size, turn((0, angle, 0)), (su * (w1 + a) / 2, 0, sf * (d1 + b) / 2))


def soft(u, y, f, w, h, d, r, paint, rot=(0, 0, 0)):
    """A block with round upright edges."""
    with place(u, y, f, rot):
        r = min(r, w / 2, d / 2)
        if w - 2 * r > 0.02:
            box(0, 0, 0, w - 2 * r, h, d, paint)
        if d - 2 * r > 0.02:
            box(0, 0, 0, w, h, d - 2 * r, paint)
        for su in (1, -1):
            for sf in (1, -1):
                cyl(su * (w / 2 - r), 0, sf * (d / 2 - r), r, h, paint)


def hose(points, r, paint, joints=True):
    """Round sticks from point to point; `r` a number, or one for each point."""
    rs = list(r) if hasattr(r, "__len__") else [r] * len(points)
    for i, (a, b) in enumerate(zip(points, points[1:])):
        rod(a, b, (rs[i] + rs[i + 1]) / 2, paint)
        if joints and 0 < i:
            ball(*a, (rs[i - 1] + 2 * rs[i] + rs[i + 1]) / 4, paint)


def smooth(points, n=4):
    """More points on a curve through these (Catmull-Rom)."""
    out = []
    for i in range(len(points) - 1):
        a, b, c, d = points[max(i - 1, 0)], points[i], points[i + 1], points[min(i + 2, len(points) - 1)]
        for k in range(n):
            t = k / n
            out.append(tuple(
                0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t + (3 * q - p - 3 * r + s) * t ** 3)
                for p, q, r, s in zip(a, b, c, d)))
    return out + [tuple(points[-1])]


def ring(u, y, f, R, r, paint, axis="y", n=12, rot=(0, 0, 0), arc=(0, 360), flat=None, squash=1.0):
    """A hoop round this axis, out of n sticks; `flat`: how high they are, if they are not round. `squash`: how deep it is
    for its width."""
    with place(u, y, f, rot):
        base = along(AXES[axis])
        step = math.radians(arc[1] - arc[0]) / n
        whole = abs(arc[1] - arc[0]) >= 360

        def at(a): return apply(base, (0, R * math.sin(a) * squash, R * math.cos(a)))
        for i in range(n):
            a = math.radians(arc[0]) + step * i
            p, q = at(a), at(a + step)
            over = r * 0.3 if whole or 0 < i < n - 1 else 0.0
            if flat:
                bar(p, q, 2 * r, flat, paint, up=AXES[axis], over=over)
            else:
                rod(p, q, r, paint, over)


def spike(base, tip, w, t, paint, side=None):
    """A pointed lock of hair or a flame: `w` wide at its root, `t` thick."""
    d = sub(tip, base)
    side = side or ((0, 0, 1) if abs(unit(d)[2]) < 0.9 else (1, 0, 0))
    across = unit(cross(d, side))
    triangle(add(base, mul(across, w / 2)), sub(base, mul(across, w / 2)), tip, t, paint)


def horn(points, r0, r1, paint):
    """A stick that gets thinner along points."""
    n = len(points) - 1
    hose(points, [r0 + (r1 - r0) * i / n for i in range(n + 1)], paint)


def chain(points, size, paint, hole, out=(0, 0, 1)):
    """A chain along points: one link is seen from its flat side (a ring: a disc with a dark one on it), the next from its
    edge. `out`: the way to who looks at it."""
    total = sum(length(sub(b, a)) for a, b in zip(points, points[1:]))
    n = max(2, round(total / (size * 0.62)))
    done, k = 0.0, 0
    for a, b in zip(points, points[1:]):
        d = length(sub(b, a))
        while k < n and (k + 0.5) * total / n <= done + d + 1e-6:
            p = lerp(a, b, ((k + 0.5) * total / n - done) / d)
            if k % 2 == 0:
                put("C", (0.1, size, size), along(out), p, paint)
                put("C", (0.12, size * 0.5, size * 0.5), along(out), p, hole)
            else:
                half = mul(unit(sub(b, a)), size * 0.34)
                bar(sub(p, half), add(p, half), 0.1, 0.16, paint.dark(0.18), up=out)
            k += 1
        done += d


# ------------------------------------------------------------------ writing
def num(v, digits=3):
    s = f"{v:.{digits}f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def quaternion(m):
    t = m[0][0] + m[1][1] + m[2][2]
    if t > 0:
        s = math.sqrt(t + 1) * 2
        q = ((m[2][1] - m[1][2]) / s, (m[0][2] - m[2][0]) / s, (m[1][0] - m[0][1]) / s, s / 4)
    elif m[0][0] > m[1][1] and m[0][0] > m[2][2]:
        s = math.sqrt(1 + m[0][0] - m[1][1] - m[2][2]) * 2
        q = (s / 4, (m[0][1] + m[1][0]) / s, (m[0][2] + m[2][0]) / s, (m[2][1] - m[1][2]) / s)
    elif m[1][1] > m[2][2]:
        s = math.sqrt(1 + m[1][1] - m[0][0] - m[2][2]) * 2
        q = ((m[0][1] + m[1][0]) / s, s / 4, (m[1][2] + m[2][1]) / s, (m[0][2] - m[2][0]) / s)
    else:
        s = math.sqrt(1 + m[2][2] - m[0][0] - m[1][1]) * 2
        q = ((m[0][2] + m[2][0]) / s, (m[1][2] + m[2][1]) / s, s / 4, (m[1][0] - m[0][1]) / s)
    n = math.sqrt(sum(c * c for c in q)) * (1 if q[3] >= 0 else -1)
    return tuple(c / n for c in q)


TO_GAME = ((-1, 0, 0), (0, 1, 0), (0, 0, -1))


def in_game(p):
    """Rotation and place as Roblox wants them."""
    return matmul(TO_GAME, p.rot), apply(TO_GAME, p.at)


def line(p, palette):
    rot, at = in_game(p)
    code = p.paint.code()
    if code not in palette:
        palette.append(code)
    q = quaternion(rot)
    return p.kind + " ".join([str(palette.index(code) + 1)] + [num(s) for s in p.size] + [num(v) for v in at] + [num(v, 5) for v in q[:3]])


def live_in_game(what):
    """Points and axes in what parts do by themselves, turned round like the parts."""
    if "|" in what:
        return " | ".join(live_in_game(one) for one in what.split(" | "))
    words = what.split()
    if words[0] in ("spin", "swing"):
        n = [float(w) for w in words[1:]]
        n[0], n[2], n[3], n[5] = -n[0], -n[2], -n[3], -n[5]
        return " ".join([words[0]] + [num(v) for v in n])
    if words[0] == "hang":
        u, y, f = (float(w) for w in words[1:])
        return " ".join(["hang"] + [num(v) for v in (-u, y, -f)])
    if words[0] == "bob":
        n = [float(w) for w in words[1:]]
        n[0], n[2] = -n[0], -n[2]
        return " ".join([words[0]] + [num(v) for v in n])
    return what


def text(model, palette):
    """The parts of a model as lines; "#limb live" comes before those it is about."""
    out, groups = [], {}
    for p in model.parts:
        groups.setdefault((p.limb or "-", p.live), []).append(p)
    for (limb_, what), parts in groups.items():
        out.append("#" + limb_ + (" " + live_in_game(what) if what else ""))
        out += [line(p, palette) for p in parts]
    return out


SHAPE = {"B": "Block", "S": "Ball", "E": "Sphere", "C": "Cylinder", "W": "WedgePart", "K": "CornerWedgePart"}
MATERIAL = {"s": "SmoothPlastic", "n": "Neon", "m": "Metal", "g": "Glass", "f": "Fabric"}


def for_picture(model, at=(0, 0, 0), yaw=0.0, scale=1.0):
    """The parts as tools/look.py and look_bands.py read them (Roblox coordinates)."""
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    spin = ((c, 0, s), (0, 1, 0), (-s, 0, c))
    out = []
    for p in model.parts:
        rot, where = in_game(p)
        rot, where = matmul(spin, rot), add(at, mul(apply(spin, where), scale))
        out.append({
            "shape": SHAPE[p.kind], "size": [v * scale for v in p.size],
            "at": [*where, *rot[0], *rot[1], *rot[2]],
            "color": [int(p.paint.color[i:i + 2], 16) / 255 for i in (0, 2, 4)],
            "material": MATERIAL[p.paint.kind], "clear": p.paint.clear,
        })
    return out
