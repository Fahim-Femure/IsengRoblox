"""Turns what to_game.py wrote down into the data of the game. Plain Python with numpy:

    python to_luau.py _game ../../../../src/shared/cases/scenes

One file for the stage, one for each case with everything up to the moment the lock decides, and one for each ending.
Both endings of a case use the same case file, so nothing in it can give away which one comes. How to read the files is
written in src/shared/cases/Reel.luau.
"""
import json
import math
import os
import pickle
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np

from timeline import CASES, SPLIT

DIGITS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
TURN = np.array([[-1, 0, 0], [0, 0, 1], [0, 1, 0]], float)  # Blender to Roblox, as in ../parts.py
FAR = 64.  # studs: nothing moves further than this from what it hangs on
SMALL = .035  # studs, as in ../parts.py
SHINES = .8  # from here on something solid that glows is drawn as Neon; below that lamps still give it its shape
# Where the light of a lamp is compared with the film: a place on the stage and which way it looks (Blender's axes).
PROBES = [((0, 3.0, 5.0), (0, -1, 0)), ((-6, 2.4, 5), (0, -1, 0)), ((6, 2.4, 5), (0, -1, 0)), ((0, -1.7, 3.6), (0, -1, 0)), ((0, -1.7, 5.1), (0, -1, 0)),
          ((-.7, -1.2, 4.4), (-1, 0, 0)), ((.7, -1.2, 4.4), (1, 0, 0)), ((0, -.7, 4.4), (0, 1, 0)), ((0, -1.2, 6.2), (0, 0, 1)), ((0, -3.6, 1.6), (0, 0, 1)), ((-4, 0, 1.1), (0, 0, 1)), ((4, 0, 1.1), (0, 0, 1))]
AURA_AT, AURA_SIZE = np.array((0, .1, 2.8)), 2.75 / 1.875  # of the auras on the stage in the game (../to_parts.py)
HALO = (1.4, 2.2)  # the glow behind whoever plays: larger and stronger, because there is no haze in the game that takes light
# The red lamp of the lock: wood and leather take on more of its colour in the game than in the film, and the picture would
# flash red as often as is just allowed (check.py).
CALM = {"LGT_LockR": .7}
HERO, MARK = np.array((0, -1.2, 5.07)), np.array((0, -1.2, 1.57))


# ---------------------------------------------------------------- numbers as text
def pack(n, width):
    n = int(n)
    assert 0 <= n < 64 ** width, (n, width)
    out = ""
    for _ in range(width):
        out = DIGITS[n % 64] + out
        n //= 64
    return out


def share(x, width):
    """0 to 1."""
    return pack(round(min(1., max(0., float(x))) * (64 ** width - 1)), width)


def num(v):
    s = f"{v:.3f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def place(p):
    assert np.abs(p).max() < FAR, p
    return "".join(share((x + FAR) / (2 * FAR), 3) for x in p)


def spin(q):
    """A rotation (x, y, z, w) by its three smallest numbers."""
    k = int(np.argmax(np.abs(q)))
    if q[k] < 0:
        q = -q
    return DIGITS[k] + "".join(share((q[i] * math.sqrt(2) + 1) / 2, 2) for i in range(4) if i != k)


# ---------------------------------------------------------------- matrices
def quat(m):
    """Rotation matrices (n, 3, 3) to quaternions (n, 4) x, y, z, w, each on the side of the one before."""
    m = np.asarray(m, float).reshape(-1, 3, 3)
    t = np.stack([1 + m[:, 0, 0] - m[:, 1, 1] - m[:, 2, 2], 1 - m[:, 0, 0] + m[:, 1, 1] - m[:, 2, 2],
                  1 - m[:, 0, 0] - m[:, 1, 1] + m[:, 2, 2], 1 + m[:, 0, 0] + m[:, 1, 1] + m[:, 2, 2]], 1)
    k = t.argmax(1)
    q = np.empty((len(m), 4))
    a, b, c = m[:, 2, 1] - m[:, 1, 2], m[:, 0, 2] - m[:, 2, 0], m[:, 1, 0] - m[:, 0, 1]
    d, e, f = m[:, 1, 0] + m[:, 0, 1], m[:, 0, 2] + m[:, 2, 0], m[:, 2, 1] + m[:, 1, 2]
    rows = {0: (t[:, 0], d, e, a), 1: (d, t[:, 1], f, b), 2: (e, f, t[:, 2], c), 3: (a, b, c, t[:, 3])}
    for i, r in rows.items():
        s = k == i
        q[s] = np.stack(r, 1)[s]
    q /= np.linalg.norm(q, axis=1, keepdims=True)
    for i in range(1, len(q)):
        if (q[i] * q[i - 1]).sum() < 0:
            q[i] = -q[i]
    return q


def split(m):
    """Matrices (n, 4, 4) into place, rotation and scale along their own axes."""
    a = m[:, :3, :3]
    s = np.linalg.norm(a, axis=1)
    s = np.maximum(s, 1e-9)
    r = a / s[:, None, :]
    flip = np.linalg.det(r) < 0
    r[flip, :, 0] *= -1
    return m[:, :3, 3], quat(r), s


def slerp(a, b, u):
    d = np.clip((a * b).sum(-1), -1, 1)
    b = np.where((d < 0)[..., None], -b, b)
    d = np.abs(d)
    o = np.arccos(d)
    si = np.sin(o)
    near = si < 1e-5
    si = np.where(near, 1, si)
    x = np.where(near, 1 - u, np.sin((1 - u) * o) / si)
    y = np.where(near, u, np.sin(u * o) / si)
    q = a * x[..., None] + b * y[..., None]
    return q / np.linalg.norm(q, axis=-1, keepdims=True)


