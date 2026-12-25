"""Turns the Encore models (items.py, figures.py, auras.py, boxes.py) into plain Roblox parts.

    blender -b --factory-startup --python art/blender/encore/to_parts.py -- src/shared/cases/art

Every shape in lib.py is replaced by one that remembers which blocks, cylinders, balls and wedges it is made of; the
scripts then run as they are, and what they would have drawn is written as Luau (one file for each instrument, and
one for the cases). shared/cases/Art builds the parts from that. Nothing has to be uploaded to Roblox.

Blender: right-handed, Z up, the figures look along -Y. Roblox: Y up, the front is -Z.
"""
import bpy, math, os, random, re, sys
from mathutils import Matrix, Vector
from mathutils.geometry import tessellate_polygon

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lib

OUT = sys.argv[sys.argv.index("--") + 1]
os.makedirs(OUT, exist_ok=True)
rad = math.radians
TO_ROBLOX = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
SMALL = .035  # studs; what is smaller in every direction is left out

# What nobody can see at the size it has in the game.
SKIP = {"dot", "pole", "floor", "quill", "rim_open"}
EVERY_SECOND = {"fret", "string", "lug", "key_b", "th", "icicle", "cage"}
COUNT = {}
# A ring round something solid looks the same as a disc in it.
DISC = {"sc", "gl", "hp", "belt", "obi", "bunr", "hband", "scale", "tie", "rim", "cuff", "collar", "cg", "tipr", "hoop", "sh",
        "hel2", "c", "pt"}
# Small outlines that one or two parts can stand for: a leaf (ellipsoid), a plank (block), a point (two wedges).
LEAF = {"feather", "leaf", "laurel", "shell"}
PLANK = {"pet", "shard"}
POINT = {"fin", "rib", "fn", "crown"}
# How far an outline may be off, as a share of its size, where the usual is not enough.
ROUGH = {"slab_f": .045, "slab_b": .045, "core": .05, "ribs": .05, "body": .04, "inlayL": .06, "inlayR": .06, "bolt": .05,
         "boltc": .07, "cloak": .16, "lk0": .07, "lkl": .07, "lkr": .07, "lin": .05, "lidlin": .05, "seam": .05, "cavg": .06,
         "skull": .05, "jaw": .06, "frill": .08, "apron": .06, "plate": .03, "rimmed": .03, "visor": .08, "shield": .08}
SOFTER = {"trim": 1.7, "curl": 1.2, "vine": .8, "wrap": .8}


class Mat:
    """What the scripts want from a material, and what Roblox needs to know."""

    def __init__(s, name, color, m, e, alpha):
        s.name, s.color, s.m, s.e, s.alpha = name, color.lstrip("#").upper(), m, e, alpha

    def code(s):
        kind = "n" if s.e > 0 else "g" if s.alpha < 1 else "m" if s.m >= .6 else "s"
        return f"{kind}{s.color}{round((1 - s.alpha) * 100):02d}"

    def __getattr__(s, _):
        return Anything()


class Anything:
    def __getattr__(s, _): return Anything()
    def __getitem__(s, _): return Anything()
    def __setattr__(s, *_): pass


REC = []


def M(name, color="#888888", r=.5, m=0., e=0., ec=None, boost=6., alpha=1., **_):
    if name not in lib.MATS:
        lib.MATS[name] = Mat(name, ec or color, m, e, alpha)
    return lib.MATS[name]


def keep(name, loc, rot, mat, solids):
    ob = bpy.data.objects.new(name, None)
    (lib.STATE["coll"] or bpy.context.scene.collection).objects.link(ob)
    ob.location = loc
    ob.rotation_euler = [rad(a) for a in rot]
    if lib.STATE["parent"]:
        ob.parent = lib.STATE["parent"]
    if name in SKIP or mat is None:
        solids = []
    if name in EVERY_SECOND:
        COUNT[name] = COUNT.get(name, 0) + 1
        if COUNT[name] % 2:
            solids = []
    REC.append((mat, solids))
    ob["rec"] = len(REC) - 1
    return ob


def frame(x, up=None):
    """Rotation with this X axis."""
    x = Vector(x).normalized()
    up = Vector(up) if up is not None else (Vector((0, 0, 1)) if abs(x.z) < .9 else Vector((0, 1, 0)))
    y = up - x * up.dot(x)
    y = y.normalized() if y.length > 1e-6 else x.orthogonal().normalized()
    z = x.cross(y)
    return Matrix((x, y, z)).transposed()


