"""Makes the scripts of the opening films work for the game as well. Import this before any of them.

Every shape they draw is still drawn, and also remembers which plain Roblox parts stand for it (../parts.py). What moves
by a formula in the game (sparks, confetti, the auras, flames, the people) is written down as an event instead of being
drawn. to_game.py then plays the scene and writes down where everything is.
"""
import math
import os
import random
import re
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ENCORE = os.path.dirname(HERE)
sys.path[:0] = [HERE, ENCORE]
import lib  # noqa: E402

SHAPES = ("box", "cyl", "ico", "ball", "prism", "tube", "ring", "lathe", "crystal", "link", "star")
REAL = {n: getattr(lib, n) for n in SHAPES + ("M",)}
import parts  # noqa: E402  (puts its own shapes into lib)

PLAIN = {n: getattr(parts, n) for n in SHAPES}
V = Vector

REC = []     # by number: the parts of a mesh as (shape, size, matrix in the space of the mesh, material or None)
EVENTS = []  # what the game does by itself
VINES = []   # tubes that grow
CLOTHS = []  # surfaces that bend
_caught = []

# Nobody sees these at the size they have on a screen, or something else stands for them.
SKIP = (parts.SKIP - {"floor"}) | {"neonb", "hem", "x_none"}
FOLDS = 26


def _keep(name, loc, rot, mat, solids):
    if name in SKIP:
        solids = []
    if name in parts.EVERY_SECOND:
        parts.COUNT[name] = parts.COUNT.get(name, 0) + 1
        if parts.COUNT[name] % 2:
            solids = []
    _caught.append(solids)


parts.keep = _keep


def remember(o, solids):
    if o.data is not None:
        o.data["rec"] = len(REC)
        REC.append([s if len(s) == 4 else (*s, None) for s in solids])
    return o


def rec_of(o):
    """The parts of an object, None if it was made in a way that no parts are known for."""
    k = o.data.get("rec") if o.type == "MESH" and o.data else None
    return None if k is None else REC[k]


def material_of(o):
    return o.material_slots[0].material if o.material_slots else None


def sliced(pts, depth, n=10):
    """The deck of the stage, bowed at the front: boxes side by side instead of a fan of triangles."""
    xs, zs = [p[0] for p in pts], [p[1] for p in pts]
    x0, x1, back = min(xs), max(xs), max(zs)
    front = sorted((x, z) for x, z in pts if z < back - 1e-3)
    out = []
    for i in range(n):
        a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
        z = float(np.interp((a + b) / 2, [p[0] for p in front], [p[1] for p in front]))
        out.append(("B", (b - a + .01, depth, back - z), parts.at(((a + b) / 2, 0, (back + z) / 2))))
    return out


_triangle = parts.triangle
over = lambda s: min(.012, .006 * max(s[1], s[2]))


def triangle(a, b, c, deep, normal):
    """The wedges reach a little over their edges, or dark lines would show between them from close by."""
    return [(k, (s[0], s[1] + over(s), s[2] + over(s)), m) for k, s, m in _triangle(a, b, c, deep, normal)]


parts.triangle = triangle


def strip(pts, depth):
    """One strip of an evening sun: a plank with slanted ends."""
    zs = [p[1] for p in pts]
    z0, z1 = min(zs), max(zs)
    w0, w1 = (max(abs(p[0]) for p in pts if abs(p[1] - z) < 1e-6) for z in (z0, z1))
    thin_, wide, zt, zw = (w0, w1, z0, z1) if w0 < w1 else (w1, w0, z1, z0)
    out = [("B", (2 * thin_, depth, z1 - z0), parts.at((0, 0, (z0 + z1) / 2)))]
    for q in (-1, 1):
        out += triangle(V((q * thin_, 0, zt)), V((q * wide, 0, zw)), V((q * thin_, 0, zw)), depth, None)
    return out


