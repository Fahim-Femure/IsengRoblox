"""The drums under their cloth. The cloth is the simulated one of ../boxes.py; here it is beaten from the inside, and later
it flies off (a second simulation, kept as shape keys, so the .blend needs no cache)."""
import tempfile

from kit import *
import boxes
from stage import MARK
from timeline import DECIDE, DETAIL, HITS, LOCK

KICK, TOMS = V((0, -.62, -.55)), (V((-.55, 0, 1.1)), V((.55, 0, 1.15)))
CACHE = os.path.join(tempfile.gettempdir(), "encore_openings_cloth_1")  # a simulation takes half a minute; delete to redo
# the push from below, the wind at first and later, and how wild it is
BLAST, FLOAT = (13000, 4600, 700, 420), (300, 700, 2400, 420)


def kept(name, make):
    """The result of a simulation, from the last time if there is one."""
    path = os.path.join(CACHE, name + ".npy")
    if not os.path.exists(path):
        os.makedirs(CACHE, exist_ok=True)
        a = np.asarray(make(), np.float32)
        np.save(path + f".{os.getpid()}.npy", a)
        os.replace(path + f".{os.getpid()}.npy", path)
    return np.load(path).astype(float)


def settled(run):
    """boxes.cloth, which only simulates if it has to."""
    def cloth(mat, trim, x0, x1, y0, y1, z, n=(96, 84), pins=(), frames=60, tassel=None):
        found = []

        def sim():
            q, cs = run(mat, trim, x0, x1, y0, y1, z, n, pins, frames)
            found.append((q, cs))
            return [tuple(v.co) for v in q.data.vertices]
        co = [V(p) for p in kept("settled", sim)]
        if found:
            return found[0]
        nx, ny, w = *n, n[0] + 1
        me = bpy.data.meshes.new("cloth")
        me.from_pydata(co, [], [(j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i) for j in range(ny) for i in range(nx)])
        q = lib.finish(me, "cloth", mat, smooth=80)  # from here on as in boxes.cloth
        sd = q.modifiers.new("sub", "SUBSURF")
        sd.levels = sd.render_levels = 1
        q.modifiers.new("sol", "SOLIDIFY").thickness = .035
        border = [co[i] for i in range(0, nx + 1, 2)] + [co[nx + w * j] for j in range(2, ny + 1, 2)] + [co[ny * w + i] for i in range(nx - 2, -1, -2)] + [co[w * j] for j in range(ny - 2, 0, -2)]
        tube("hem", border, .05, trim, 7, closed=True, curve=False)
        return q, [co[0], co[nx], co[ny * w], co[ny * w + nx]]
    return cloth


