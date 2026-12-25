"""The six cases of ../boxes.py as things that move, and the part of the film both results share: how each one unlocks.

rig: `pos` stands on the floor, `tilt` leans around the point it stands on, `case` is the model.
"""
from kit import *
import auras
import boxes
from stage import AMBER, MARK, WINE
from timeline import DECIDE, DETAIL, HITS, LIGHTS, LOCK  # noqa: F401

# how far the origin of the model is above its feet, and how it stands
FEET = {"guitar": 1.95, "keyboard": .49, "drum": 1.72, "sax": 1.99, "violin": 1.85, "mic": 1.68}
YAW = {"guitar": 13, "keyboard": 0, "drum": 0, "sax": 12, "violin": 13, "mic": 16}


class Case:
    def __init__(s, key):
        s.key = key
        s.pos = group("CASE_pos", MARK)
        with under(s.pos):
            s.tilt = group("CASE_tilt")
            with under(s.tilt):
                s.model = group("CASE_model", (0, 0, FEET[key]), (0, 0, YAW[key]))
        with incoll("CASE"):
            if key == "drum":
                import cover
                s.cover = cover.Cover(s)
            else:
                s._load()
        if key == "drum":
            solid_all(s.lock)
            flat_fronts(s.lock)
        ready()
        bs = {n: MATS[n] for n in MATS if n.startswith("b_")}
        s.mat = bs
        bpy.context.view_layer.update()
        s.rest = s.model.matrix_world.copy()
        for n, c in (("b_leg", "#FF8A1F"), ("b_myt", "#FF2F86"), ("b_shell", "#FFFFFF"), ("b_br", "#FFB84A")):
            if n in bs:
                shine(bs[n], c)
        glow(bs["b_seam"], (0, .0))
        glow(bs["b_sil"], (0, .7))
        with incoll("LIGHTS"):  # they hang on the lock, and go away with it
            s.amber = lamp("LGT_LockL", "POINT", (-.5, -1.0, .1), AMBER, 0, None, .3, parent=s.lock)
            s.wine = lamp("LGT_LockR", "POINT", (.5, -1.0, .1), WINE, 0, None, .3, parent=s.lock)
        s.lit = {"sax": .42, "drum": .65, "keyboard": .8}.get(key, 1.)  # a pale case needs less of it

    def _load(s):
        """The open model with its lid shut, and the glowing seam of the shut one."""
        with under(s.model), finer():
            boxes.build(s.key, True)
        with under(group("SHUT")) as shut, finer():
            boxes.build(s.key, False)
        seam = named(shut, "seam")[0]
        for o in all_objs(shut):
            if o != seam and o != shut:
                bpy.data.objects.remove(o)
        seam.parent = s.model
        bpy.data.objects.remove(shut)
        s.seam = seam
        s.lid = next(o for o in s.model.children if base(o) == "lid" and o.type == "EMPTY")
        s.lid.rotation_euler = (0, 0, 0)
        locks = [o for o in all_objs(s.model) if base(o) == "lock" and o.type == "EMPTY"]
        for o in locks:  # the keyboard has a second one that cannot be seen
            if max((V(c.dimensions).length for c in o.children), default=0) < .01:
                for c in all_objs(o):
                    bpy.data.objects.remove(c)
        s.lock = next(o for o in all_objs(s.model) if base(o) == "lock" and o.type == "EMPTY")
        if s.key == "keyboard":  # it is smaller on the open model
            s.lock.scale = (1.36,) * 3
            s.lock.location.z = -.02
        solid_all(s.model)
        flat_fronts(s.model)
        # what never moves by itself becomes one piece
        still = {"back", "lin", "cavg", "foot", "bot", "rimb", "corb", "e", "corner", "cav", "hd", "hb", "shoulder"}
        rest = [o for o in all_objs(s.model) if o.type == "MESH" and not s._under(o, s.lid) and not s._under(o, s.lock)
                and (base(o) in still or (base(o) == "trim"))]
        fuse(rest, "SM_Case", s.model)
        s.sil = [o for o in all_objs(s.model) if o.type == "MESH" and not s._under(o, s.lid) and base(o) in ("sil", "sk", "sp", "sh", "shh", "shr")]
        if s.key == "keyboard":
            s.sil += [o for o in s.model.children if base(o) == "sb"]

    def _under(s, o, root):
        while o:
            if o == root:
                return True
            o = o.parent
        return False

    def parts(s, *names, root=None):
        return named(root or s.model, *names)

    def halves(s):
        n = {base(o): o for o in s.lock.children}
        return n["lkl"], n["lkr"], n["lk0"], [o for o in s.lock.children if base(o) == "key"]

    def at(s, p):
        """A point of the model in the world, where it stands at first."""
        return s.rest @ V(p)

    def now(s, p, f):
        """The same at a frame of the film."""
        bpy.context.scene.frame_set(int(f))
        return s.model.matrix_world @ V(p)

    def throw(s, obs, f, v, spin=(400, 200, 300), life=26, g=-15.):
        """Parts that come off and fly away. v: speed in the space of their parent."""
        for i, o in enumerate(obs):
            rest = o.matrix_basis.copy()
            m = middle(o)
            vv = V(v[i % len(v)] if hasattr(v[0], "__len__") else v)

            def fn(k, rest=rest, m=m, vv=vv, i=i):
                t = max(0, k - f) / FPS
                return Matrix.Translation(vv * t + V((0, 0, g * t * t / 2))) @ around(m, rot(*[a * t * (1 if i % 2 else -1) for a in spin])) @ rest
            bake(o, f, f + life, fn, scale=False)
            show([o], None, f + life)

    def pop(s, o, f, way, turn_=(0, 0, 0), over=6):
        """A latch springs open and stays."""
        l, r = V(o.location), [math.degrees(a) for a in o.rotation_euler]
        move(o, (f, l, "back.o"), (f + over, l + V(way)))
        turn(o, (f, r, "back.o"), (f + over, [a + b for a, b in zip(r, turn_)]))