def quill(pts, depth):
    """A large feather: a plank that ends in a point."""
    xs, zs = [p[0] for p in pts], [p[1] for p in pts]
    w, L = (max(xs) - min(xs)) / 2, max(zs)
    return [("B", (1.7 * w, depth, .52 * L), parts.at((0, 0, .36 * L)))] + triangle(V((-w, 0, .56 * L)), V((w, 0, .56 * L)), V((0, 0, L)), depth, None)


def _both(n):
    real, plain = REAL[n], PLAIN[n]

    def make(*a, **k):
        o = real(*a, **k)
        name = a[0]
        if n == "prism" and name in ("deck", "floor") and len(a[1]) > 12:
            return remember(o, sliced(a[1], a[2]))
        if n == "prism" and name == "band":
            return remember(o, strip(a[1], a[2]))
        if n == "prism" and name == "feather" and max(p[1] for p in a[1]) > .9:
            return remember(o, quill(a[1], a[2]))
        if n == "prism" and name == "rib":  # a small one is a point, a large one has its real outline
            (parts.POINT.discard if max(p[1] for p in a[1]) > 3 else parts.POINT.add)("rib")
        _caught.clear()
        plain(*a, **k)
        remember(o, _caught[-1] if _caught else [])
        if n == "lathe":  # for beams of light: how wide at both ends
            o.data["cone"] = (float(a[1][0][0]), float(a[1][-1][0]), float(a[1][0][1]), float(a[1][-1][1]))
        return o
    return make


def _material(name, color="#888888", r=.5, m=0., e=0., ec=None, boost=6., alpha=1., **k):
    new = name not in lib.MATS
    mt = REAL["M"](name, color, r, m, e, ec, boost, alpha, **k)
    if new:
        # what fades towards its end is weaker all over
        mt["hex"], mt["metal"], mt["shines"], mt["alpha"] = (ec or color) if e > 0 else color, float(m), float(e), float(alpha) * (.5 if k.get("fade") else 1)
    return mt


_tube = PLAIN["tube"]


def _pointed(n, pts, rads, mat, *a, **k):
    """A flame ends in a point, not in the end of a plank. Lightning is thin all the way."""
    if n in ("bolt", "br"):
        rads = [r * .62 for r in rads] if hasattr(rads, "__len__") else rads * .62
    if n != "fl":
        return _tube(n, pts, rads, mat, *a, **k)
    P = [V(p) for p in lib.cr([tuple(p) for p in pts], 4, False)]
    R = lib.lerpl(rads, len(P))
    i, j = round((len(P) - 1) * .27), round((len(P) - 1) * .54)
    out, deep = [], 1.1 * max(R)
    for a_, b_ in ((0, i), (i, j)):
        d = P[b_] - P[a_]
        out.append(("B", (d.length * 1.12, deep, R[a_] + R[b_]), parts.at((P[a_] + P[b_]) / 2, parts.frame(d, (0, 1, 0)))))
    d = P[-1] - P[j]
    side = V((d.z, 0, -d.x)).normalized() * R[j]
    out += parts.triangle(P[j] - side, P[j] + side, P[-1], deep, None)
    return _keep(n, k.get("loc", (0, 0, 0)), k.get("rot", (0, 0, 0)), mat, out)


def _ring(n, loc, R, r, mat, rot=(0, 0, 0), seg=48, rseg=8, flat=1., arc=None):
    """Rounder than in ../parts.py. And a hoop stays open: here one sees the drum in it."""
    if not arc and (R < .13 or r / R > .5 or n in parts.DISC - {"rim", "hoop", "hp", "gl"} and R < 1.6):
        return _plain_ring(n, loc, R, r, mat, rot, seg, rseg, flat, arc)
    N = next(k for top, k in ((.2, 8), (.45, 12), (.8, 16), (1.2, 22), (1.8, 28), (3.2, 34), (99, 46)) if R < top)
    N = 40 if n == "SATURN" else N
    a0, a1 = arc or (0, 360)
    if arc:
        N = max(5, round(N * (a1 - a0) / 360))
    step = math.radians((a1 - a0) / N)
    out = []
    for i in range(N):
        a = math.radians(a0) + step * (i + .5)
        c, s = math.cos(a), math.sin(a)
        long = 2 * R * math.tan(step / 2) + r * .3
        where = parts.at((c * R, s * R, 0), parts.frame((-s, c, 0)))
        out.append(("C", (long, 2 * r, 2 * r), where) if flat > .8 else ("B", (long, max(2 * r * flat, .02), 2 * r), where))
    return _keep(n, loc, rot, mat, out)