def at(p, rot=None):
    m = (rot or Matrix.Identity(3)).to_4x4()
    m.translation = Vector(p)
    return m


# ------------------------------------------------------------------ shapes
def box(n, loc, size, mat, rot=(0, 0, 0), bev=.03, seg=2, taper=None):
    if taper:
        out = []
        for k in range(2):
            f = [1 + (t - 1) * (.25 + .5 * k) for t in taper]
            out.append(("B", (size[0] * f[0], size[1] * f[1], size[2] / 2), at((0, 0, size[2] * (k - .5) / 2))))
        return keep(n, loc, rot, mat, out)
    return keep(n, loc, rot, mat, [("B", tuple(size), at((0, 0, 0)))])


AXIS = {"z": (0, 0, 1), "y": (0, -1, 0), "x": (1, 0, 0)}


def slices(prof, axis=(0, 0, 1), most=3):
    """A stack of discs for a profile of (radius, height)."""
    out, turn, axis = [], frame(axis), Vector(axis)
    for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
        dz, dr, big = z1 - z0, abs(r1 - r0), max(r0, r1)
        if big < .008:
            continue
        if abs(dz) < .02 or abs(dz) < dr * .12:
            out.append(("C", (max(abs(dz), .04), 2 * big * .98, 2 * big * .98), at(axis * (z0 + z1) / 2, turn)))
            continue
        k = min(most, max(1, math.ceil(dr / (big * .34) - .01)))
        for i in range(k):
            t = (i + .5) / k
            r = r0 + (r1 - r0) * t
            out.append(("C", (abs(dz) / k + .01, 2 * r, 2 * r), at(axis * (z0 + dz * t), turn)))
    return out


def cyl(n, loc, r, h, mat, rot=(0, 0, 0), seg=20, r2=None, bev=.02, axis="z"):
    if n == "skin":  # over its hoop
        h = .1
    return keep(n, loc, rot, mat, slices([(r, -h / 2), (r if r2 is None else r2, h / 2)], AXIS[axis]))


def ico(n, loc, r, mat, scale=(1, 1, 1), sub=2, rot=(0, 0, 0), smooth=0, jitter=0., seed=0):
    size = [2 * r * k for k in scale]
    if jitter and sub <= 1:  # a rock, or a tuft of fur
        turn = Matrix.Rotation(rad((seed * 37) % 90), 3, "Z")
        return keep(n, loc, rot, mat, [("B", tuple(s * .8 for s in size), at((0, 0, 0), turn))])
    return ball(n, loc, r, mat, scale, rot)


def ball(n, loc, r, mat, scale=(1, 1, 1), rot=(0, 0, 0), seg=24):
    even = max(scale) - min(scale) < .06
    return keep(n, loc, rot, mat, [("S" if even else "E", tuple(2 * r * k for k in scale), at((0, 0, 0)))])


def simpler(pts, tol, closed):
    """Ramer-Douglas-Peucker; returns indices."""
    def go(i, j):
        a, b = pts[i], pts[j]
        d, far, k = b - a, 0, None
        for q in range(i + 1, j):
            v = pts[q] - a
            off = (v - d * (v.dot(d) / d.length_squared)).length if d.length > 1e-9 else v.length
            if off > far:
                far, k = off, q
        return go(i, k) + go(k, j)[1:] if far > tol else [i, j]
    if not closed:
        return go(0, len(pts) - 1)
    m = max(range(len(pts)), key=lambda i: (pts[i] - pts[0]).length)
    pts = pts + [pts[0]]
    return go(0, m)[:-1] + go(m, len(pts) - 1)[:-1]


def triangle(a, b, c, deep, normal):
    """Two wedges. A WedgePart is `x` wide, its right angle at -y, +z."""
    sides = sorted(((a, b, c), (b, c, a), (c, a, b)), key=lambda s: -(s[1] - s[0]).length)
    a, b, c = sides[0]
    ab = (b - a).normalized()
    d = a + ab * (c - a).dot(ab)
    out = []
    for tip in (a, b):
        high, long = c - d, d - tip
        if high.length < .012 or long.length < .012:
            continue
        y, z = high.normalized(), long.normalized()
        out.append(("W", (deep, high.length, long.length), at((tip + c) / 2, Matrix((y.cross(z), y, z)).transposed())))
    return out