# ---------------------------------------------------------------- the lock decides
def roulette(S, C, f0=LOCK, f1=DECIDE):
    """Light runs from one half to the other and back, faster and faster. Together they are always equally bright, so
    the picture does not flash."""
    l, m = C.mat["b_leg"], C.mat["b_myt"]
    fr = list(range(f0, f1 + 1))
    a, ph = [], 0.
    for f in fr:
        u = (f - f0) / (f1 - f0)
        ph += (1.1 + 3.1 * u * u) / FPS
        a.append(.5 + .5 * math.cos(TAU * ph))
    up = [smooth((f - f0) / 6) for f in fr]
    for mt, w in ((l, a), (m, [1 - x for x in a])):
        samples(mt.node_tree, mt.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].path_from_id("default_value"), fr, [1.05 * x * x * u for x, u in zip(w, up)])
    for lt, w in ((C.amber, a), (C.wine, [1 - x for x in a])):
        samples(lt.data, "energy", fr, [17 * C.lit * x * u for x, u in zip(w, up)])
    glow(C.mat["b_sil"], (f0, .7, "quad.i"), (f1, 2.2))
    glow(C.mat["b_seam"], (f0, .9, "quad.i"), (f1, 2))
    for i in range(1, 9):  # it trembles
        f = f0 + int(30 * (i / 9) ** .7)
        hit(f, .012 + .008 * i)