_plain_ring = PLAIN["ring"]
PLAIN["tube"], PLAIN["ring"] = _pointed, _ring
# The camera comes much closer here than a player ever does.
parts.ROUGH = {**parts.ROUGH, **{n: .012 for n in ("lin", "lidlin", "seam", "cavg", "lk0", "lkl", "lkr", "shield")}}

for _n in SHAPES:
    setattr(lib, _n, _both(_n))
lib.M = _material

# ---------------------------------------------------------------- the toolkit of the films
import kit  # noqa: E402

_solid, _fuse, _light, _smoke, _show, _by_object = kit.solid, kit.fuse, kit.light, kit.smoke, kit.show, kit.by_object


def solid(*obs):
    todo = [(o, o.data.get("rec"), o.data.get("cone")) for o in obs if o.type == "MESH" and o.data]
    out = _solid(*obs)
    for o, k, c in todo:
        if k is not None:
            o.data["rec"] = k
        if c is not None:
            o.data["cone"] = c
    return out


def fuse(obs, name, parent=None):
    bpy.context.view_layer.update()
    back = parent.matrix_world.inverted() if parent else Matrix()
    all_ = []
    for o in obs:
        for shape, size, local, mat in rec_of(o) or []:
            all_.append((shape, size, back @ o.matrix_world @ local, mat or material_of(o)))
    return remember(_fuse(obs, name, parent), all_)


def light(name, color, strength=1., soft=2., shape="ball", noise_=0.):
    mt = _light(name, color, strength, soft, shape, noise_)
    mt["fx"], mt["hex"], mt["strength"], mt["soft"] = shape, color, float(strength), float(soft)
    return mt


def smoke(name, color, alpha=.35, soft=1.6):
    mt = _smoke(name, color, alpha, soft)
    mt["fx"], mt["hex"], mt["strength"], mt["soft"] = "smoke", color, float(alpha), float(soft)
    return mt


# Small things there are many of: one part, or two, for each.
SMALL = {
    "bubblemesh": [("S", (1.8, 1.8, 1.8), parts.at((0, 0, 0)))],
    "collar": [("C", (.26, 2.26, 2.26), parts.at((0, 0, 0), parts.frame((0, 0, 1))))],
    "pickmesh": [("B", (.21, .03, .24), parts.at((0, 0, 0)))],
    "starmesh": [("B", (.28, .03, .1), parts.at((0, 0, 0))), ("B", (.1, .03, .28), parts.at((0, 0, 0)))],
    "splinter": [("B", (.7, .7, 1.), parts.at((0, 0, .5)))],
    "shard": [("W", (.6, 1.7, 1.2), parts.at((0, 0, 0)))],
    "feathermesh": [("E", (.4, .06, 1.), parts.at((0, 0, .5)))],
}
_mesh = kit._mesh


def mesh_of(name, make):
    me = _mesh(name, make)
    if name in SMALL and not me.get("small"):
        me["small"], me["rec"] = 1, len(REC)
        REC.append([(*s, None) for s in SMALL[name]])
    return me


def by_object(mat):
    mt = _by_object(mat)
    mt["by_object"] = 1
    return mt


def listed(mats):
    return list(mats) if isinstance(mats, (list, tuple)) else [mats]


