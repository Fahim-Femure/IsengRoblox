"""How the twelve auras of ../auras.py come up and move. The same ways as in the game (client/world/CaseAura.luau), as
keyframes. Every piece is a direct child of the root of the aura; t is in seconds from the moment the aura is born."""
from collections import Counter

from kit import *
import auras


def back(x):
    """Past the goal and back again."""
    x = clamp(x) - 1
    return max(.001, 1 + 2.70158 * x ** 3 + 1.70158 * x * x)


class Piece:
    def __init__(s, o, i, n):
        s.o, s.i, s.n, s.turn = o, i, n, (i + 1) / n
        s.rest = o.matrix_basis.copy()
        if o.type == "EMPTY":
            s.at = s.foot = V(o.location)
        else:
            s.at, s.foot = middle(o), middle(o, True)
        s.hub = V((0, 0, 0))


def lot(*a):
    return (math.sin(sum(x * k for x, k in zip(a, (12.9898, 78.233, 37.719)))) * 43758.5453) % 1


# every way: (piece, seconds) -> matrix in the space of the aura
def flicker(late=.012, lean=.12):
    def fn(p, t):
        a, b = t * 5.6 + p.i * 1.7, t * 8.3 + p.i * 2.9
        g = back((t - abs(p.at.x) * .16 - (p.i % 3) * .03) / .35)
        m = rot(0, math.degrees(lean) * math.sin(a), 0) @ scl(.55 + .45 * min(g, 1), 1, g * (1 + .13 * math.sin(a * 1.3) + .09 * math.sin(b * 1.9)))
        return around(p.foot, m) @ p.rest
    return fn


def climb(speed, drift, spin, low, high, circle=0., delay=0.):
    """Up (or down) and again from the start. Small at both ends."""
    def fn(p, t):
        span = high - low
        u = ((p.at.z - low) / span + t * speed / span + p.turn * 7) % 1
        z = low + u * span
        s = min(1, min(u, 1 - u) * 7) * clamp((t - delay - p.turn * .5) / .35)
        m = Matrix.Translation((drift * math.sin(t * 1.3 + p.turn * 40), drift * math.cos(t * .9 + p.turn * 23), z - p.at.z))
        w = t * spin
        return rot(0, 0, math.degrees(t * circle)) @ m @ around(p.at, rot(math.degrees(w), math.degrees(w * .7) + p.turn * 500, math.degrees(w * .4)) @ scl(max(.001, s))) @ p.rest
    return fn


def drift(bob, spin, circle, delay=.5, dur=.5, under_=None):
    """On the spot, a little up and down. under_: comes up from this depth."""
    def fn(p, t):
        g = back((t - p.turn * delay) / dur)
        z = bob * math.sin(t * 1.4 + p.turn * TAU)
        if under_ is not None:
            z += (under_ - p.at.z) * (1 - smooth((t - p.turn * delay) / (dur * 1.5)))
        return rot(0, 0, math.degrees(t * circle)) @ Matrix.Translation((0, 0, z)) @ around(p.at, rot(math.degrees(t * spin * .6), math.degrees(t * spin), 0) @ scl(g)) @ p.rest
    return fn


def twinkle(speed, delay=.4):
    def fn(p, t):
        s = (.55 + .45 * math.sin(t * speed + p.turn * 50)) * clamp((t - p.turn * delay) / .3)
        return around(p.at, scl(max(.001, s))) @ p.rest
    return fn


def strike(rate=9, share=.42):
    """There for a blink, gone, there again; about as many at any time, so that the whole does not flash."""
    def fn(p, t):
        on = t >= 0 and lot(math.floor(t * rate), round(p.at.x * 3), round(p.at.z * 3)) > share
        return around(p.at, scl(1 if on else .001)) @ Matrix.Translation((.05 * math.sin(t * 41 + p.i), 0, 0)) @ p.rest
    return fn


def sprout(order, dur=.4, pulse_=.0, speed=1.3):
    """Grows out of its own origin."""
    def fn(p, t):
        g = back((t - order(p)) / dur) * (1 + pulse_ * math.sin(t * speed * 3 - p.turn * TAU))
        return p.rest @ scl(max(.001, g))
    return fn


def wheel(speed, swing=None, order=lambda p: p.turn * .5, dur=.35):
    """Turns around the middle of the aura like a wheel that faces us."""
    def fn(p, t):
        a = swing * math.sin(t * speed * 5) if swing else t * speed
        return around(p.hub, rot(0, math.degrees(a), 0)) @ around(p.hub, scl(back((t - order(p)) / dur))) @ p.rest
    return fn


def spread(order, dur=.5, breathe=.0, speed=2.6):
    """Rings on the floor that run outwards."""
    def fn(p, t):
        g = back((t - order(p)) / dur)
        k = 1 + breathe * math.sin(t * speed - p.turn * TAU)
        return around((0, 0, p.at.z), scl(g * k, g * k, 1)) @ p.rest
    return fn


def planet(p, t):
    """On its ring. The three rings of the aura stand as they were made (a_ringfall)."""
    axis = p.rest.to_3x3() @ V((0, 0, 1))
    g = back((t - .15 * p.i) / .6)
    return around(p.at, Matrix.Rotation(t * (.95 - .2 * p.i), 4, axis) @ scl(g)) @ p.rest


def ring_up(p, t):
    axis = p.rest.to_3x3() @ V((1, 0, 0))
    u = clamp((t - .12 * p.i) / .7)
    return around(p.at, Matrix.Rotation(2.4 * (1 - smooth(u)), 4, axis) @ scl(back(u))) @ p.rest