# ---------------------------------------------------------------- six ways to unlock
def guitar(S, C):
    """Falls out of the dark like something heavy. Four latches, the belt, three stars."""
    t = HITS["guitar"]
    f = t["land"]
    move(C.pos, (0, MARK + V((0, 0, 15)), "const"), (f - 17, MARK + V((0, 0, 13)), "quad.i"), (f, MARK, "quad.o"), (f + 5, MARK + V((0, 0, .42)), "quad.i"), (f + 10, MARK, "quad.o"), (f + 13, MARK + V((0, 0, .08)), "quad.i"), (f + 16, MARK))
    turn(C.tilt, (0, (0, 7, -30), "lin"), (f, (0, 3, 0), "quad.o"), (f + 5, (0, -5, 0), "quad.io"), (f + 12, (0, 2.5, 0), "quad.io"), (f + 20, (0, 0, 0)))
    hit(f, .55, .9, .02)
    hit(f + 10, .16)
    S.wave(f, 7)
    dust = smoke("fx_dust", "#C9B49A", .30)
    puffs(f, MARK, dust, 18, 4.2, .9, (.7, 1.5), ring_=.8, flat=True)
    shock(f, MARK + V((0, 0, .05)), light("fx_land", "#FFD9A0", 2., shape="ring"), 7.5, 18)
    brass = M("fx_brass", "#FFC978", e=1.)
    bright([brass], 2.4)
    for i, o in enumerate(sorted(C.parts("latch"), key=lambda o: o.location.z)):
        k = t["latch"][i]
        pair = [o] + [q for q in C.parts("latch2") if abs(q.location.z - o.location.z) < .05]
        for q in pair:
            C.pop(q, k, (.2, .12, 0), (0, 0, -95))
        p = C.at(o.location + V((.1, -.1, 0)))
        sparks(k, p, brass, 16, (1, -.7, .3), 55, (3, 8), (8, 18), seed=i)
        hit(k, .05)
    f = t["belt"]
    C.throw(C.parts("belt"), f, (9, -5, 1), (0, 260, -160), 20)
    C.throw(C.parts("buckle", "bk2"), f, (-1.4, -11, 3.4), (700, 200, 60), 18)
    sparks(f, C.at((0, -.5, -.16)), brass, 34, (0, -1, .3), 80, (4, 11), (10, 22), seed=9)
    hit(f, .10, .25)
    for i, o in enumerate(sorted(C.parts("s"), key=lambda o: o.location.x)):
        st = M(f"fx_star{i}", "#FFC24A", e=1.)
        o.data = o.data.copy()
        o.data.materials.clear()
        o.data.materials.append(st)
        glow(st, (0, .16, "const"), (t["stars"][i], 5, "expo.o"), (t["stars"][i] + 10, 1.3))
        q = o.scale.x
        size(o, (t["stars"][i] - 1, q, "lin"), (t["stars"][i], q * 1.9, "back.o"), (t["stars"][i] + 9, q))
    glow(C.mat["b_seam"], (60, 0, "sine.i"), (112, .9))
    m = lambda dx, dy, dz: MARK + V((dx, dy, dz))
    S.key_on = 2100
    shot("CAM_01", 0, 60, lambda u, k: (m(-3.6 + .5 * u, -11.6 + .9 * smooth(u), .35 + .25 * u), m(0, 0, 3.0 - .45 * smooth(u * 1.6)), 30))
    a, b = C.at((1.2, -.1, .5)), C.at((0, -.4, .3))
    shot("CAM_02", 60, 91, lambda u, k: (a + V((2.5 - .3 * u, -3.3, -1.5 + 2.4 * u)), a + V((-.15, 0, -1.5 + 2.7 * u)), 48), stop=1.6)
    shot("CAM_03", 91, 120, lambda u, k: (b + V((-1.5 + .5 * u, -5.6 + .5 * u, .2 + .9 * u)), b + V((0, 0, -.35 + .8 * smooth(u))), 40))
    lock_view(C)


def lock_view(C, away=3.1, side=.75, up=.25, lens=50):
    """Where the camera is while the lock makes up its mind (prizes.Prize.cam_lock)."""
    bpy.context.scene.frame_set(LOCK + 10)
    m = C.lock.matrix_world
    C.lock_at, C.lock_way, C.lock_cam = m.translation.copy(), (m.to_3x3() @ V((0, -1, 0))).normalized(), (away, side, up, lens)


def own(o, color):
    """A copy of its material that only this object has, so that it can light up alone."""
    o.data = o.data.copy()
    mt = shine(o.data.materials[0].copy(), color)
    o.data.materials[0] = mt
    return mt