def prism(n, pts, depth, mat, loc=(0, 0, 0), rot=(0, 0, 0), bev=.03, seg=2):
    P = [Vector((x, 0, z)) for x, z in pts]
    x0, x1, z0, z1 = min(p.x for p in P), max(p.x for p in P), min(p.z for p in P), max(p.z for p in P)
    size = max(x1 - x0, z1 - z0)
    middle = at(((x0 + x1) / 2, 0, (z0 + z1) / 2))
    if n in LEAF:
        return keep(n, loc, rot, mat, [("E", ((x1 - x0) * 1.1, max(depth, .03), z1 - z0), middle)])
    if n in PLANK:
        return keep(n, loc, rot, mat, [("B", ((x1 - x0) * .92, depth, (z1 - z0) * .92), middle)])
    if n in POINT:
        low = sum(abs(p.x - (x0 + x1) / 2) for p in P if p.z < (z0 + z1) / 2)
        high = sum(abs(p.x - (x0 + x1) / 2) for p in P if p.z >= (z0 + z1) / 2)
        base, tip = (z0, z1) if low > high else (z1, z0)
        P = [Vector((x0, 0, base)), Vector((x1, 0, base)), Vector(((x0 + x1) / 2, 0, tip))]
    if len(P) > 6 or n in ROUGH and len(P) > 4:
        P = [P[i] for i in simpler(P, size * ROUGH.get(n, TOL[0]), True)]
    if len(P) == 4:
        a, b, c, d = P
        u, v = b - a, d - a
        if u.length > 1e-6 and v.length > 1e-6 and abs(u.normalized().dot(v.normalized())) < .06 and ((a + c) - (b + d)).length < .09 * size:
            turn = Matrix((u.normalized(), Vector((0, 1, 0)), u.normalized().cross(Vector((0, 1, 0))))).transposed()
            return keep(n, loc, rot, mat, [("B", (u.length, depth, v.length), at((a + b + c + d) / 4, turn))])
    out = []
    for tri in tessellate_polygon([[Vector((p.x, p.z, 0)) for p in P]]):
        out += triangle(*[P[i] for i in tri], depth, None)
    return keep(n, loc, rot, mat, out)


TOL = [.022]


def tube(n, pts, rads, mat, seg=10, sub=6, closed=False, flat=1., cap=True, smooth=50, loc=(0, 0, 0), rot=(0, 0, 0), curve=True):
    P = [Vector(p) for p in (lib.cr([tuple(p) for p in pts], 4, closed) if curve else pts)]
    R = lib.lerpl(rads, len(P))
    if n == "string":
        R = [r * 1.6 for r in R]
    ups, up = [], None
    for i in range(len(P)):
        t = (P[(i + 1) % len(P)] - P[i - 1]) if closed else (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)])
        t.normalize()
        if up is None:
            up = Vector((0, 0, 1)) if abs(t.z) < .9 else Vector((0, 1, 0))
        up = up - t * up.dot(t)
        up = up.normalized() if up.length > 1e-6 else t.orthogonal().normalized()
        ups.append(up)
    big = max(R)
    # Position and thickness together, so a tube that gets thinner keeps its shape.
    Q = [Vector((*p, r * 1.5)) for p, r in zip(P, R)]
    ids = simpler(Q, max(big * SOFTER.get(n, SOFT[0]), .075 if n == "trim" else .012), closed)
    if closed:
        ids.append(ids[0])
    out = []
    for i, j in zip(ids, ids[1:]):
        a, b, r = P[i], P[j], (R[i] + R[j]) / 2
        d = b - a
        if d.length < .004 or r < .003:
            continue
        turn = frame(d, ups[i])
        long = d.length + r * .55
        out.append(("C", (long, 2 * r, 2 * r), at((a + b) / 2, turn)) if flat > .8
                   else ("B", (long, max(2 * r * flat, .02), 2 * r), at((a + b) / 2, turn)))
    return keep(n, loc, rot, mat, out)


SOFT = [.42]