def sparks(f, at, mats, n=40, axis=(0, 0, 1), spread=70, speed=(4, 12), life=(12, 28), thick=(.02, .05), long=.09, g=-13., drag=1.4,
           floor=None, seed=0, me=None, tumble=False, eye=None):
    spots = [tuple(p) for p in at] if hasattr(at[0], "__len__") else [tuple(at)]
    EVENTS.append(dict(kind="sparks", f=int(f), at=spots, mats=listed(mats), n=n, axis=tuple(V(axis).normalized()), spread=spread, speed=speed, life=life,
                       thick=thick, long=0 if tumble else long, g=g, drag=drag, floor=floor, me=me, tumble=tumble, eye=None if eye is None else tuple(eye)))
    return []


def grow_curve(name, pts, radii, mat, seg=5, flat=None, res=2):
    o = _grow_curve(name, pts, radii, mat, seg, flat, res)
    VINES.append((o, [V(p) for p in pts], [float(r) for r in lib.lerpl(radii, len(pts))], flat))
    return o


_grow_curve = kit.grow_curve
kit.solid, kit.fuse, kit.light, kit.smoke, kit.by_object = solid, fuse, light, smoke, by_object
kit.sparks, kit.grow_curve, kit._mesh = sparks, grow_curve, mesh_of

# ---------------------------------------------------------------- the models
import auras  # noqa: E402
import items  # noqa: E402

_petal = auras.petal


def petal(loc, s, mat, rot, curl=.5):
    return remember(_petal(loc, s, mat, rot, curl), [("E", (s * 1.6, s * .45, s * 1.9), parts.at((0, 0, 0)))])


def rose(loc, r, mat, mat2, rot=(0, 0, 0)):
    """As in ../to_parts.py: fewer petals."""
    g = lib.group("rose", loc, rot)
    with lib.under(g):
        lib.ico("c", (0, 0, .02), r * .42, mat2, sub=2)
        for ringi, (k, rr, tilt, sz) in enumerate(((4, .36, 28, .72), (5, .62, 56, .85)) if r > .28 else ((4, .5, 40, .85),)):
            for i in range(k):
                with lib.under(lib.group("p", (0, 0, 0), (0, 0, 360 / k * i + ringi * 25))):
                    lib.ico("pt", (0, -r * rr, r * (.26 - .16 * ringi)), r * sz * .58, mat, (1.1, .24, .9), 2, (tilt, 0, 0))
    return g


auras.petal, items.rose = petal, rose

import aura  # noqa: E402


def against(o, root):
    """Where something is against a thing it hangs on. Blender does not keep matrix_world up to date for what is hidden."""
    m = Matrix()
    while o != root:
        m = o.matrix_parent_inverse @ o.matrix_basis @ m
        o = o.parent
    return m


# Which auras are made of too many pieces for a game, as in ../to_parts.py: every so many is kept, or left out.
THIN = {"petal": 2, "sc": 2, "co": 2, "em": 2, "dot": 2, "d": 2, "bub": 2, "s": 2}
LESS = {"shock": 3, "br": 2}


def alive(item, root, f0, f1, born=None, speed=1., away=None, step=1):
    """The pieces of the aura. They move by the same formulas as in the game (client/world/CaseAura)."""
    kinds = set(aura.WAYS_[item])
    pieces, seen = [], {}
    for o in [o for o in root.children if kit.base(o) in kinds]:
        kind, solids = kit.base(o), []
        seen[kind] = seen.get(kind, 0) + 1
        for c in lib.all_objs(o):
            if c.type == "MESH":
                solids += [(s, size, against(c, root) @ m, mat or material_of(c)) for s, size, m, mat in rec_of(c) or []]
        if solids and seen[kind] % THIN.get(kind, 1) == 0 and (kind not in LESS or seen[kind] % LESS[kind]):
            pieces.append((kind, solids))
        for c in lib.all_objs(o):
            bpy.data.objects.remove(c)
    EVENTS.append(dict(kind="aura", item=item, root=root, f0=int(f0), f1=int(away or f1), born=int(f0 if born is None else born), pieces=pieces))
    root["aura"] = 1
    _show(root, f0, away or f1, anew=True)