def voice(p, t):
    a = math.atan2(p.at.y, p.at.x)
    g = back((t - .35 * abs(a) / math.pi) / .3)
    k = .35 + .9 * abs(math.sin(a * 3 + t * 5.2) * math.sin(a + t * 2.1)) + .35 * abs(math.sin(t * TAU))
    return around(p.at, scl(1, 1, g * k)) @ p.rest


def call(p, t):
    """Arcs that leave the shell on both sides, again and again."""
    u = (t * .9 + (p.i % 3) / 3) % 1
    s = (.55 + .75 * u) * clamp((t - .2) / .3)
    return around((0, p.at.y, p.hub.z), scl(max(.001, s), 1, max(.001, s))) @ around(p.at, scl(1)) @ p.rest


def ripple(p, t):
    u = (t * .55 + p.i / 3) % 1
    s = (.25 + 1.0 * u) * clamp(t / .3) * (1.9 / (1.15, 1.5, 1.9)[p.i % 3])
    return around((0, 0, p.at.z), scl(max(.001, s), max(.001, s), 1 - .8 * u)) @ p.rest


def pulled(p, t):
    """From outside into the middle."""
    u = (p.turn * 5 + t * .5) % 1
    s = (1 - u) * clamp(t / .4) * min(1, u * 8)
    return Matrix.Translation(-p.at * u * .62) @ around(p.at, rot(0, math.degrees(t * 1.4 + p.turn * 9), 0) @ scl(max(.001, s))) @ p.rest


def corona(p, t):
    g = back((t - .5 - .3 * ((p.i * 7) % p.n) / p.n) / .3)
    k = 1 + .22 * math.sin(t * 6 + p.i * 2.4) + .14 * math.sin(t * 9.7 + p.i)
    r = 1.7
    m = p.rest @ Matrix.Translation((0, 0, r)) @ scl(1, 1, max(.001, g * k)) @ Matrix.Translation((0, 0, -r))
    return around(p.hub, rot(0, math.degrees(t * .16), 0)) @ m


def disc(delay=0., dur=.5):
    return lambda p, t: around(p.at, scl(back((t - delay) / dur))) @ p.rest


def halo_ray(p, t):
    r = 1.65
    g = back((t - .3 - .55 * p.turn) / .3) * (1 + .12 * math.sin(t * 3 + p.i * 2.1))
    m = p.rest @ Matrix.Translation((0, 0, r)) @ scl(1, 1, max(.001, g)) @ Matrix.Translation((0, 0, -r))
    return around(V((0, 0, p.rest.translation.z)), rot(0, math.degrees(t * .2), 0)) @ m


angle = lambda p: abs(math.degrees(math.atan2(p.at.z + .25, p.at.x)) - 90) / 90

WAYS_ = {
    "forgefire": {"fl": flicker(), "em": climb(2.3, .22, 2.2, -2.0, 2.9)},
    "stormsplit": {"bolt": strike(), "br": strike(), "sp": twinkle(6)},
    "frostkeys": {"sp": sprout(lambda p: .5 * angle(p), .3, .05), "flake": climb(-.42, .25, .25, -1.7, 2.4), "dot": climb(-.7, .3, 0, -1.9, 2.4)},
    "prismatica": {"beam": wheel(.3, .07, lambda p: .1 * (p.i // 2), .3), "t": drift(.18, .9, .3, .7)},
    "stonequake": {"shock": spread(lambda p: .12 * (p.i // 9), .4, .03), "bo": drift(.2, .35, .12, .5, .45, -2.0), "ln": climb(1.5, 0, 0, -2., 2.2)},
    "ringfall": {"orb": ring_up, "o": planet, "s": twinkle(2.4)},
    "goldenhour": {"sun": disc(0, .6), "band": disc(.3, .4), "note": climb(.7, .3, 0, -1.9, 2.3), "d": climb(.8, .3, 0, -1.9, 2.2)},
    "jadeserpent": {"sc": drift(.3, 1.1, -.25, .7)},
    "thornrose": {"petal": climb(.75, .2, 1.3, -2., 2.4, .8), "vn": spread(lambda p: .1 * p.i, .6), "th": spread(lambda p: .2 + .4 * p.turn, .3)},
    "halcyon": {"halo": disc(.1, .5), "ray": halo_ray, "feather": climb(-.6, .4, .8, -2.1, 2.3), "s": twinkle(2.2)},
    "sirencall": {"bar": voice, "arc": call, "rp": ripple, "bub": climb(1.1, .25, 0, -1.9, 2.4)},
    "eclipse": {"moon": disc(0, .5), "rim": disc(.25, .35), "co": corona, "sh": pulled},
}


def alive(item, root, f0, f1, born=None, speed=1., away=None, step=1):
    """Keys for every piece from f0 to f1. born: the frame it starts to grow; away: the frame it is gone again."""
    born = f0 if born is None else born
    kids = [o for o in root.children]
    count, seen = Counter(base(o) for o in kids), Counter()
    ways = WAYS_[item]
    arcs = [o for o in kids if base(o) == "arc"]
    for o in kids:
        k = base(o)
        p = Piece(o, seen[k], count[k])
        seen[k] += 1
        if k == "arc":
            p.hub = V((0, 0, arcs[0].location.z))
        if k in ways:
            bake(o, f0, f1, lambda f, p=p, fn=ways[k]: fn(p, (f - born) / FPS * speed), step)
    show(root, f0, away or f1, anew=True)


def build(item, w, h, statue, parent, name):
    """The aura as the asset script makes it, solid."""
    auras.STATUE = statue
    root = group(name)
    root.parent = parent
    with under(root):
        auras.build(item, w, h)
    solid_all(root)
    return root