def keyboard(S, C):
    """Comes down turning and leans over, so that we see the keys on its lid. Nobody is there, but they are played."""
    t = HITS["keyboard"]
    up = MARK + V((0, 0, 1.9))
    move(C.pos, (0, MARK + V((0, 0, 12)), "lin"), (6, MARK + V((0, 0, 10.5)), "cubic.o"), (54, up, "sine.io"), (80, up + V((0, 0, .14)), "sine.io"), (103, up, "back.io"), (121, MARK + V((0, 0, 1.2)), "sine.io"), (165, MARK + V((0, 0, 1.35))))
    turn(C.pos, (0, (0, 0, -330), "cubic.o"), (56, (0, 0, 0)))
    turn(C.tilt, (0, (0, 0, 0), "lin"), (12, (6, 14, 0), "sine.io"), (54, (56, 0, 0), "sine.io"), (103, (58, 0, 0), "back.io"), (121, (-7, 0, 0), "sine.io"), (165, (-4, 0, 0)))
    mint = M("fx_mint", "#8FFFF0", e=1.)
    bright([mint], 2)
    halo = light("fx_note", "#4FF0DE", 1.6, shape="ring")
    whites, blacks = (sorted(C.parts(n), key=lambda o: o.location.x) for n in ("rk", "rb"))
    lid = C.now((0, 0, .47), 75)
    n = (C.now((0, 0, 1.47), 75) - lid).normalized()
    tilt = [math.degrees(a) for a in n.to_track_quat("Z", "Y").to_euler()]
    mats = {o: own(o, "#6FFFEA") for o in whites + blacks}
    chord = t["chord"]
    for k, obs in zip(t["keys"], [[w] for w in whites] + [blacks]):
        for o in obs:
            z = o.location.z
            keys(o, "location", [(k - 1, z, "quad.o"), (k + 1, z - .05, "sine.io"), (k + 7, z)], 2)
            glow(mats[o], (k - 1, 0, "lin"), (k, 2.6, "expo.o"), (k + 13, .12, "lin"))
        p = C.now(obs[0].location + V((0, 0, .06)), k)
        shock(k, p, halo, 1.3, 13, tilt, .9)
        sparks(k, p, mint, 7, n, 50, (2, 6), (10, 20), (.012, .026), g=-3, seed=k)
        hit(k, .02)
    for o in whites + blacks:
        z = o.location.z
        keys(o, "location", [(chord - 1, z, "quad.o"), (chord + 1, z - .05, "lin"), (chord + 9, z - .05, "sine.io"), (chord + 16, z)], 2)
        glow(mats[o], (chord - 1, .1, "lin"), (chord, 3.4, "expo.o"), (chord + 20, .5))
    shock(chord, lid, halo, 5.2, 16, tilt)
    sparks(chord, lid, mint, 46, n, 80, (4, 11), (12, 26), (.015, .035), seed=4)
    hit(chord, .16, .4, .01)
    S.wave(chord, 4)
    straps, buckles = (sorted(C.parts(m, root=C.lid), key=lambda o: o.location.x) for m in ("strap", "sb"))
    for i, k in enumerate(t["straps"]):
        q = (-1, 1)[i]
        C.throw([straps[i]], k, (q * 4.5, -1, 6), (120, 200, 160), 22)
        C.throw([buckles[i]], k, (q * 3, -6, 5), (600, 300, 200), 20)
        sparks(k, C.now((q * 1.45, -.8, .3), k), M("fx_brass", "#FFC978", e=1.), 18, (q, -1, .5), 60, (3, 8), (8, 18), seed=k)
        hit(k, .06)
    glow(C.mat["b_seam"], (60, 0, "sine.i"), (LOCK, .9))
    m = lambda x, y, z: MARK + V((x, y, z))
    side = V((1, 0, 0))
    shot("CAM_01", 0, 60, lambda u, k: (m(3.6 - .8 * u, -10.8 + .6 * u, .5 + 1.3 * smooth(u)), m(0, 0, mix(5.6, 2.35, smooth(k / 50))), 32, mix(-6, 0, u)))
    shot("CAM_02", 60, 97, lambda u, k: (lid + n * (3.9 - .5 * u) + side * mix(-1.9, 1.5, smooth(u)) + V((0, 0, -.5)), lid + side * mix(-.62, .6, smooth(u)), 44, mix(-7, 6, u)), stop=2)
    shot("CAM_03", 97, 120, lambda u, k: (lid + V((1.6, -7.4 - 1.2 * u, 1.3 - 1.1 * u)), lid + V((0, .4, -.1 - .5 * u)), 34, mix(4, -2, u)))
    lock_view(C, 2.5, .8, .35, 50)


def drum(S, C):
    """Somebody is under the cloth and wants to get out. Three blows, then a roll, until the rope gives way."""
    C.cover.play(S, C)