aura.alive = alive

import stage  # noqa: E402


def _curtain(s):
    """In folds, as the stage has it in the game."""
    velvet = lib.MATS["sg_vel"]
    deep = lib.M("sg_vel2", "#8A2620", .8)
    s.curtain = []
    for i in range(FOLDS):
        t = (i + .5) / FOLDS * 2 - 1
        s.curtain.append(lib.cyl("fold", (t * 9.3, 3.0 - 1.26 * t * t + .12 * (-1) ** i, 5.35), .42, 8.6, velvet if i % 2 else deep))


def _part(s, f, over=22):
    """The curtain opens: every fold runs to its side, its foot a little later. The two curves are those of the film."""
    probe = bpy.data.objects.new("probe", None)
    kit.keys(probe, "location", [(f, 0, "cubic.io"), (f + over, 1)], 0)
    kit.keys(probe, "location", [(f, 0, "sine.o"), (f + over * .5, .85, "back.o"), (f + over + 16, 0)], 1)
    for i, o in enumerate(s.curtain):
        x0, y0, z0 = o.location
        side, t = (1 if x0 > 0 else -1), abs(x0) / 9.3
        x1, y1 = side * (9.35 - (1 - t) * 1.75), 3.0 - 1.26 * (.81 + .19 * t) ** 2 + .18 * (-1) ** i

        def fn(k, x0=x0, y0=y0, x1=x1, y1=y1, side=side, t=t):
            u, lag = kit.value(probe, "location", 0, k), kit.value(probe, "location", 1, k)
            foot = -side * 1.5 * (1 - t) * lag
            return Matrix.Translation((kit.mix(x0, x1, u) + foot / 2, kit.mix(y0, y1, u), z0)) @ Matrix.Rotation(math.atan2(-foot, 8.6), 4, "Y")
        kit.bake(o, f, f + over + 16, fn, scale=False)
    bpy.data.objects.remove(probe)


def cheer(s, f0, f1, high=.75):
    """They jump by themselves in the game; here only who is late and who jumps high."""
    _show(s.fans, f0, None)
    rnd = random.Random(9)
    fans = []
    for o in s.fans:
        late, tall = rnd.uniform(-1.5, 2.5), rnd.uniform(.5, 1) * high
        fans.append((o, late, tall))
    EVENTS.append(dict(kind="cheer", f=int(f0), fans=fans))


stage.Stage._curtain, stage.Stage.part, stage.Stage.cheer = _curtain, _part, cheer

import cover  # noqa: E402

GRID = (10, 9)  # tiles of the cloth


def _coarse(me):
    """Which points of the fine cloth stand for it."""
    w = 119
    h = len(me.vertices) // w
    us = [round(i * (w - 1) / GRID[0]) for i in range(GRID[0] + 1)]
    vs = [round(j * (h - 1) / GRID[1]) for j in range(GRID[1] + 1)]
    return [v * w + u for v in vs for u in us]


_init, _beat, _fly = cover.Cover.__init__, cover.Cover._beat, cover.Cover.fly


def _new_cover(s, C):
    _init(s, C)
    pick = _coarse(s.cloth.data)
    blocks = s.cloth.data.shape_keys.key_blocks
    rest = [V(blocks["rest"].data[i].co) for i in pick]
    modes = {n: [V(blocks[n].data[i].co) - r for i, r in zip(pick, rest)] for n in ("kick", "toms", "shiver", "shiver2")}
    CLOTHS.append(dict(o=s.cloth, rest=rest, modes=modes, frames=None))


def _new_fly(s, f, frames, how):
    o = _fly(s, f, frames, how)
    pick = _coarse(o.data)
    CLOTHS.append(dict(o=o, rest=None, modes=None, f=int(f), frames=[[V(b.data[i].co) for i in pick] for b in o.data.shape_keys.key_blocks]))
    return o