def ring(n, loc, R, r, mat, rot=(0, 0, 0), seg=48, rseg=8, flat=1., arc=None):
    if not arc and (R < .13 or r / R > .5 or n in DISC and R < 1.6):
        thick = 2 * r * flat * (.6 if n == "hoop" else 1)
        return keep(n, loc, rot, mat, [("C", (max(thick, .03), 2 * (R + r), 2 * (R + r)), at((0, 0, 0), frame((0, 0, 1))))])
    N = next(k for top, k in ((.2, 8), (.5, 10), (1.1, 14), (1.7, 18), (9, 26)) if R < top)
    a0, a1 = arc or (0, 360)
    if arc:
        N = max(4, round(N * (a1 - a0) / 360))
    step = rad((a1 - a0) / N)
    out = []
    for i in range(N):
        a = rad(a0) + step * (i + .5)
        c, s = math.cos(a), math.sin(a)
        long = 2 * R * math.tan(step / 2) + r * .3
        where = at((c * R, s * R, 0), frame((-s, c, 0)))  # Y is up, Z looks to the middle
        out.append(("C", (long, 2 * r, 2 * r), where) if flat > .8 else ("B", (long, max(2 * r * flat, .02), 2 * r), where))
    return keep(n, loc, rot, mat, out)


def lathe(n, prof, mat, loc=(0, 0, 0), rot=(0, 0, 0), seg=28, smooth=40, bev=0.):
    if max(r for r, _ in prof) < .08:
        z = [q for _, q in prof]
        prof = [(max(r for r, _ in prof) * .8, min(z)), (max(r for r, _ in prof) * .8, max(z))]
    return keep(n, loc, rot, mat, slices(prof, most=1 if n in ("ms", "cy", "bl", "hair") else 3))


def spike(r, h, thick):
    a, b, c = Vector((-r, 0, 0)), Vector((r, 0, 0)), Vector((0, 0, h))
    return triangle(a, b, c, thick, None)


def crystal(n, loc, r, h, mat, rot=(0, 0, 0), seg=6, tip=.3):
    if h < .36:
        solids = [("W", (r * 1.4, h, r * 1.8), at((0, 0, h / 2), Matrix(((1, 0, 0), (0, 0, 1), (0, 1, 0)))))]
        solids[0][2].col[0].negate()
    elif tip >= .6 or h < .9:
        solids = spike(r, h, r * 1.5)
    else:
        body = h * (1 - tip)
        solids = [("B", (r * 1.7, r * 1.5, body), at((0, 0, body / 2)))]
        solids += [(k, s, at((0, 0, body)) @ m) for k, s, m in spike(r * .85, h * tip, r * 1.5)]
    return keep(n, loc, rot, mat, solids)


def link(n, a, b, r, mat, seg=8):
    return tube(n, [a, b], r, mat, seg, curve=False)


def star(n, loc, R, mat, k=4, inner=.28, depth=.04, rot=(0, 0, 0)):
    if k != 4:
        pts = []
        for i in range(k * 2):
            q, a = R if i % 2 == 0 else R * inner, math.pi * i / k + math.pi / 2
            pts.append((q * math.cos(a), q * math.sin(a)))
        return prism(n, pts, depth, mat, loc, rot, 0)
    thin = R * max(inner, .2)
    return keep(n, loc, rot, mat, [("B", (2 * R * .92, depth, thin), at((0, 0, 0))), ("B", (thin, depth, 2 * R * .92), at((0, 0, 0)))])


def petal(loc, s, mat, rot, curl=.5):
    return keep("petal", loc, rot, mat, [("E", (s * 1.6, s * .45, s * 1.9), at((0, 0, 0)))])


for name in ("M", "box", "cyl", "ico", "ball", "prism", "tube", "ring", "lathe", "crystal", "link", "star"):
    setattr(lib, name, globals()[name])

import items, auras, boxes, figures  # noqa: E402  (they take the shapes above)

def rose(loc, r, mat, mat2, rot=(0, 0, 0)):
    g = lib.group("rose", loc, rot)
    with lib.under(g):
        lib.ico("c", (0, 0, .02), r * .42, mat2, sub=2)
        for ringi, (k, rr, tilt, sz) in enumerate(((4, .36, 28, .72), (5, .62, 56, .85)) if r > .28 else ((4, .5, 40, .85),)):
            for i in range(k):
                with lib.under(lib.group("p", (0, 0, 0), (0, 0, 360 / k * i + ringi * 25))):
                    lib.ico("pt", (0, -r * rr, r * (.26 - .16 * ringi)), r * sz * .58, mat, (1.1, .24, .9), 2, (tilt, 0, 0))