class Cover:
    def __init__(s, C):
        """Builds everything around the world origin, where the simulation lives, and then hangs it under the model."""
        keep, STATE["parent"] = STATE["parent"], None
        had = set(bpy.data.objects)
        g = bpy.context.scene.gravity.copy()
        old = STATE["coll"]
        run, lock = boxes.cloth, boxes.lock

        def fine_lock(*a, **k):  # only this and the tassels: what the cloth falls on has to stay as it was
            with finer():
                return lock(*a, **k)
        boxes.cloth, boxes.lock = settled(run), fine_lock
        with finer("lathe"):
            boxes.b_drum(False)
        boxes.cloth, boxes.lock = run, lock
        bpy.context.scene.gravity = g
        new = [o for o in bpy.data.objects if o not in had]
        kit0 = set(bpy.data.objects)
        s.kit = boxes.simple_kit(MATS["b_sil"], M("b_gold", "#F2B53A", e=1., boost=2))
        extra = [o for o in bpy.data.objects if o not in kit0]
        STATE["parent"] = keep
        for o in new + extra:
            if not o.parent:
                o.parent = C.model
            if old not in o.users_collection:
                for c in list(o.users_collection):
                    c.objects.unlink(o)
                old.objects.link(o)
        n = {}
        for o in new:
            n.setdefault(base(o), []).append(o)
        s.cloth, s.hem, s.rope, s.tails, s.tassels = n["cloth"][0], n["hem"][0], n["rope"][0], n["tail"], n["tas"]
        C.lock = next(o for o in new if base(o) == "lock" and o.type == "EMPTY")
        C.lid, C.seam = None, n["daisr"][0]
        C.sil = extra
        # the cymbals are wider than what held the cloth up in the simulation: they stay away until it is gone
        s.high = [o for o in extra if o.type == "MESH" and (o.location.z > 1.2 or base(o) == "post")]
        solid(s.hem, s.rope, *s.tails, *s.tassels, *n["dais"], *n["daisr"], *[o for o in extra if o.type == "MESH"], *[o for o in C.lock.children])
        for m in list(s.cloth.modifiers):  # subdivision and thickness stay alive, over the shape keys
            m.show_viewport = True
        s._modes()

    # -------------------------------------------------- the blows
    def _modes(s):
        """Three ways to bulge: the kick at the front, the toms at the top, and a shiver through all of it. None of them
        moves the cloth where the rope holds it."""
        o = s.cloth
        o.shape_key_add(name="rest")
        me = o.data
        co = np.empty(3 * len(me.vertices))
        me.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3)
        no = np.empty(3 * len(me.vertices))
        me.vertices.foreach_get("normal", no)
        no = no.reshape(-1, 3)
        out = co - np.array([0, .1, -.4])
        no *= np.sign((no * out).sum(1))[:, None]
        tied = 1 - np.exp(-((co[:, 2] + .32) / .16) ** 2)
        hang = np.clip((co[:, 2] + 1.5) / .3, 0, 1)
        far = lambda c, r: np.exp(-(((co - np.array(c)) ** 2).sum(1)) / r ** 2)
        rad_ = np.sqrt(((co - np.array(KICK)) ** 2).sum(1))
        modes = {
            "kick": no * (far(KICK + V((0, -.8, .1)), 1.15) * .42)[:, None],
            "toms": no * ((far(TOMS[0] + V((0, 0, .3)), .62) + far(TOMS[1] + V((0, 0, .3)), .62)) * .36)[:, None],
            "shiver": no * (.055 * np.sin(rad_ * 7.5))[:, None],
            "shiver2": no * (.055 * np.cos(rad_ * 7.5))[:, None],
        }
        for name, d in modes.items():
            k = o.shape_key_add(name=name)
            k.data.foreach_set("co", (co + d * tied[:, None] * hang[:, None]).ravel())

    def _beat(s, seq, f1):
        """seq: (frame, how hard, 'kick' or 'toms')."""
        sk = s.cloth.data.shape_keys
        s.seq, s.until = seq, f1
        if sk.animation_data and sk.animation_data.action:  # said again, with more blows
            for fc in list(sk.animation_data.action.fcurves):
                sk.animation_data.action.fcurves.remove(fc)
        fr = list(range(0, f1))
        for mode in ("kick", "toms"):
            samples(sk, f'key_blocks["{mode}"].value', fr, [sum(a * math.exp(-(f - k) / 4.2) * math.cos((f - k) * .85) for k, a, m in seq if m == mode and f >= k) for f in fr])
        for mode, ph in (("shiver", 0), ("shiver2", math.pi / 2)):
            samples(sk, f'key_blocks["{mode}"].value', fr, [sum(a * math.exp(-(f - k) / 7) * math.cos((f - k) * 1.1 + ph) for k, a, m in seq if f >= k) for f in fr])
        for b in sk.key_blocks:
            b.slider_min, b.slider_max = -2, 3

    def _ride(s, C, f1):
        """Lock and tassels lie on the cloth: where it bulges they are pushed out from below, or it would swallow them."""
        t = HITS["drum"]
        out = lambda f: max(0, .42 * sum(a * math.exp(-(f - k) / 4.2) * math.cos((f - k) * .85) for k, a, m in s.seq if m == "kick" and f >= k)) + .05 * sum(a * math.exp(-(f - k) / 7) for k, a, m in s.seq if f >= k)
        lean = lambda f: math.degrees(math.atan2(out(f), .40))
        swing = lambda f, w: sum(a * math.exp(-(f - k) / 9) * math.sin((f - k) * w) for k, a, m in s.seq if f >= k)
        r0 = s.lock_rest
        bake(C.lock, 0, f1, lambda f: r0 @ Matrix.Translation((0, -.06 - .2 * out(f), 0)) @ around((0, .1, .3), rot(-lean(f) - 3 * swing(f, .8), 0, 3 * swing(f, .5))), scale=False)
        for i, (o, r) in enumerate(s.hang.items()):
            bake(o, 0, min(f1, t["rope"] - 1), lambda f, r=r, i=i: Matrix.Translation((0, -.05 - .15 * out(f), 0)) @ around((0, -1.9, -.05), rot(-.8 * lean(f) - 9 * swing(f, .62 + .05 * i), 9 * swing(f, .47 + .07 * i), 0)) @ r, scale=False)

    def more(s, C, *blows):
        s._beat(s.seq + list(blows), s.until)
        s._ride(C, max(b[0] for b in blows) + 4)

    def play(s, S, C):
        from cases import lock_view
        t = HITS["drum"]
        seq = [(k, .9 + .15 * i, "kick") for i, k in enumerate(t["hits"])]
        seq += [(k, .55 + .05 * i, "toms" if i % 2 else "kick") for i, k in enumerate(t["roll"])] + [(t["rope"], 1.5, "kick")]
        s._beat(seq, 400)
        dust = smoke("fx_dust", "#C9B49A", .3)
        ringlight = light("fx_boom", "#FFD49A", 1.7, shape="ring")
        glow(C.mat["b_seam"], (0, .1, "const"))
        for i, (k, a, m) in enumerate(seq):
            big = k in t["hits"] or k == t["rope"]
            hit(k, .22 if big else .05 + .012 * i, .28 if big else 0)
            glow(C.mat["b_seam"], (k - 1, .15, "lin"), (k, 2.4 if big else 1.2, "expo.o"), (k + (12 if big else 5), .15, "lin"))
            if big:
                puffs(k, MARK, dust, 12, 3.0, .6, (.5, 1.1), (22, 34), .9, True, seed=i, ring_=2.0)
                shock(k, MARK + V((0, 0, .05)), ringlight, 8, 17)
                S.wave(k, 4 + 2 * i, 1.6)
        s.lock_rest, s.hang = C.lock.matrix_basis.copy(), {o: o.matrix_basis.copy() for o in s.tails + s.tassels}
        s._ride(C, DECIDE)
        # the rope snaps: it runs off to both sides, with its tassels
        k = t["rope"]
        with incoll("CASE"), under(C.model):
            pts = _loop(s.rope)
            a = grow_curve("ROPE", pts, .065, MATS["b_br"], 4)
        show([s.rope], None, k)
        show([a], k, k + 12)
        shrink(a, (k, 0, "quad.i"), (k + 9, .5))
        grow(a, (k, 1, "quad.i"), (k + 9, .5))
        C.throw(s.tails[:1] + s.tassels[:1], k, (-6, -3, 2.4), (200, 260, 90), 22)
        C.throw(s.tails[1:] + s.tassels[1:], k, (6, -3, 2.4), (200, 260, 90), 22)
        brass = M("fx_brass", "#FFC978", e=1.)
        bright([brass], 2.4)
        sparks(k, C.at((0, -2.0, -.3)), brass, 40, (0, -1, .3), 85, (4, 12), (10, 22), seed=2)
        m = lambda x, y, z: MARK + V((x, y, z))
        push = lambda f: sum(.55 for q in t["hits"] if f >= q)
        shot("CAM_01", 0, 60, lambda u, f: (m(-2.6 + .7 * u, -11.6 + push(f) * 1.3 + .4 * u, .6 + .2 * u), m(0, 0, 1.75), 31, mix(-3, 2, u)))
        shot("CAM_02", 60, 94, lambda u, f: (m(3.4 - 1.2 * u, -6.0, 2.6 + .5 * u), m(.1, 0, 1.75 + .15 * u), 36, mix(5, -2, u)), stop=2.8)
        shot("CAM_03", 94, 120, lambda u, f: (m(-1.8 + 1.0 * u, -6.9 + 1.2 * u, .7), m(0, 0, 1.35), 36, mix(-6, 3, u)), stop=2.8)
        lock_view(C, 3.0, .7, .3, 50)

    # -------------------------------------------------- off it goes
    def fly(s, f, frames, how):
        """The cloth from where it lies, every frame as a shape key. how: "blast" or "float"."""
        me = s.cloth.data
        v = BLAST if how == "blast" else FLOAT
        out = kept(f"{how}_{frames}_" + "_".join(map(str, v)), lambda: s._simulate(frames, how))
        # a second object, because its shape keys follow each other instead of adding up
        flying = bpy.data.objects.new("CLOTH_fly", me.copy())
        for coll_ in s.cloth.users_collection:
            coll_.objects.link(flying)
        flying.parent, flying.matrix_basis = s.cloth.parent, s.cloth.matrix_basis
        flying.shape_key_clear()
        for m in s.cloth.modifiers:
            d = flying.modifiers.new(m.name, m.type)
            if m.type == "SUBSURF":
                d.levels = d.render_levels = 1
            else:
                d.thickness = m.thickness
        flying.data.materials.append(MATS["b_br"])  # the golden hem, now part of the cloth
        rows = 119
        for i, poly in enumerate(flying.data.polygons):
            x, y = i % (rows - 1), i // (rows - 1)
            if x < 1 or y < 1 or x > rows - 3 or y > len(flying.data.polygons) // (rows - 1) - 2:
                poly.material_index = 1
        for i, p in enumerate(out):
            flying.shape_key_add(name=f"f{i:02d}", from_mix=False).data.foreach_set("co", p.ravel())
        sk = flying.data.shape_keys
        sk.use_relative = False
        t = [b.frame for b in sk.key_blocks]
        for b in sk.key_blocks:
            b.interpolation = "KEY_LINEAR"
        keys(sk, "eval_time", [(f, t[0], "lin"), (f + frames - 1, t[-1])])
        show([s.cloth, s.hem], None, f)
        show([flying], f, f + frames)
        s.flying = flying
        return flying

    def _simulate(s, frames, how):
        sc = bpy.context.scene
        me = s.cloth.data
        n = len(me.vertices)
        co = np.empty(3 * n)
        me.shape_keys.key_blocks["rest"].data.foreach_get("co", co)
        tmp = bpy.data.meshes.new("fly")
        tmp.from_pydata([tuple(p) for p in co.reshape(-1, 3)], [], [tuple(p.vertices) for p in me.polygons])
        q = bpy.data.objects.new("fly", tmp)
        sc.collection.objects.link(q)
        md = q.modifiers.new("Cloth", "CLOTH")
        c = md.settings
        c.quality, c.mass = 5, .3
        c.tension_stiffness = c.compression_stiffness = 16
        c.shear_stiffness, c.bending_stiffness, c.air_damping = 7, .6, 1.2
        md.collision_settings.use_collision = False
        fields = []

        def field(kind, loc, rot_=(0, 0, 0)):
            e = bpy.data.objects.new("field", None)
            sc.collection.objects.link(e)
            e.location, e.rotation_euler = loc, [rad(a) for a in rot_]
            with bpy.context.temp_override(object=e, active_object=e):
                bpy.ops.object.forcefield_toggle()
            e.field.type = kind
            fields.append(e)
            return e.field
        keep = sc.gravity.copy(), sc.frame_start, sc.frame_end
        push, lift, late, wild = BLAST if how == "blast" else FLOAT
        if how == "blast":
            sc.gravity = (0, 0, -9)
            a, b = field("FORCE", (0, .4, -2.2)), field("WIND", (0, 0, -3), (-34, 0, 0))
        else:
            sc.gravity = (0, 0, .9)
            a, b = field("FORCE", (0, .1, -1.6)), field("WIND", (0, 0, -3), (0, 0, 0))
        turb = field("TURBULENCE", (0, 0, 0))
        turb.strength, turb.size, turb.flow = wild, 1.4, 0
        sc.frame_start, sc.frame_end = 1, frames + 1
        md.point_cache.frame_start, md.point_cache.frame_end = 1, frames + 1
        out = []
        for i in range(1, frames + 1):
            if how == "blast":
                a.strength, b.strength = (push if i < 6 else 0), (lift if i < 14 else late)
            else:
                a.strength, b.strength = (push if i < 10 else 0), mix(lift, late, smooth(i / frames))
            sc.frame_set(i)
            dg = bpy.context.evaluated_depsgraph_get()
            ev = q.evaluated_get(dg).data
            p = np.empty(3 * n)
            ev.vertices.foreach_get("co", p)
            out.append(p)
        for e in fields + [q]:
            bpy.data.objects.remove(e)
        sc.gravity, sc.frame_start, sc.frame_end = keep
        return out


def _loop(o):
    """The middle line of the rope, from the mesh of its tube (8 points around)."""
    co = [v.co.copy() for v in o.data.vertices]
    pts = [sum(co[i:i + 8], V()) / 8 for i in range(0, len(co), 8)]
    start = min(range(len(pts)), key=lambda i: pts[i].y)  # begins and ends at the lock
    return pts[start:] + pts[:start + 1]