def sax(S, C):
    """Hops in from the side, in swing. Dances on the spot; with every latch some notes escape."""
    t = HITS["sax"]
    spots = [V((10.5, .3, -.5)), V((6.4, .1, -.5)), V((2.9, 0, 0)), V((0, 0, 0))]
    times = [0, *t["hops"]]
    for i in range(3):
        a, b, k0, k1 = spots[i], spots[i + 1], times[i], times[i + 1]
        keys(C.pos, "location", [(k0, (MARK + a).x, "lin"), (k1, (MARK + b).x)], 0)
        keys(C.pos, "location", [(k0, (MARK + a).z, "quad.o"), ((k0 + k1) / 2, MARK.z + max(a.z, b.z) + 1.5 - .2 * i, "quad.i"), (k1, (MARK + b).z)], 2)
        hit(k1, .12)
        puffs(k1, MARK + b, smoke("fx_dust", "#C9B49A", .3), 9, 2.0, .5, (.35, .8), (18, 28), .8, True, seed=i)
        S.wave(k1, 2.5, 2)
    keys(C.pos, "location", [(0, MARK.y, "const")], 1)
    fr, beat = list(range(0, 200)), 15

    def sway(f):
        """How far it leans: into the hops, then to the beat, and still again for the lock."""
        if f <= 45:
            return 13 * math.sin(math.pi * ((f % 15) / 15)) * (-1 if f // 15 % 2 else 1) - 4 * (1 - f / 45)
        calm = 1 - smooth((f - 106) / 12)
        return 8.5 * math.sin(math.pi * (f - 45) / beat) * calm

    def squash(f):
        d = min((f - k for k in t["hops"] if f >= k), default=99)
        return 1 - .10 * math.exp(-d / 2.5) * math.cos(d * .9) + (.03 * abs(math.sin(math.pi * (f - 45) / beat)) * (1 - smooth((f - 106) / 12)) if f > 45 else .03)
    bake(C.tilt, 0, 199, lambda f: rot(0, sway(f), 4 * math.sin(math.pi * (f - 45) / 30) * (1 - smooth((f - 106) / 12)) if f > 45 else 0) @ scl(1 / math.sqrt(squash(f)), 1 / math.sqrt(squash(f)), squash(f)))
    for i, o in enumerate(sorted(C.parts("arc"), key=lambda o: o.dimensions.x)):
        mt = own(o, "#FFE9A0")
        glow(mt, (0, 0, "const"))
        for b in range(4):
            k = 60 + b * beat + 3 * i
            glow(mt, *pulse(k, 1.5, 10))
        glow(mt, (LOCK + 4 * i, 0, "sine.io"), (DECIDE, .8))
    brass = M("fx_brass", "#FFC978", e=1.)
    bright([brass], 2.4)
    pairs = sorted(C.parts("latch"), key=lambda o: o.location.z)
    for i, (k, o) in enumerate(zip(t["latch"], pairs)):
        near = min(C.parts("latch2"), key=lambda q: (q.location - o.location).length)
        out = V((o.location.x - .1, 0, o.location.z + .1)).normalized()
        for q in (o, near):
            C.pop(q, k, out * .2 + V((0, .1, 0)), (0, 0, -95))
        p = C.now(o.location, k)
        sparks(k, p, brass, 12, (1, -.6, .4), 50, (2, 6), (8, 16), seed=i)
        notes(k, p, out + V((0, -.5, .4)), 5, seed=i)
        hit(k, .05)
    k = t["tape"]
    C.throw(C.parts("tape", "s"), k, (-3.5, -7, 3.2), (300, 120, 420), 20)
    hit(k, .04)
    glow(C.mat["b_seam"], (60, 0, "sine.i"), (LOCK, .9))
    m = lambda x, y, z: MARK + V((x, y, z))
    shot("CAM_01", 0, 60, lambda u, k: (m(-3.0 + 1.2 * u, -11.0, .5 + .3 * u), m(mix(3.6, 0, smooth(k / 46)), 0, 2.5 - .3 * u), 30, mix(3, 0, u)))
    shot("CAM_02", 60, 91, lambda u, k: (m(.9 - .7 * u, -6.6 + .4 * u, .9 + .2 * u), m(.2, 0, 1.75 + .25 * u), 38, 5 * math.sin(math.pi * (k - 45) / beat)), stop=2.4)
    shot("CAM_03", 91, 120, lambda u, k: (m(3.9 - .5 * u, -5.4, 2.0 + .7 * u), m(.45, 0, 2.7), 42, -4 * math.sin(math.pi * (k - 45) / beat)), stop=2)
    lock_view(C)


def notes(f, at_, way, n=6, mat=None, seed=0, size_=(.22, .42), life=(26, 44), speed=(1.6, 3.4)):
    """Notes that slip out and rise."""
    rnd = random.Random(seed + 50)
    mt = mat or M("fx_gold", "#FFE08A", e=1.)
    for i in range(n):
        root = group("NOTE")
        with under(root):
            auras.note((0, 0, 0), 1, mt, (0, 0, 0), i % 3 == 0)
        solid_all(root)
        L, v, q = rnd.randint(*life), ray_dir(rnd, way, 32) * rnd.uniform(*speed), rnd.uniform(*size_)
        a, w = rnd.uniform(-20, 20), rnd.uniform(0, 6)

        def fn(k, v=v, q=q, a=a, w=w, L=L):
            u = (k - f) / L
            t = (k - f) / FPS
            p = V(at_) + v * (1 - math.exp(-t * 1.8)) / 1.2 + V((.16 * math.sin(t * 5 + w), 0, .75 * t * t + .3 * t))
            s = q * min(1, u * 7) * (1 - smooth((u - .7) / .3))
            return Matrix.Translation(p) @ rot(0, a + 14 * math.sin(t * 5 + w), 0) @ scl(max(.001, s))
        bake(root, f, f + L, fn)
        show(root, f, f + L)


def violin(S, C):
    """Comes down a shaft of light, slowly, turning once. The straps slip off, the star turns like a key."""
    t = HITS["violin"]
    f = t["land"]
    move(C.pos, (0, MARK + V((0, 0, 9.5)), "sine.o"), (f, MARK, "sine.io"))
    turn(C.pos, (0, (0, 0, -380), "sine.o"), (f + 4, (0, 0, 0)))
    turn(C.tilt, (0, (0, 5, 0), "sine.io"), (26, (0, -4, 0), "sine.io"), (f, (0, 0, 0)))
    puffs(f, MARK, smoke("fx_veil", "#F1E3D2", .24), 12, 2.6, .3, (.5, 1.1), (34, 50), .7, True, ring_=.6)
    shock(f, MARK + V((0, 0, .05)), light("fx_soft", "#FFE6B8", 1.2, shape="ring"), 5.5, 26)
    motes = M("fx_mote", "#FFE9BC", e=1.)
    rnd = random.Random(3)
    for i, o in enumerate(spawn("mote", _dot(), motes, 46)):
        a, r, z, q = rnd.uniform(0, TAU), rnd.uniform(.8, 3.2), rnd.uniform(.2, 7.5), rnd.uniform(.012, .034)
        bake(o, 0, LOCK + 60, lambda k, a=a, r=r, z=z, q=q: Matrix.Translation(MARK + V((math.cos(a + k * .006) * r, math.sin(a + k * .006) * r, z - k * .012 + .15 * math.sin(k * .05 + a)))) @ scl(q * (.6 + .4 * math.sin(k * .16 + a * 5))), 4)
    straps = sorted(C.parts("strap"), key=lambda o: middle(o).x)
    for i, k in enumerate(t["straps"]):
        q = (-1, 1)[i]
        C.throw([straps[i]], k, (q * 1.1, -1.7, .5), (30, q * 60, 20), 26, g=-6)
        hit(k, .02)
    key = C.parts("s", "shield")
    for o in key:
        p, r = V(o.location), [math.degrees(a) for a in o.rotation_euler]
        turn(o, (t["straps"][1] + 2, r, "back.io"), (t["latch"][0] - 1, (r[0], r[1] + 180, r[2])))
    st = own(C.parts("s")[0], "#FFD98A")
    glow(st, (0, 0, "const"), (t["straps"][1], 0, "sine.i"), (t["latch"][0], 2.2, "sine.io"), (t["latch"][0] + 20, .9))
    pairs = sorted(C.parts("latch"), key=lambda o: o.location.z)
    for i, (k, o) in enumerate(zip(t["latch"], pairs)):
        near = min(C.parts("latch2"), key=lambda q: (q.location - o.location).length)
        for q in (o, near):
            C.pop(q, k, (.2, .12, 0), (0, 0, -95), 9)
        sparks(k, C.at(o.location + V((.1, -.1, 0))), motes, 14, (1, -.5, .6), 60, (1, 3.4), (18, 34), (.012, .025), g=-1.5, seed=i)
        hit(k, .02)
    glow(C.mat["b_seam"], (60, 0, "sine.i"), (t["latch"][0], .25, "sine.i"), (LOCK, 1.2))
    m = lambda x, y, z: MARK + V((x, y, z))
    z = lambda k: 9.5 * (1 - math.sin(math.pi / 2 * min(1, k / f)))
    shot("CAM_01", 0, 60, lambda u, k: (m(-2.2 + 1.4 * u, -10.6 + 1.4 * u, .4 + 1.6 * smooth(u)), m(0, 0, 2.1 + z(k) * .8), 33, mix(5, 0, u)))
    shot("CAM_02", 60, 86, lambda u, k: (m(-2.6 + 2.2 * u, -4.9 + .2 * u, 2.5 + .3 * u), m(.0, 0, 2.75), 44, mix(4, -2, u)), stop=1.8)
    shot("CAM_03", 86, 120, lambda u, k: (m(3.4 - .4 * u, -4.0, .9 + 1.9 * smooth(u)), m(.7 - .2 * u, 0, .95 + 1.9 * smooth(u)), 44, mix(-3, 3, u)), stop=1.8)
    lock_view(C)


def _dot():
    from kit import _mesh
    return _mesh("dot", lambda: ico("x", (0, 0, 0), 1., None, sub=3))


def mic(S, C):
    """A road case. Rolls in, jumps on the riser, slides round and stands on two wheels for a moment. Somebody taps the
    microphone inside, and the lid cannot hold it."""
    t = HITS["mic"]
    x = lambda k: (-14 + 9.8 * k / 20) if k < 20 else (-4.2 + 3.0 * (k - 20) / 10 if k < 30 else -1.2 * (1 - (1 - (1 - (k - 30) / 8) ** 2)) if k < 38 else 0.)

    def place(k):
        z = -.5 if k < 20 else (-.5 + (.5 * (k - 20) / 10) + 1.5 * (1 - (2 * (k - 20) / 10 - 1) ** 2) if k < 30 else 0)
        yaw = 76 if k < 28 else 76 * (1 - smooth((k - 28) / 13)) - 9 * math.sin(math.pi * clamp((k - 28) / 20)) * (1 if k > 34 else 0)
        return Matrix.Translation(MARK + V((x(k), 0, z))) @ rot(0, 0, yaw)
    bake(C.pos, 0, 60, place)
    b, k2 = t["brake"], t["back"]
    turn(C.tilt, (0, (0, 0, 0), "lin"), (20, (0, 0, 0), "sine.io"), (24, (0, -16, 0), "sine.io"), (30, (0, 5, 0), "sine.io"), (34, (0, 4, 0), "sine.o"), (b + 6, (0, 17, 0), "sine.i"), (k2, (0, 0, 0), "quad.o"), (k2 + 3, (0, 2.5, 0), "quad.i"), (k2 + 6, (0, 0, 0)))
    for o in C.parts("wheel"):
        fr = list(range(0, 61))
        samples(o, "rotation_euler", fr, [-(x(k) + 14) / .16 for k in fr], 0)
    show(C.parts("silmic", "sh", "shh", "shr"), 9999)  # taller than the case: Prize.inside() lets it come up when the lid is open
    dust, brass = smoke("fx_dust", "#C9B49A", .3), M("fx_brass", "#FFC978", e=1.)
    bright([brass], 2.4)
    hit(20, .10)
    hit(30, .2)
    hit(k2, .34, .4, .012)
    puffs(30, MARK + V((-1.2, 0, 0)), dust, 8, 2.0, .5, (.35, .8), (18, 28), .8, True)
    puffs(k2, MARK, dust, 14, 3.4, .6, (.5, 1.1), (24, 38), 1, True, ring_=.8)
    S.wave(k2, 5)
    for k in range(31, 40, 2):  # the wheels scrape
        sparks(k, MARK + V((x(k) + .8, -.6, .05)), brass, 9, (1, -.4, .35), 30, (4, 9), (8, 16), seed=k)
    bars = sorted(C.parts("bar"), key=lambda o: o.location.x)
    mats = [own(o, "#7CFFE4") for o in bars]
    fr = list(range(56, 200))
    for i, (o, mt) in enumerate(zip(bars, mats)):
        def level_(k):
            tap = sum(1.6 * math.exp(-(k - q) / 3.2) for q in t["taps"] if k >= q)
            sing = smooth((k - 80) / 8) * (1 - .55 * smooth((k - LOCK) / 10)) * (.35 + .9 * abs(math.sin(k * .37 + i * .8) * math.sin(k * .19 + i * 1.7)))
            return .25 + (tap * (1 - abs(i - 6) / 9) + sing)
        samples(o, "scale", fr, [min(2.3, .3 + 1.2 * level_(k)) for k in fr], 2)
        samples(mt.node_tree, mt.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].path_from_id("default_value"), fr, [clamp(1.5 * (level_(k) - .25), 0, 2) for k in fr])
    for k in t["taps"]:
        hit(k, .09)
        shock(k, C.at((0, -.95, -.92)), light("fx_tap", "#7CFFE4", 1.2, shape="ring"), 1.9, 13, (90, 0, YAW["mic"]), .7)
    low = sorted(C.parts("lt", root=C.model), key=lambda o: o.location.x)
    low = [o for o in low if not C._under(o, C.lid)]
    for i, (k, knob) in enumerate(zip(t["latch"], sorted(C.parts("lk"), key=lambda o: o.location.x))):
        turn(knob, (k - 5, (0, 0, 0), "back.io"), (k, (0, 180, 0)))
        C.throw([low[i]], k, ((-1.5, 1.5)[i], -7, 2.6), (500, 200, 120), 18)
        C.throw([knob], k, ((-2.5, 2.5)[i], -8, 3.4), (300, 600, 120), 18)
        sparks(k, C.at((low[i].location.x, -1.0, .25)), brass, 18, (0, -1, .4), 60, (3, 8), (8, 18), seed=k)
        hit(k, .07)
    seq, seam = [(t["latch"][1] + 2, (0, 0, 0), "lin")], [(60, 0, "lin"), (t["rattle"][0] - 1, .5, "lin")]
    with incoll("LIGHTS"):
        leak = lamp("LGT_Leak", "POINT", (0, -1.15, .55), "#FFE3B0", 0, None, .3, parent=C.model)
    for i, k in enumerate(t["rattle"]):
        a = -(4 + 1.6 * i)
        seq += [(k - 1, (0, 0, 0), "quad.o"), (k + 1, (a, 0, 0), "quad.i"), (k + 3 if i > 1 else k + 4, (0, 0, 0), "lin")]
        seam += [(k, 3.5, "expo.o"), (k + 4, .8, "lin")]
        power(leak, *pulse(k, 160, 5))
        hit(k, .08 + .03 * i)
    turn(C.lid, *seq)
    glow(C.mat["b_seam"], *seam)
    m = lambda px, py, pz: MARK + V((px, py, pz))
    shot("CAM_01", 0, 60, lambda u, k: (m(4.4 - 1.6 * u, -10.0 + .6 * u, .25 + .7 * u), m(mix(-6.5, 0, smooth((k + 6) / 36)), 0, 1.55), 29, mix(-5, 0, smooth(u * 1.5))))
    p = C.at((0, -.95, -.72))
    shot("CAM_02", 60, 86, lambda u, k: (p + V((1.5 - 2.3 * u, -3.1 + .3 * u, .25 + .15 * u)), p + V((0, 0, .1)), 46, mix(5, -3, u)), stop=1.8)
    q = C.at((.2, -.9, .4))
    shot("CAM_03", 86, 120, lambda u, k: (q + V((-2.6 + .8 * u, -4.3 - .3 * u, .7)), q, 38, mix(-6, 3, u)), stop=2.2)
    lock_view(C, 3.0)