def flake(loc, s, mat, rot):
    with lib.under(lib.group("flake", loc, rot)):
        for k in range(3):
            with lib.under(lib.group("arm", (0, 0, 0), (0, 60 * k, 0))):
                lib.box("a", (0, 0, 0), (s * .11, .04, 2 * s), mat)
                for q in (-1, 1):
                    lib.box("b", (0, 0, q * s * .68), (s * .5, .035, s * .1), mat)


items.rose = rose
auras.flake = flake
auras.petal = petal
auras.STATUE = True


# ------------------------------------------------------------------ the covered drums
# In Blender the cover is a cloth simulation. Here it is a sheet over the kit, in folds.
def covered_drums(op):
    m = boxes.common("drum")
    vel, deep = M("b_vel", "#C8402F"), M("b_vel2", "#A53325")
    if op:
        gold = M("b_gold", "#F2B53A", e=1.)
        for k, loc, r, h, rot in boxes.KIT:
            lib.cyl("kit", loc, r, h, m["sil"], rot)
            if k == "c":
                lib.link("post", (loc[0], loc[1], -1.5), loc, .05, gold)
            else:
                with lib.under(lib.group("g", loc, rot)):
                    lib.ring("top", (0, 0, h / 2), r, .05, gold)
        lib.link("post", (-1.45, -.15, -1.5), (-1.45, -.15, -.5), .06, gold)
        # the sheet flies off to the back
        for i in range(9):
            x = -2.4 + i * .6
            z = 2.5 + .25 * math.sin(i * 1.4)
            lib.box("sheet", (x, 1.5, z), (.64, .16, 2.1), vel if i % 2 else deep, (26 + 6 * math.sin(i), 0, 0))
            lib.box("hem", (x, 1.02, z - .98), (.64, .12, .1), m["br"], (26 + 6 * math.sin(i), 0, 0))
        boxes.lock(m, (1.75, -1.55, -1.12), .36, (-12, 12, 0))
    else:
        front = [(-1.95, -1.5), (-1.72, .35), (-1.5, 1.28), (-1.1, 1.42), (-.62, .98), (0, .9), (.62, 1.05), (1.15, 1.6), (1.5, 1.45), (1.74, .4), (1.98, -1.5)]
        for k, (wide, high, thick) in enumerate(((1, .9, 1.3), (.93, 1, 2.0), (.8, .9, 2.6), (.62, .72, 3.0))):
            lib.prism("sheet", [(x * wide, z * high if z > 0 else z) for x, z in front], thick, vel if k != 2 else deep, (0, .1, 0))
        for i in range(13):  # folds, front and back
            x = -1.8 + .3 * i
            top = .55 + .35 * math.cos(x * 2.4) ** 2
            for side in (-1, 1):
                y = .1 + side * (1.42 if abs(x) < 1.45 else 1.02)
                lib.link("fold", (x * .93, y, top), (x * 1.06, y + side * .16, -1.48), .13, vel if i % 2 else deep)
        lib.ring("rope", (0, .1, -.32), 1.0, .06, m["br"]).scale = (1.98, 1.62, 1)
        lib.ring("hem", (0, .1, -1.44), 1.0, .05, m["br"]).scale = (2.12, 1.78, 1)
        boxes.lock(m, (0, -1.66, -.42), .4)
        for s in (-1, 1):
            lib.tube("tail", [(0, -1.58, -.05), (s * .16, -1.64, -.6), (s * .3, -1.6, -1.05)], .045, m["br"], 7)
            lib.cyl("tas", (s * .3, -1.6, -1.18), .1, .3, m["br"])
    radius = 2.5 if op else 2.6
    lib.cyl("dais", (0, .1, -1.62), radius, .2, m["dark"])
    lib.ring("daisr", (0, .1, -1.55), radius, .05, m["br"] if op else m["seam"])


boxes.b_drum = covered_drums


# ------------------------------------------------------------------ writing
def num(v):
    s = f"{v:.3f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def parts_of(ob, palette):
    mat, solids = REC[ob["rec"]]
    out = []
    for shape, size, local in solids:
        w = TO_ROBLOX @ ob.matrix_world @ local
        cols = [w.col[i].to_3d() for i in range(3)]
        size = [s * c.length for s, c in zip(size, cols)]
        if max(size) < SMALL:
            continue
        turn = Matrix([c.normalized() for c in cols]).transposed()
        if turn.determinant() < 0:  # mirrored: every shape is the same from the left and the right
            turn.col[0].negate()
        q = turn.to_quaternion().normalized()
        if q.w < 0:
            q.negate()
        if shape == "S" and max(size) - min(size) > .08 * max(size):
            shape = "E"
        code = mat.code()
        if code not in palette:
            palette.append(code)
        p = w.translation
        out.append(shape + " ".join([str(palette.index(code) + 1)] + [num(max(s, .02)) for s in size] + [num(v) for v in p] + [num(v) for v in (q.x, q.y, q.z)]))
    return out