def thin(n, error, tol):
    """Which of n frames have to be keys, so that straight lines between them are never off by more than tol.
    error(i, j): how far off the frames between i and j are."""
    keys, i = [0], 0
    while i < n - 1:
        lo, step = i + 1, 2
        while True:  # further and further, then back
            j = min(i + step, n - 1)
            if error(i, j) <= tol:
                lo = j
                if j == n - 1:
                    break
                step *= 2
            else:
                hi = j
                while hi - lo > 1:
                    mid = (hi + lo) // 2
                    if error(i, mid) <= tol:
                        lo = mid
                    else:
                        hi = mid
                break
        keys.append(lo)
        i = lo
    return keys


def runs(mask):
    """Where a row of true and false is true: [(from, up to)]."""
    d = np.diff(np.concatenate([[0], mask.astype(int), [0]]))
    return list(zip(np.flatnonzero(d == 1), np.flatnonzero(d == -1)))


def windows(mask, end):
    """The same as text. Always there: -"""
    r = runs(mask)
    return "-" if r == [(0, end)] else ",".join(f"{a}:{b}" for a, b in r)


# ---------------------------------------------------------------- colours
def lin(h):
    c = [int(h.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return np.array([x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c])


def hexed(c):
    c = np.clip(c, 0, 1)
    v = np.where(c <= .0031308, 12.92 * c, 1.055 * c ** (1 / 2.4) - .055)
    return "".join("%02X" % round(float(255 * x)) for x in v)


def soft_top(x, knee=.68):
    """How the films bend what is brighter than white (kit.soft_top)."""
    return np.minimum(x, knee) + (1 - knee) * (1 - np.exp(-np.maximum(x - knee, 0) / (1 - knee)))


def codes(mt, level, frames):
    """What a surface looks like in the game in each of these frames: the kind of material and its colour."""
    clear = round((1 - (mt["alpha"] or 1)) * 100)
    if mt.get("glow"):
        c = mt["light"][frames] * (mt["power"][frames] * (level[frames] if mt.get("by_object") else 1))[:, None]
        return ["n" + hexed(x) for x in neon(c)], clear
    kind = "g" if clear else "m" if (mt["metal"] or 0) >= .6 else "s"
    shine = mt["light"][frames] * mt["power"][frames][:, None]
    out = []
    for b, s in zip(mt["base"][frames], shine):
        out.append("n" + hexed(neon(b * .35 + s)) if s.max() > SHINES else kind + hexed(soft_top(b + s)))
    return out, clear


def neon(c):
    """The colour of something that shines. In the film the glow around it keeps its colour when it is too bright itself;
    Roblox's Neon has only one colour, so it stays between the two."""
    most = np.maximum(c.max(-1, keepdims=True), 1e-6)
    return np.where(most > 1, .3 * soft_top(c) + .7 * c / most, soft_top(c))


def rgb(code):
    return np.array([int(code[-6:][i:i + 2], 16) for i in (0, 2, 4)], float)


def colour_keys(list_, tol=9):
    """Frames at which a colour has to be said again. Between two of the same kind it is mixed."""
    c = np.array([rgb(x) for x in list_])
    kind = [x[:-6] for x in list_]

    def error(i, j):
        if any(k != kind[i] for k in kind[i:j + 1]):
            return 1e9 if j > i + 1 or kind[i] != kind[j] else 0
        u = np.linspace(0, 1, j - i + 1)[:, None]
        return np.abs(c[i:j + 1] - (c[i] * (1 - u) + c[j] * u)).max()
    keys = [0]
    n = len(list_)
    start = 0
    while start < n:  # one stretch of one kind after the other
        stop = start
        while stop + 1 < n and kind[stop + 1] == kind[start]:
            stop += 1
        if start:
            keys.append(start)
        if stop > start:
            keys += [start + k for k in thin(stop - start + 1, lambda i, j, a=start: error(a + i, a + j), tol)[1:]]
        start = stop + 1
    return sorted(set(keys))


# ---------------------------------------------------------------- one film
class Film:
    def __init__(s, path):
        d = pickle.load(open(path, "rb"))
        s.d, s.end, s.objs, s.W = d, d["end"], d["objects"], d["W"]
        s.mats, n = d["mats"], len(s.objs)
        s.byname = {o["name"]: i for i, o in enumerate(s.objs)}
        s.kids = [[] for _ in range(n)]
        for i, o in enumerate(s.objs):
            if o["parent"] >= 0:
                s.kids[o["parent"]].append(i)
        # what the game draws by itself hangs on these
        s.flames = {}
        for e in d["events"]:
            if e["kind"] == "flames":
                s.flames[e["root"]] = e
        s.inflames = set()
        for r in s.flames:
            s.inflames |= set(s.below(r)) - {r}
        s.vine = {v["o"]: v for v in d["vines"]}
        s.cloth = {c["o"]: c for c in d["cloths"]}
        # how large everything is on the screen, to see when it is there at all
        s.big = np.linalg.norm(s.W[:, :, :3, :3], axis=2).max(2)
        s.there = np.zeros((s.end, n), bool)
        roots = {e["root"] for e in d["events"] if "root" in e}
        s.users = []
        for i, o in enumerate(s.objs):
            solids = o.get("solids")
            use = bool(solids) or o.get("fx") or i in s.vine or i in s.cloth or i in roots
            if not use or i in s.inflames:
                continue
            reach = max((max(size) for _, size, _, _ in solids), default=1.) if solids else 1.
            s.there[:, i] = o["seen"] & (s.big[:, i] * reach > .012)
            if i in roots:
                e = next(e for e in d["events"] if e.get("root") == i)
                s.there[:, i] = o["seen"]
                s.there[:e["f0"], i] = s.there[e["f1"]:, i] = False
            if s.there[:, i].any():
                s.users.append(i)

    def lit(s, k):
        """When a lamp is on."""
        l = s.d["lamps"][k]
        return l["seen"] & (l["energy"] > 1e-3)

    def below(s, i):
        out, todo = [], [i]
        while todo:
            k = todo.pop()
            out.append(k)
            todo += s.kids[k]
        return out

    def chain(s, i):
        out = [i]
        while s.objs[out[-1]]["parent"] >= 0:
            out.append(s.objs[out[-1]]["parent"])
        return out

    def needed(s):
        """For every object the frames in which something that hangs on it is there."""
        need = np.zeros((s.end, len(s.objs)), bool)
        for i in s.users:
            for k in s.chain(i):
                need[:, k] |= s.there[:, i]
        return need

    def local(s, i, frames):
        p = s.objs[i]["parent"]
        if p < 0:
            return s.W[frames, i]
        return np.linalg.inv(s.W[frames, p]) @ s.W[frames, i]

    def moving(s, need):
        """Which objects move against what they hang on."""
        out = set()
        for i in range(len(s.objs)):
            fr = np.flatnonzero(need[:, i])
            if s.objs[i]["parent"] >= 0:
                fr = fr[s.big[fr, s.objs[i]["parent"]] > 2e-3]
            if len(fr) < 2:
                continue
            m = s.local(i, fr)
            if np.ptp(m, axis=0).max() > 2e-4 * max(1, np.abs(m).max()):
                out.add(i)
        return out


class Track:
    """How one thing moves against what it hangs on, in one stretch of the film."""

    def __init__(s, m, frames, reach, unit):
        """m: matrices for these frames (they may have gaps). reach: how far its parts are from its origin.
        unit: how large one of its studs is on the stage."""
        s.frames = frames
        s.p, s.q, s.s = split(m)
        s.reach = reach
        s.tol = float(np.clip(.09 * reach * unit, .012, .035)) / unit
        s.flat = np.ptp(s.s, axis=1).max() < 2e-3 * s.s.max()  # the same in all directions
        s.pace = np.linalg.norm(np.diff(s.p, axis=0, append=s.p[-1:]), axis=1) if len(s.p) > 1 else np.zeros(1)  # nobody sees where exactly something fast is
        s.still = [np.ptp(s.p, axis=0).max() < 2e-3 / unit, 2 * np.arccos(np.clip(np.abs((s.q * s.q[0]).sum(1)), 0, 1)).max() * reach < .004 / unit,
                   np.ptp(s.s, axis=0).max() * reach < .004 / unit]

    def keys(s):
        out = []
        cut = np.flatnonzero(np.diff(s.frames) > 1) + 1
        for part in np.split(np.arange(len(s.frames)), cut):
            p, q, z, f, pace = s.p[part], s.q[part], s.s[part], s.frames[part], s.pace[part]

            def error(i, j):
                if j - i < 2:
                    return 0.
                k = np.arange(i + 1, j)
                u = (f[k] - f[i]) / (f[j] - f[i])
                e = np.linalg.norm(p[k] - (p[i] + (p[j] - p[i]) * u[:, None]), axis=1)
                r = slerp(np.repeat(q[i][None], len(k), 0), np.repeat(q[j][None], len(k), 0), u)
                e += 2 * np.arccos(np.clip(np.abs((r * q[k]).sum(1)), 0, 1)) * s.reach
                e += np.abs(z[k] - (z[i] + (z[j] - z[i]) * u[:, None])).max(1) * s.reach
                return (e - .14 * pace[k]).max()
            out += [part[k] for k in thin(len(part), error, s.tol)]
        return out

    def numbers(s, turned):
        """turned: they are in the world, so they are turned into Roblox's axes."""
        if not turned:
            return s.p, s.q
        return s.p @ TURN.T, quat(np.stack([TURN @ turn_of(v) for v in s.q]))

    def held(s, turned, k):
        """Where it is in one of its frames, as text."""
        p, q = s.numbers(turned)
        return " ".join([",".join(num(x) for x in p[k]), spin(q[k]), num(s.s[k].mean()) if s.flat else ",".join(num(x) for x in s.s[k])])

    def text(s, turned):
        p, q = s.numbers(turned)
        most = float(s.s.max())
        keys = [0] if all(s.still) else s.keys()
        head = [",".join(num(x) for x in p[0]) if s.still[0] else "*", spin(q[0]) if s.still[1] else "*",
                ("" if s.still[2] else "*") + (num(s.s[0].mean() if s.still[2] else most) if s.flat else ",".join(num(x) for x in (s.s[0] if s.still[2] else [most] * 3)))]
        body = ""
        if len(keys) > 1:
            for k in keys:
                body += pack(s.frames[k], 2)
                if not s.still[0]:
                    body += place(p[k])
                if not s.still[1]:
                    body += spin(q[k])
                if not s.still[2]:
                    body += share(s.s[k].mean() / most, 2) if s.flat else "".join(share(x / most, 2) for x in s.s[k])
        else:
            return s.held(turned, 0), 1
        return " ".join(head) + " " + body, len(keys)


def turn_of(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def shape_text(kind, size, m, paint, turned):
    """One part, as in ../parts.py. None if it is too small to see."""
    a = (TURN if turned else np.eye(3)) @ m[:3, :3]
    p = (TURN if turned else np.eye(3)) @ m[:3, 3]
    cols = np.linalg.norm(a, axis=0)
    size = np.array(size) * cols
    if size.max() < SMALL:
        return None
    r = a / np.maximum(cols, 1e-9)
    if np.linalg.det(r) < 0:
        r[:, 0] *= -1
    q = quat(r)[0]
    if q[3] < 0:
        q = -q
    if kind == "S" and np.ptp(size) > .08 * size.max():
        kind = "E"
    q = q[:3] if q[3] > .5 else q  # the reader works the fourth out, which is exact enough only when it is large
    return kind + " ".join([str(paint)] + [num(max(x, .02)) for x in size] + [num(x) for x in p] + [num(x) for x in q])


# ---------------------------------------------------------------- what there is
class Scope:
    """The stage (S), a case with what both of its films show (C), or an ending (P): its nodes, parts, colours, glows and
    lamps, each with a number. The stage and the case get the same numbers in every film, because they are counted by name
    and what belongs to one film only comes last."""

    def __init__(s, letter, film, kinds, moving, need):
        s.letter, s.film, s.moving, s.need = letter, film, moving, need
        f = film
        order = lambda i: (f.objs[i]["part"] == "E", len(f.chain(i)), f.objs[i]["name"])
        s.users = sorted((i for i in f.users if f.objs[i]["part"] in kinds), key=order)
        hung = set()
        for i in s.users:
            hung |= {k for k in f.chain(i) if k in moving and f.objs[k]["part"] in kinds}
        s.nodes = sorted(hung, key=order)
        s.number = {i: k + 1 for k, i in enumerate(s.nodes)}
        s.paints, s.classes, s.parts, s.fx, s.vines, s.cloths = {}, {}, {}, [], [], []
        s.late = set()  # colours that only what is made on the way has (part E)
        lamps = [(l["part"] == "E", l["name"], k) for k, l in enumerate(f.d["lamps"]) if l["part"] in kinds]
        s.lamps = [k for _, _, k in sorted(lamps) if f.d["lamps"][k]["part"] in "SC" or f.lit(k).any()]


class Writer:
    """One film in the form of the game."""

    def __init__(s, film, moving, need):
        s.f, s.moving, s.need = film, moving, need
        s.scopes = [Scope("S", film, "S", moving, need), Scope("C", film, "CE", moving, need), Scope("P", film, "P", moving, need)]
        s.S, s.C, s.P = s.scopes
        s.where = {i: f"{sc.letter}{n}" for sc in s.scopes for i, n in sc.number.items()}
        s.reach = {}
        for sc in s.scopes:
            s._sort(sc)

    def node(s, i):
        """What something hangs on: the nearest thing above it, or itself, that moves."""
        return next((k for k in s.f.chain(i) if k in s.moving), None)

    def paint(s, sc, mat, obj):
        own = s.f.mats[mat].get("by_object") and obj is not None
        key = (mat, s.f.objs[obj]["name"] if own else None)
        if key not in sc.paints:
            sc.paints[key] = [mat, obj if own else None, np.zeros(s.f.end, bool)]
            if obj is not None and s.f.objs[obj]["part"] == "E":
                sc.late.add(key)
        if obj is not None:
            sc.paints[key][2] |= s.f.there[:, obj]
        return list(sc.paints).index(key) + 1

    def times_of(s, sc, i):
        """Everything that is there at the same times has the same number."""
        o = s.f.objs[i]
        key = o["name"] if o["part"] == "C" else s.f.there[:, i].tobytes()
        sc.classes.setdefault(key, i)
        return list(sc.classes).index(key) + 1

    def _sort(s, sc):
        f = s.f
        for i in sc.users:
            o, node, fr = f.objs[i], s.node(i), np.flatnonzero(f.there[:, i])
            fr = fr if len(fr) else np.arange(f.end)
            if node is None:
                k = fr[len(fr) // 2]
                m = f.W[k, i]
            else:  # in the frame in which it is largest, for the numbers to be exact
                k = fr[np.argmax(f.big[fr, node])]
                m = np.linalg.inv(f.W[k, node]) @ f.W[k, i]
            at = (i, "-" if node is None else s.where[node], s.times_of(sc, i), m, TURN if node is None else np.eye(3))
            solids = o.get("solids") or []
            if i in f.vine:
                sc.vines.append(at)
            elif i in f.cloth:
                sc.cloths.append(at)
            elif o.get("fx"):
                sc.fx.append(at)
            for shape, size, local, mat in solids if not o.get("fx") else []:
                text = shape_text(shape, size, m @ local, s.paint(sc, mat, i), node is None)
                if text:
                    sc.parts.setdefault(at[1:3], []).append(text)
            if node is None:
                continue
            reach = 0.  # how far it goes out from what it hangs on, for how exact that has to move
            for _, size, local, _ in solids:
                q = m @ local
                reach = max(reach, np.linalg.norm(q[:3, 3]) + .5 * np.linalg.norm(np.array(size) * np.linalg.norm(q[:3, :3], axis=0)))
            if i in f.vine:
                reach = np.abs(f.vine[i]["pts"]).max()
            reach = reach or 1.
            here = node
            while here is not None:
                s.reach[here] = max(s.reach.get(here, .02), float(reach))
                up = s.node(f.objs[here]["parent"]) if f.objs[here]["parent"] >= 0 else None
                if up is not None and f.big[k, up] > 2e-3:
                    r = np.linalg.inv(f.W[k, up]) @ f.W[k, here]
                    reach = reach * np.linalg.norm(r[:3, :3], axis=0).max() + np.linalg.norm(r[:3, 3])
                here = up

    # -------------------------------------------------- how the nodes move
    def track(s, i, a, b):
        """The movement of a node from frame a up to b, None if nobody needs it then."""
        f = s.f
        p = f.objs[i]["parent"]
        up = s.node(p) if p >= 0 else None
        fr = np.arange(a, b)
        fr = fr[s.need[a:b, i]]
        if up is not None:
            fr = fr[f.big[fr, up] > 2e-3]
        if not len(fr):
            return None
        m = f.W[fr, i] if up is None else np.linalg.inv(f.W[fr, up]) @ f.W[fr, i]
        unit = 1. if up is None else float(np.clip(np.median(f.big[fr, up]), .05, 20))
        return Track(m, fr, s.reach.get(i, 1.), unit), up is None

    def nodes(s, sc):
        """What each node hangs on."""
        out = []
        for i in sc.nodes:
            p = s.f.objs[i]["parent"]
            up = s.node(p) if p >= 0 else None
            out.append("-" if up is None else s.where[up])
        return out

    def moves(s, sc, a, b, last):
        """Only what is said anew: `last` is where every node was left."""
        out = []
        for i in sc.nodes:
            if a > 0 and s.f.objs[i]["part"] == "E":
                continue  # the file of the case has told all of it
            t = s.track(i, a, b if s.f.objs[i]["part"] != "E" else s.f.end)
            if t is None:
                continue
            text, _ = t[0].text(t[1])
            if len(text.split(" ")) == 3 and last.get(s.where[i]) == text:
                continue
            out.append(f"{s.where[i]} {text}")
            last[s.where[i]] = t[0].held(t[1], -1)
        return out

    # -------------------------------------------------- colours
    def colours(s, sc, a, b, last):
        out = []
        for n, (mat, obj, there) in enumerate(sc.paints.values()):
            if a > 0 and (mat, obj and s.f.objs[obj]["name"]) in sc.late:
                continue
            mt = s.f.mats[mat]
            fr = np.arange(a, b)[there[a:b]]
            if not len(fr):
                continue
            level = s.f.objs[obj]["level"] if obj is not None else None
            list_, _ = codes(mt, level, fr)
            ks = colour_keys(list_)
            if len(ks) > 1 and all(list_[k] == list_[0] for k in ks):
                ks = ks[:1]
            ref = f"{sc.letter}{n + 1}"
            if len(ks) > 1 or last.get(ref) != list_[0]:
                out.append(f"{ref} " + "".join(pack(fr[k], 2) + list_[k] for k in ks))
            last[ref] = list_[-1]
        return out

    def palette(s, sc):
        """How clear every colour is: that does not change."""
        return ["%02d" % round((1 - (s.f.mats[mat]["alpha"] or 1)) * 100) for mat, _, _ in sc.paints.values()]

    def times(s, sc, a, b):
        out = []
        for i in sc.classes.values():
            m = s.f.there[:, i].copy()
            m[:a] = m[b if s.f.objs[i]["part"] != "E" else s.f.end:] = False
            if a > 0 and s.f.objs[i]["part"] == "E":
                m[:] = False
            r = runs(m)
            out.append("-" if r == [(a, b)] else ",".join(f"{x}:{y}" for x, y in r))
        return out

    # -------------------------------------------------- glows
    def glows(s, sc):
        """What kind of light, how large, and where; for a ray from where to where."""
        out = []
        for i, where, cls, m, T in sc.fx:
            o = s.f.objs[i]
            size = np.linalg.norm(m[:3, :3], axis=0)
            if o["fx"] == "cone":
                r0, r1, z0, z1 = o["cone"]
                ends = [T @ (m @ np.array((0, 0, z, 1)))[:3] for z in (z0, z1)]
                out.append(f"{where} {cls} cone {num(r0 * size[0])} {num(r1 * size[0])} " + " ".join(num(x) for x in (*ends[0], *ends[1])))
            else:
                if o["base"] == "halo" and sc.letter == "S":
                    size = size * HALO[0]
                if o["fx"] == "disc":  # a soft round light that looks at the camera, as a ball does; further back, so that it does not cut through what is in front of it
                    p = T @ (m[:3, 3] + (0, 1.6, 0))
                    out.append(f"{where} {cls} ball {num(size[0])} {num(size[0])} " + " ".join(num(x) for x in (*p, 0, 1, 0)))
                    continue
                n = T @ (m[:3, 2] / max(size[2], 1e-9))  # which way a flat one looks
                out.append(f"{where} {cls} {o['fx']} {num(size[0])} {num(size[2])} " + " ".join(num(x) for x in (*(T @ m[:3, 3]), *n)))
        return out

    def shines(s, sc, a, b):
        out = []
        for k, (i, *_) in enumerate(sc.fx):
            o = s.f.objs[i]
            if a > 0 and o["part"] == "E":
                continue
            mt = s.f.mats[o["mat"]]
            stop = b if o["part"] != "E" else s.f.end
            fr = np.arange(a, stop)[s.f.there[a:stop, i]]
            if not len(fr):
                continue
            power = np.maximum(o["level"][fr] * mt["strength"], 0) * (HALO[1] if o["base"] == "halo" and sc.letter == "S" else 1)
            c = [hexed(x) for x in mt["light"][fr]] if mt.get("light") is not None else [mt["hex"].lstrip("#")] * len(fr)
            out.append(f"{sc.letter}{k + 1} " + shine_text(fr, power, c))
        return out

    # -------------------------------------------------- lamps
    def lamps(s, sc):
        out = []
        for k in sc.lamps:
            l = s.f.d["lamps"][k]
            angle = math.degrees(l["angle"]) if l["type"] == "SPOT" else 150
            out.append(f"{'P' if l['type'] == 'POINT' else 'S'} {num(angle)} {num(fitted(l)[0])} {1 if l['shadow'] else 0}")
        return out

    def beams(s, sc, a, b):
        """How strong they are, and where they stand."""
        out = []
        for n, k in enumerate(sc.lamps):
            l = s.f.d["lamps"][k]
            if a > 0 and l["part"] == "E":
                continue
            stop = b if l["part"] != "E" else s.f.end
            fr = np.arange(a, stop)
            watts = np.where(l["seen"][fr], l["energy"][fr], 0)
            if watts.max() < 1e-3:
                continue
            power = watts * fitted(l)[1] * CALM.get(l["name"], 1)
            on = fr[watts > 1e-3]
            text, _ = Track(l["W"][on], on, 1.5, 1.).text(True)
            out.append(f"{sc.letter}{n + 1} {shine_text(fr, power, [hexed(x) for x in l['color'][fr]])}|{text}")
        return out

    def camera(s, a, b):
        c = s.f.d["camera"]
        _, q, _ = split(c["W"][a:b])
        out, cuts = "", []
        for k, f in enumerate(range(a, b)):
            if f == a or c["which"][f] != c["which"][f - 1]:
                cuts.append(str(f))
            # 36 mm of film, 16 to 9: how much the camera sees from top to bottom
            fov = math.degrees(2 * math.atan(18 / c["lens"][f] * 9 / 16))
            out += place(TURN @ c["W"][f, :3, 3]) + spin(quat(TURN @ turn_of(q[k]))[0]) + share(fov / 120, 2)
            out += share((c["focus"][f] if c["stop"][f] else 0) / 64, 2)
        return out, cuts

    # -------------------------------------------------- what grows, and what bends
    def vines(s, sc):
        out = []
        for i, where, cls, m, T in sc.vines:
            v = s.f.vine[i]
            pts = (m[:3, :3] @ v["pts"].T).T + m[:3, 3]
            k = np.linalg.norm(m[:3, :3], axis=0).max()
            wide = v["radii"] * (v["flat"] or 1) * k
            keep = bends(np.concatenate([pts, wide[:, None] * 1.5], 1), max(.5 * wide.max(), .02))
            pts = pts @ T.T
            fr = np.flatnonzero(s.f.there[:, i])
            keys = thin(len(fr), lambda a, b: max(np.abs(x[fr[a:b + 1]] - np.linspace(x[fr[a]], x[fr[b]], b - a + 1)).max() for x in (v["from"], v["to"])), .006)
            grown = "".join(pack(fr[q], 2) + share(v["from"][fr[q]], 2) + share(v["to"][fr[q]], 2) for q in keys)
            out.append(f"{where} {cls} {s.paint(sc, v['mat'], i)} {1 if v['flat'] else 0}{1 if v['taper'] else 0} {grown} " + ";".join(" ".join(num(x) for x in (*pts[q], wide[q])) for q in keep))
        return out

    def cloths(s, sc):
        """A surface in tiles: where its corners are. Either it bulges in some ways, more or less, or it is told
        every third frame."""
        out = []
        for i, where, cls, m, T in sc.cloths:
            c = s.f.cloth[i]
            turned = lambda p: ((m[:3, :3] @ np.asarray(p).T).T + m[:3, 3]) @ T.T
            head = f"{where} {cls} {s.paint(sc, c['mat'], i)} {s.paint(sc, c['hem'], i)} {c['grid'][0]} {c['grid'][1]} "
            if "rest" in c:
                fr = np.flatnonzero(s.f.there[:, i])
                body = "bulge " + "".join(place(p) for p in turned(c["rest"]))
                for n in c["modes"]:
                    d = c["modes"][n] @ m[:3, :3].T @ T.T
                    amount = c["amount"][n][fr]
                    keys = thin(len(fr), lambda a, b: np.abs(amount[a:b + 1] - np.linspace(amount[a], amount[b], b - a + 1)).max(), .04)
                    body += " " + "".join(share((x + 1) / 2, 2) for p in d for x in p) + " " + "".join(pack(fr[q], 2) + share((amount[q] + 3) / 6, 2) for q in keys)
            else:
                n = len(c["frames"])
                keep = sorted({*range(0, n, 3), n - 1})
                body = "fly " + " ".join(pack(c["f"] + q, 2) + "".join(place(p) for p in turned(c["frames"][q])) for q in keep)
            out.append(head + body)
        return out

    # -------------------------------------------------- what the game does by itself
    def events(s, letters):
        out = []
        for e in s.f.d["events"]:
            if e["part"] not in letters:
                continue
            f, kind = e.get("f", e.get("f0")), e["kind"]
            col = lambda m, f=f: codes(s.f.mats[m], np.ones(s.f.end), np.array([min(f + 1, s.f.end - 1)]))[0][0]
            plain = lambda solids: ";".join(x for x in (shape_text(k, size, m, 1, False) for k, size, m in solids) if x)
            T = lambda p: TURN @ np.array(p, float)
            many = lambda *x: " ".join(num(float(v)) for v in x)
            if kind == "sparks":
                out.append("|".join(["sparks", str(f), str(e["n"]), many(*T(e["axis"]), e["spread"]), many(*e["speed"], *e["life"], *e["thick"], e["long"], e["g"], e["drag"]),
                                     "-" if e["floor"] is None else num(e["floor"]), " ".join(col(m) for m in e["mats"]),
                                     ";".join(many(*T(p)) for p in e["at"]), plain(e["me"]) if e["tumble"] else "", many(*T(e["eye"])) if e["eye"] else ""]))
            elif kind == "rain":
                drops = "".join(DIGITS[a] + DIGITS[b] + place(T((x, y, z))) + share(t / 4, 2) + share((v + 8) / 16, 2) + share(q / 2, 2) + "".join(share((w + 8) / 16, 2) for w in spin_)
                                for a, b, x, y, z, t, v, q, *spin_ in e["drops"])
                out.append("|".join(["rain", str(f), many(e["sway"], e["fade"]), " ".join(col(m) for m in e["mats"]), "/".join(plain(x) for x in e["mesh"]), drops]))
            elif kind == "cheer":
                out.append("|".join(["cheer", str(f), ";".join(f"{s.where[i]} {num(late)} {num(tall)}" for i, late, tall in e["fans"])]))
            elif kind == "aura":
                # in the space the auras have on the stage in the game: the ways they move are written for that
                own = np.eye(4)
                own[:3, :3] *= AURA_SIZE
                own[:3, 3] = AURA_AT
                pieces = []
                for kind_, solids in e["pieces"]:
                    text = [x for x in (shape_text(k, size, own @ m, s.paint(s.P, mat, e["root"]), True) for k, size, m, mat in solids) if x]
                    if text:
                        pieces.append(kind_ + ":" + ";".join(text))
                out.append("|".join(["aura", str(f), str(e["f1"]), str(e["born"]), e["item"], s.ref(e["root"]), "/".join(pieces)]))
            elif kind == "flames":
                root = e["root"]
                pieces = []
                for i in s.f.below(root):
                    if i != root and s.f.objs[i].get("solids"):
                        m = np.linalg.inv(s.f.W[0, root]) @ s.f.W[0, i]
                        pieces.append(";".join(x for x in (shape_text(k, size, m @ l, s.paint(s.P, mat, root), False) for k, size, l, mat in s.f.objs[i]["solids"]) if x))
                there = np.flatnonzero(s.f.there[:, root])
                out.append("|".join(["flames", str(there[0]), str(there[-1] + 1), str(e["born"]), "-" if e["away"] is None else str(e["away"]), s.ref(root), "/".join(pieces)]))
        return out

    def ref(s, i):
        """A thing without parts of its own: what it hangs on and where, unless it is a node."""
        node = s.node(i)
        if node == i:
            return s.where[i]
        k = np.flatnonzero(s.f.there[:, i])[0]
        m = s.f.W[k, i] if node is None else np.linalg.inv(s.f.W[k, node]) @ s.f.W[k, i]
        text, _ = Track(m[None], np.array([k]), 1., 1.).text(node is None)
        return ("-" if node is None else s.where[node]) + " " + text


def fitted(l):
    """The range of a lamp in the game, and its strength for one watt in Blender: what stands on the stage gets as much
    light as in the film. There light fades with the square of the distance; in the game in a straight line, as far as
    anybody knows (D61)."""
    k = int(np.argmax(l["energy"] * l["seen"]))
    p, m = l["W"][k, :3, 3], l["W"][k, :3, :3]
    way, spot, area = -m[:, 2] / np.linalg.norm(m[:, 2]), l["type"] == "SPOT", l["type"] == "AREA"
    half = l["angle"] / 2 if spot else math.radians(75)
    film, dist, face = [], [], []
    for q, n in PROBES:
        v = np.array(q, float) - p
        d = np.linalg.norm(v)
        v /= d
        a = math.acos(float(np.clip(v @ way, -1, 1)))
        lit = 1. if l["type"] == "POINT" else float(np.clip((half - a) / (half * .4), 0, 1))
        f = max(0., -float(v @ np.array(n, float))) * lit
        w = 1 / math.pi ** 2 * max(0, math.cos(a)) if area else 1 / (4 * math.pi ** 2)
        film.append(min(w / max(d, .8) ** 2 * f * l["energy"][k], 2.2))  # what is brighter is white in both
        dist.append(d)
        face.append(f)
    film, dist, face = map(np.array, (film, dist, face))
    if film.sum() < 1e-4:  # it only shines past the stage
        far = float(np.clip(np.linalg.norm(p - HERO), 2, 20))
        return min(60, 2.4 * far), 1 / (4 * math.pi ** 2) / far ** 2 / (1 - 1 / 2.4)
    best = None
    root = np.sqrt(film)  # as the eye sees it: a dark curtain that is too bright counts as much as a bright case
    for reach in np.geomspace(4, 60, 40):
        shape = np.sqrt(np.maximum(0, 1 - dist / reach) * face)
        if shape.sum() < 1e-3:
            continue
        k_ = (root * shape).sum() / (shape * shape).sum()
        off = ((root - k_ * shape) ** 2).sum()
        if best is None or off < best[0]:
            best = off, float(reach), float(k_ ** 2)
    return best[1], best[2] / l["energy"][k]


def bends(P, tol):
    """The points of a line that are needed (Ramer, Douglas and Peucker)."""
    def go(i, j):
        if j - i < 2:
            return [i, j]
        d = P[j] - P[i]
        v = P[i + 1:j] - P[i]
        n = (d * d).sum()
        off = np.linalg.norm(v - np.outer((v @ d) / n, d) if n > 1e-12 else v, axis=1)
        k = int(off.argmax())
        return go(i, i + 1 + k) + go(i + 1 + k, j)[1:] if off[k] > tol else [i, j]
    return go(0, len(P) - 1)


def shine_text(fr, power, c):
    """How strong and in which colour: '<colour or *> <most> <keys>'."""
    most = max(float(power.max()), 1e-4)
    tone = np.array([rgb(x) for x in c])
    same = np.ptp(tone, axis=0).max() < 4

    def error(i, j):
        u = np.linspace(0, 1, j - i + 1)
        e = np.abs(power[i:j + 1] - (power[i] * (1 - u) + power[j] * u)).max() / most / .035
        if not same:
            e = max(e, np.abs(tone[i:j + 1] - (tone[i] * (1 - u[:, None]) + tone[j] * u[:, None])).max() / 12)
        return e
    keys = [0] if np.ptp(power) < 1e-3 * most and same else thin(len(fr), error, 1.)
    return f"{c[0] if same else '*'} {num(most)} " + "".join(pack(fr[k], 2) + ("" if same else c[k]) + share(power[k] / most, 2) for k in keys)


# ---------------------------------------------------------------- files
def long(lines):
    return "[[" + "\n".join(lines) + "]]"


def write(path, fields):
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("--!strict\n-- Made by art/blender/encore/openings/to_luau.py. Do not edit by hand; shared/cases/Reel reads it.\n"
                "-- stylua: ignore\nreturn {\n" + "".join(f"\t{k} = {v},\n" for k, v in fields) + "}\n")


def things(w, sc):
    """What there is in a scope."""
    vines, cloths = w.vines(sc), w.cloths(sc)  # first: they use colours too
    parts, known = [], {}
    for (node, cls), p in sc.parts.items():
        p = ";".join(p)
        parts.append(f"{node} {cls} " + (f"={known[p]}" if p in known else p))  # as in that line
        known.setdefault(p, len(parts))
    out = [("nodes", long(w.nodes(sc))), ("clear", '"' + " ".join(w.palette(sc)) + '"'), ("parts", long(parts)), ("glows", long(w.glows(sc))), ("lamps", long(w.lamps(sc)))]
    if vines:
        out.append(("vines", long(vines)))
    if cloths:
        out.append(("cloths", long(cloths)))
    return out


def stretch(w, a, b, last, scopes):
    """What happens from frame a up to b."""
    out = []
    for name, get in (("moves", w.moves), ("colours", w.colours)):
        out.append((name, long([x for sc in scopes for x in get(sc, a, b, last.setdefault(name, {}))])))
    for sc in scopes:
        out.append(("times" + sc.letter, '"' + " ".join(w.times(sc, a, b)) + '"'))
    out.append(("shines", long([x for sc in scopes for x in w.shines(sc, a, b)])))
    out.append(("beams", long([x for sc in scopes for x in w.beams(sc, a, b)])))
    camera, cuts = w.camera(a, b)
    out += [("from", a), ("to", b), ("cuts", '"' + " ".join(cuts) + '"'), ("camera", f'"{camera}"')]
    flash = w.f.d["flash"][a:b]
    out.append(("flash", '"' + ("".join(share(x / 4, 2) for x in flash) if flash.max() > .01 else "") + '"'))
    return out


def moving_of(path):
    f = Film(path)
    need = f.needed()
    return [f.objs[i]["name"] for i in f.moving(need) if f.objs[i]["part"] == "S"]


def one_case(args):
    folder, out, case, stage_moves, with_stage = args
    films = [Film(os.path.join(folder, item + ".pickle")) for item in CASES[case]]
    a, b = films
    both = {f.objs[i]["name"] for f in films for i in f.users if f.objs[i]["part"] in "SC"}  # some are only seen in one of them
    for f in films:
        f.users += [f.byname[n] for n in sorted(both) if f.byname[n] not in f.users]
    needs = [f.needed() for f in films]
    moves = [f.moving(n) for f, n in zip(films, needs)]
    shared = set(stage_moves) | {f.objs[i]["name"] for f, m in zip(films, moves) for i in m if f.objs[i]["part"] == "C"}
    ws = []
    for f, n, m in zip(films, needs, moves):
        ws.append(Writer(f, {f.byname[x] for x in shared if x in f.byname} | {i for i in m if f.objs[i]["part"] in "EP"}, n))
    stats = {}
    first = ws[0]
    if with_stage:  # the stage as it is at the very beginning
        fields = things(first, first.S)
        last = {}
        rest = stretch(first, 0, 1, last, [first.S])
        write(os.path.join(out, "stage.luau"), fields + [x for x in rest if x[0] in ("moves", "colours")])
    zero = {}
    stretch(first, 0, 1, zero, [first.S])  # what the file of the stage says
    lasts = []
    for k, w in enumerate(ws):
        last = {n: dict(v) for n, v in zero.items()}
        fields = things(w, w.C) + stretch(w, 0, SPLIT, last, [w.S, w.C]) + [("events", long(w.events("SCE")))]
        if k == 0:
            write(os.path.join(out, f"case_{case}.luau"), fields)
        lasts.append(last)
    for w, last in zip(ws, lasts):
        f = w.f
        ev = w.events("P")
        fields = things(w, w.P) + stretch(w, SPLIT, f.end, last, [w.S, w.C, w.P]) + [("events", long(ev)), ("marks", "{ " + ", ".join(f"{k} = {v}" for k, v in f.d["marks"].items() if k != "end") + " }"),
                                                                                      ("hits", '"' + " ".join(f"{int(q)}:{num(v)}" for q, v in f.d["hits"]) + '"')]
        write(os.path.join(out, f"{f.d['item']}.luau"), fields)
        count = np.zeros(f.end, int)
        for sc in w.scopes:
            keys = list(sc.classes.values())
            for (_, cls), p in sc.parts.items():
                count += f.there[:, keys[cls - 1]] * len(p)
        stats[f.d["item"]] = {"parts at once": int(count.max()), "parts": int(sum(len(p) for sc in w.scopes for p in sc.parts.values())), "nodes": sum(len(sc.nodes) for sc in w.scopes),
                              "kB": round(os.path.getsize(os.path.join(out, f"{f.d['item']}.luau")) / 1000), "case kB": round(os.path.getsize(os.path.join(out, f"case_{case}.luau")) / 1000)}
    return stats


def main():
    folder, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    items = [i for pair in CASES.values() for i in pair]
    with ProcessPoolExecutor(6) as pool:
        moves = set(sum(pool.map(moving_of, [os.path.join(folder, i + ".pickle") for i in items]), []))
        moves |= {o["name"] for o in Film(os.path.join(folder, items[0] + ".pickle")).objs if o["base"] == "FAN"}
        todo = [(folder, out, case, sorted(moves), k == 0) for k, case in enumerate(CASES)]
        for stats in pool.map(one_case, todo):
            for item, d in stats.items():
                print(f"{item:12}", d, flush=True)
    print("stage kB", round(os.path.getsize(os.path.join(out, "stage.luau")) / 1000), " all kB", round(sum(os.path.getsize(os.path.join(out, n)) for n in os.listdir(out)) / 1000))


if __name__ == "__main__":
    main()