cover.Cover.__init__, cover.Cover.fly = _new_cover, _new_fly

import cases  # noqa: E402
import prizes  # noqa: E402


def rain(f, end, mesh, mats, n, speed=(2.6, 4.2), scale=(1, 1), wide=(-9.5, 9.5), deep=(-7, 1.5), top=13.2, spin=5., late=1.1, seed=12, name="RAIN",
         sway=.5, now_=False, fade=0):
    """The numbers of every piece as the film has them; the game moves it by the same formula."""
    rnd = random.Random(seed)
    out = []
    for i in range(n):
        x, y, t0, v, q = rnd.uniform(*wide), rnd.uniform(*deep), rnd.uniform(-.1, late), rnd.uniform(*speed), rnd.uniform(*scale)
        a, b, c = (rnd.uniform(-spin, spin) for _ in range(3))
        z0 = rnd.uniform(1.2, top) if now_ else top
        out.append((i % len(mesh), i % len(mats), x, y, z0, 0 if now_ else t0, v, q, a, b, c))
    EVENTS.append(dict(kind="rain", f=int(f), mesh=list(mesh), mats=list(mats), sway=sway, fade=fade, drops=out))
    return []


def fire(name, spots, f0, f1, born, tall, wide, parent, mats, away=None, seed=0):
    """Flames that stand somewhere. In the game they flicker as those of the aura do."""
    root = lib.group(name)
    root.parent = parent
    r = random.Random(seed)
    with lib.under(root):
        for i, (p, k) in enumerate(spots):
            h, b = tall * k * r.uniform(.75, 1.15), wide * r.uniform(.85, 1.2)
            for m, q, dy in zip(mats, (1, .7, .42), (0, -.12, -.24)):
                auras.flame("fl", (p[0], p[1] + dy, p[2]), h * q, b * (q * .9 + .1), m, 0, seed * 50 + i)
    EVENTS.append(dict(kind="flames", root=root, f0=int(f0), f1=int(f1), born=int(born), away=None if away is None else int(away)))
    return root


prizes.rain, prizes.fire = rain, fire
import prizes_b  # noqa: E402,F401
import prizes_c  # noqa: E402

_snake, _bubbles, _implode = prizes_c.snake, prizes_c.bubbles, prizes_c.implode


def snake(*a, ribs=30, **k):
    """With fewer rings and fins on its back."""
    return _snake(*a, ribs=round(ribs * .68), **k)


def bubbles(f, end, at_, n, mat, *a, **k):
    """Clear balls instead of rings."""
    return _bubbles(f, end, at_, n, lib.M("fx_bubble", "#BFF6F2", e=1., alpha=.4), *a, **k)


def implode(f0, f1, to, mats, n, *a, **k):
    return _implode(f0, f1, to, mats, round(n * .6), *a, **k)


prizes_c.snake, prizes_c.bubbles, prizes_c.implode = snake, bubbles, implode


def fresh():
    """For the next film."""
    kit.fresh()
    parts.COUNT.clear()
    parts.TOL[0], parts.SOFT[0] = .007, .34
    for one in (REC, EVENTS, VINES, CLOTHS):
        one.clear()


def soft_top(x, knee=.68):
    """How the films bend what is brighter than white (kit.soft_top)."""
    room = 1 - knee
    return min(x, knee) + room * (1 - math.exp(-max(x - knee, 0) / room))


def hexed(rgb):
    """Linear to #RRGGBB."""
    out = []
    for x in rgb:
        x = max(0., min(1., x))
        out.append(round(255 * (12.92 * x if x <= .0031308 else 1.055 * x ** (1 / 2.4) - .055)))
    return "%02X%02X%02X" % tuple(out)


def name_of(o):
    return re.sub(r"\.\d+$", "", o.name)