def everything(root):
    out, st = [], [root]
    while st:
        o = st.pop()
        if "rec" in o:
            out.append(o)
        st.extend(reversed(o.children))
    return out


def group_of(o, root):
    """The piece of an aura something belongs to: what moves as one."""
    while o.parent and o.parent != root:
        o = o.parent
    return o


def text(model):
    return "[[" + "\n".join(model) + "]]"


def fresh():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    lib.MATS.clear()
    REC.clear()
    COUNT.clear()
    lib.STATE["parent"] = None
    lib.STATE["coll"] = bpy.context.scene.collection


HEAD = "--!strict\n-- Made by art/blender/encore/to_parts.py. Do not edit by hand; shared/cases/Art reads it.\n"


def still(root, palette):
    bpy.context.view_layer.update()
    out = []
    for o in everything(root):
        out += parts_of(o, palette)
    return out


def write(path, fields):
    with open(os.path.join(OUT, path), "w", encoding="utf-8", newline="\n") as f:
        f.write(HEAD + "return {\n" + "".join(f"\t{k} = {v},\n" for k, v in fields) + "}\n")


# Which auras are made of too many pieces for a game: every so many of these is kept.
LESS = {"shock": 3, "br": 2}  # and one of so many is left out
THIN = {"petal": 2, "sc": 2, "co": 2, "em": 2, "dot": 2, "d": 2, "bub": 2, "s": 2}
total = {}
for key in items.ITEMS:
    palette, fields = [], []
    TOL[0], SOFT[0] = .022, .42
    fresh()
    turn = lib.group("SPIN")
    with lib.under(turn):
        items.build(key, rot=items.CARD[key][0])
    tool = still(turn, palette)
    fresh()
    root = lib.group("FIG")
    with lib.under(root):
        figures.build(key)
    player = still(root, palette)
    fresh()
    HH = 2.75
    s = HH / 1.875
    root = lib.group("AURA", (0, .1, HH + .05), scale=s)
    SOFT[0] = .9
    with lib.under(root):
        auras.build(key, 1.34, 1.875)
    SOFT[0] = .42
    bpy.context.view_layer.update()
    pieces, order, seen = {}, [], {}
    for o in everything(root):
        g = group_of(o, root)
        if g.name not in pieces:
            pieces[g.name] = []
            order.append(g.name)
        pieces[g.name] += parts_of(o, palette)
    aura = []
    for name in order:
        kind = re.sub(r"\.\d+$", "", name)
        seen[kind] = seen.get(kind, 0) + 1
        if pieces[name] and seen[kind] % THIN.get(kind, 1) == 0 and (kind not in LESS or seen[kind] % LESS[kind]):
            aura.append(kind + "|" + ";".join(pieces[name]))
    write(key + ".luau", [
        ("palette", '"' + " ".join(palette) + '"'),
        ("tool", text(tool)),
        ("player", text(player)),
        ("aura", text(aura)),
    ])
    n = sum(a.count(";") + 1 for a in aura)
    total[key] = (len(tool), len(player), n, len(aura))
    print("PARTS", key, "tool", len(tool), "player", len(player), "aura", n, "in", len(aura))

for key in boxes.BOXES:
    palette, fields = [], []
    TOL[0], SOFT[0] = .03, .6
    for op in (False, True):
        fresh()
        root = lib.group("SPIN")
        with lib.under(root):
            boxes.build(key, op)
        model = still(root, palette)
        fields.append(("open" if op else "closed", text(model)))
        print("PARTS", key, "open" if op else "closed", len(model))
    write("case_" + key + ".luau", [("palette", '"' + " ".join(palette) + '"')] + fields)