SHARED = {"guitar": guitar, "keyboard": keyboard, "drum": drum, "sax": sax, "violin": violin, "mic": mic}


def shared(S, C):
    """Everything up to DECIDE, with the light that belongs to it."""
    k = LIGHTS
    power(S.top, (0, 0, "const"), (k, 7500, "expo.o"), (k + 10, 4600, "lin"), (LOCK, 3600))
    pale = .66 if C.key == "keyboard" else 1  # white keys, and it floats closer to the lamp
    power(S.key, (0, 0, "const"), (k, 2200, "sine.io"), (DETAIL - 14, 8800 * pale), (LOCK, 8000 * pale))
    for lt in (S.left, S.right):
        power(lt, (0, 0, "const"), (k + 6, 400, "sine.io"), (k + 24, 4600, "sine.io"), (LOCK, 3800))
    for lt in S.wash:
        power(lt, (0, 0, "const"), (k + 6, 20, "sine.io"), (k + 26, 330, "sine.io"), (LOCK, 210))
    power(S.front, (0, 0), (DETAIL - 14, 620), (LOCK, 560))
    S.spots((0, 4), (0, 0, "const"), (k + 14, .5, "sine.io"), (LOCK, .35))
    S.spots((1, 3), (0, 0, "const"), (k + 20, .4, "sine.io"), (LOCK, .3))
    for i, x in enumerate((-7, -4.6, 0, 4.6, 7)):
        S.aim(i, (0, (x, -1.2, 1.1), "sine.io"), (DETAIL, (x * .7, -1.6, 1.1), "sine.io"), (LOCK + 20, (x * .5, -1.4, 1.1)))
    S.colours(0, AMBER, "#FFD9A8", "#FFF0D8", "#FFB3CF", WINE)
    SHARED[C.key](S, C)
    roulette(S, C)