# ------------------------------------------------------------------ the Encore Stage (after r_stage.py)
LETTERS = {
    "E": [[(1, 1), (0, 1), (0, 0), (1, 0)], [(0, .5), (.8, .5)]],
    "N": [[(0, 0), (0, 1), (1, 0), (1, 1)]],
    "C": [[(1, .82), (.75, 1), (.25, 1), (0, .75), (0, .25), (.25, 0), (.75, 0), (1, .18)]],
    "O": [[(.25, 1), (.75, 1), (1, .75), (1, .25), (.75, 0), (.25, 0), (0, .25), (0, .75), (.25, 1)]],
    "R": [[(0, 0), (0, 1), (.75, 1), (1, .82), (1, .66), (.75, .5), (0, .5)], [(.5, .5), (1, 0)]],
}


def sign():
    """A plate like a pick, with neon letters."""
    dark, gold = M("sg_ch", "#2B2A2E"), M("sg_br", "#E0A94A", m=1.)
    bulb, neon = M("sg_bulb", "#FFE3B0", e=1.), M("sg_neon", "#FFB35C", e=1.)
    plate = [(-4.7, 1.0), (-4.2, 1.85), (0, 2.15), (4.2, 1.85), (4.7, 1.0), (3.6, -.35), (0, -1.05), (-3.6, -.35)]
    round_ = [(v.x, v.y) for v in lib.cr(plate, 3, True)]
    lib.prism("rimmed", [(x * 1.04, .55 + (z - .55) * 1.08) for x, z in round_], .3, gold, (0, .06, 0))
    lib.prism("plate", round_, .4, dark)
    high = 1.15
    wide, gap = high * .72, high * .34
    x = -(6 * wide + 5 * gap) / 2
    for letter in "ENCORE":
        for stroke in LETTERS[letter]:
            P = [(x + a * wide, -.3, .12 + b * high) for a, b in stroke]
            lib.tube("neon", P, .075, neon, curve=False)
        x += wide + gap
    for i in range(0, len(round_), 2):
        a, b = round_[i]
        lib.ball("bulb", (a * .95, -.24, .55 + (b - .55) * .9), .1, bulb)
    lib.star("star", (0, -.28, -.45), .34, M("sg_l2", "#FF4F93", e=1.), 5, .45, .1)


def stage():
    dark, dark2 = M("sg_ch", "#2B2A2E"), M("sg_ch2", "#45434B")
    gold, alu = M("sg_br", "#E0A94A", m=1.), M("sg_al", "#B9BBC2", m=.9)
    bulb, neon = M("sg_bulb", "#FFE3B0", e=1.), M("sg_neon", "#FFB35C", e=1.)
    velvet, velvet2, wood = M("sg_vel", "#A8322A"), M("sg_vel2", "#8A2620"), M("sg_wood", "#6F4429")
    W, D, H, BOW = 19.6, 7.6, 1.0, 1.5
    edge = lambda u: D / 2 + BOW * (1 - u * u)
    n = 10
    for i in range(n):  # the deck in slices, bowed at the front
        u = (i + .5) / n * 2 - 1
        deep = edge(u) + D / 2
        lib.box("deck", (u * W / 2, D / 2 - deep / 2, H / 2), (W / n + .01, deep, H), dark)
        lib.box("boards", (u * W / 2 * .985, D / 2 - deep / 2, H + .04), (W / n * .985, deep - .3, .08), wood)
    front = [(W / 2 * (2 * i / 12 - 1), -edge(2 * i / 12 - 1)) for i in range(13)]
    line = lambda name, k, z, r, mat, part: lib.tube(name, [(x * k, y * k - .14, z) for x, y in part], r, mat, curve=False)
    line("edge", 1, H + .02, .09, gold, front)
    line("edge", 1, .12, .08, gold, front)
    line("strip", 1.004, H * .62, .07, M("sg_l1", "#FF9A3D", e=1.), front[:7])
    line("strip", 1.004, H * .62, .07, M("sg_l2", "#FF4F93", e=1.), front[6:])
    for x, y in front:
        lib.ball("bulb", (x * .985, y * .985, H + .2), .15, bulb)
    boxes.lock(boxes.common("mic"), (0, -(D / 2 + BOW) - .08, .5), .42)
    for s in (-1, 1):
        for k in range(3):
            high = H - .28 * (k + 1)
            lib.box("step", (s * (W / 2 + .35 + .45 * k), -1.2, high / 2), (.55, 2.2, high), dark2)
    folds = 26
    for i in range(folds):  # the curtain
        t = (i + .5) / folds * 2 - 1
        lib.cyl("fold", (t * 9.3, 3.0 - 1.26 * t * t + .12 * (-1) ** i, 5.35), .42, 8.6, velvet if i % 2 else velvet2)
    for s in (-1, 1):  # drapes at the sides, tied back
        for k in range(3):
            x = s * (9.4 - k * .55)
            lib.tube("drape", [(x, 1.2 - .15 * k, 9.7), (x + s * .15, 1.15 - .15 * k, 6.6), (s * (9.7 - .16 * k), 1.1 - .1 * k, 4.4), (s * (9.75 - .36 * k), 1.1 - .15 * k, H + .1)],
                     [.34, .32, .17, .36], velvet2 if k % 2 else velvet, curve=False)
        lib.cyl("tie", (s * 9.55, .98, 4.4), .46, .2, gold)
        for dx, dy in ((-.3, -.3), (.3, -.3), (-.3, .3), (.3, .3)):
            lib.link("mast", (s * 10 + dx, 1.3 + dy, 0), (s * 10 + dx, 1.3 + dy, 10.4), .08, alu)
        for k in range(8):
            a = (-1) ** k * .3
            lib.link("brace", (s * 10 + a, 1.0, k * 1.3), (s * 10 - a, 1.0, (k + 1) * 1.3), .05, alu)
        lib.box("foot", (s * 10, 1.3, .1), (1.1, 1.1, .2), dark)
        lib.box("cap", (s * 10, 1.3, 10.5), (1, 1, .3), gold)
    top = lambda t, dz, dy: (t * 10, 1.3 + dy, 10.2 + 1.5 * (1 - t * t) + dz)
    for dz, dy in ((-.3, -.3), (.3, -.3), (.3, .3)):
        lib.tube("arch", [top(-1 + 2 * i / 10, dz, dy) for i in range(11)], .08, alu, curve=False)
    for i in range(16):
        a = -.3 if i % 2 else .3
        lib.link("brace", top(-1 + 2 * i / 16, a, -.3), top(-1 + 2 * (i + 1) / 16, -a, -.3), .05, alu)
    with lib.under(lib.group("sign", (0, .72, 11.3))):
        sign()
    for x, tx in ((-7.4, -6.4), (0, 0), (7.4, 6.4)):  # the spotlights; lib/EncoreStage puts the light in
        t = x / 10
        p, q = Vector((x, .9, 9.75 + 1.5 * (1 - t * t))), Vector((tx, -.9, H + .1))
        d = (q - p).normalized()
        lib.link("lamp", p - d * .3, p + d * .3, .34, dark)
        lib.link("lens", p + d * .3, p + d * .36, .28, bulb)


def spot():
    """The broken ring of light that marks an empty place."""
    lamp = M("mark", "#FFE3B0", e=1.)
    for i in range(12):
        a = rad(30 * i)
        lib.box("dash", (math.cos(a) * 1.35, math.sin(a) * 1.35, .03), (.09, .42, .05), lamp, (0, 0, 30 * i))


palette, fields = [], []
TOL[0], SOFT[0] = .02, .42
for name, make in (("still", stage), ("sign", sign), ("legend", lambda: figures.plinth("legend", "#00FF00", "#00FF00")),
                   ("mythic", lambda: figures.plinth("mythic", "#00FF00", "#00FF00")), ("empty", spot)):
    fresh()
    root = lib.group("SPIN")
    with lib.under(root):
        make()
    model = still(root, palette)
    fields.append((name, text(model)))
    print("PARTS stage", name, len(model))
write("stage.luau", [("palette", '"' + " ".join(palette) + '"')] + fields)

if os.environ.get("STATS"):
    # Which pieces take the most parts.
    def tally(root):
        bpy.context.view_layer.update()
        n = {}
        for o in everything(root):
            kind = re.sub("[.][0-9]+$", "", o.name)
            n[kind] = n.get(kind, 0) + len(parts_of(o, []))
        return " ".join(f"{k}:{v}" for k, v in sorted(n.items(), key=lambda e: -e[1])[:16])
    for key in items.ITEMS:
        fresh()
        root = lib.group("SPIN")
        with lib.under(root):
            items.build(key)
        print("STAT tool", key, tally(root))
        fresh()
        root = lib.group("FIG")
        with lib.under(root):
            figures.build(key)
        print("STAT player", key, tally(root))
    for key in boxes.BOXES:
        for op in (False, True):
            fresh()
            root = lib.group("SPIN")
            with lib.under(root):
                boxes.build(key, op)
            print("STAT case", key, op, tally(root))
