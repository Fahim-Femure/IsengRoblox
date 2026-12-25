"""Endings: the sax case (a sunrise, or a serpent), the violin case (roses, or wings) and the mic case (the sea, or an
eclipse)."""
from prizes import *
from prizes import _shape
from cases import notes
from figures import orient


def key_to(s, f, watts):
    """The main lamp at a cut."""
    power(s.S.key, (f - 1, value(s.S.key.data, "energy", 0, f - 1) or 0, "lin"), (f + 1, watts, "const"))


def drop_pieces(root, *names):
    """Pieces of an aura that are made anew here, because they grow."""
    for o in [o for o in root.children if base(o) in names]:
        for c in all_objs(o):
            bpy.data.objects.remove(c)


# ================================================================ sax case
def sun_disc(name, R, parent, loc, top="#FFC23F", low="#FF5A1E"):
    """An evening sun that breaks up into bands towards the bottom."""
    g = group(name, loc)
    g.parent = parent
    n = 30
    with under(g):
        for i in range(n):
            u0, u1 = i / n, (i + 1) / n
            z0, z1 = R * (2 * u0 - 1), R * (2 * u1 - 1)
            if u0 < .55:  # gaps that get narrower
                z1 -= R * .062 * (1 - u0 / .55) ** .8 * (1 if i % 2 else 0)
                if i % 2 == 0 and u0 < .5:
                    continue
                z0 -= R * 2 / n * .8 if u0 < .5 else 0
            a0, a1 = (math.asin(clamp(z / R, -1, 1)) for z in (z0, z1))
            side = [(R * math.cos(a), R * math.sin(a)) for a in (mix(a0, a1, j / 12) for j in range(13))]  # round at the ends as well
            c = [mix(a, b, smooth(u0 * 1.25)) for a, b in zip(hexrgb(low), hexrgb(top))]
            m = M(f"{name}_{i}", "#FFFFFF", e=1.)
            m.node_tree.nodes["Emission"].inputs[0].default_value = (*c, 1)
            neon(m)[0].default_value = .86
            prism("band", [p for p in side if p[0] > 1e-4] + [(-x, z) for x, z in reversed(side)], .04, m, bev=0)
    fuse(list(g.children), name + "_mesh", g)
    return g


def ribbons(parent, W, H, mats, f, over, end, wide=1., speed=.5):
    """The melody of auras.a_goldenhour, drawn as it is played."""
    root = group("MELODY")
    root.parent = parent
    k = W * 1.38
    with under(root):
        for q, (m, ph, wd) in enumerate(((mats[0], 20, .13), (mats[1], 200, .085))):
            pts, ws = [], []
            for j in range(90):
                t = j / 89
                a = rad(ph + 640 * t)
                r = k * (.8 + .35 * math.sin(math.pi * t))
                pts.append((math.cos(a) * r, math.sin(a) * r * .8, -H + 2.15 * H * t))
                ws.append((.62 + .38 * math.sin(a)) * min(1, 6 * t + .05, 6 * (1 - t) + .05))
            o = grow_curve("melody", pts, ws, m, flat=wd * wide)
            grow(o, (f + 6 * q, 0, "sine.io"), (f + 6 * q + over, 1))
            show([o], f + 6 * q, end)
    turn(root, (f, (0, 0, 0), "lin"), (f + 300, (0, 0, math.degrees(speed * 10))))
    return root


def goldenhour(s):
    S, C, T = s.S, s.C, s.T
    f, h, d = T.open, T.hero, T.drop
    gold = [MATS[n] for n in ("a_gh1", "a_gh3")]
    # the sun comes up behind the case while the lid opens
    with incoll("SUN"):
        sun = sun_disc("SUNRISE", 4.4, None, (0, 2.0, -4))
    move(sun, (f - 6, (0, 1.75, -4.2), "sine.io"), (h + 8, (0, 1.75, 5.6), "sine.io"), (T.dark + 4, (0, 1.75, 6.0)))
    show(sun, f - 6, T.dark + 3)
    with incoll("LIGHTS"):
        glowing = lamp("LGT_Sun", "AREA", (0, 1.2, 5), "#FFB04A", 0, MARK + V((0, 0, 2.4)), 5, haze=.6)
    power(glowing, (f - 6, 0, "sine.io"), (h, 1500, "sine.io"), (T.dark, 1500, "lin"), (T.dark + 4, 0))
    turn(C.lid, (f, (0, 0, 0), "back.io"), (f + 24, (0, 0, -124), "sine.io"), (f + 34, (0, 0, -116)))
    hit(f, .12, .3)
    s.lift_out(f + 18, 2.4, .7, 20)
    s.inside(f + 5, "#FFC94D", 420)
    s.rims(f, "#FFB53A", "#FF7A3D", 4200, 170, 14)
    S.colours(f + 14, "#FFC15A", "#FF8A3D", over=14)
    q = C.now((0, -.5, .4), f + 10)
    for i, k in enumerate((f + 8, f + 15, f + 23, f + 30, f + 38)):
        notes(k, q, (.5 * (-1) ** i, -.6, .7), 5, MATS["a_gh2"], 20 + i, (.35, .7), (30, 48), (2.4, 5))
        S.wave(k, 2.4, 2)
    sparks(f + 6, q, MATS["a_gh2"], 40, (0, -1, .5), 80, (2, 7), (24, 46), (.012, .03), g=-2, seed=1)
    s.gone(h)
    # the sax turns up out of the light, the melody winds round it
    move(s.hero, (h, HERO + V((0, 0, -4.6)), "cubic.o"), (h + 24, HERO, "sine.io"), (T.dark + 4, HERO + V((0, 0, .16))))
    turn(s.spin, (h, (0, 0, -760), "cubic.o"), (h + 36, (0, 0, -14), "sine.io"), (T.dark + 4, (0, 0, 14)))
    drop_pieces(s.hero_aura, "rib", "sun", "band")
    aura.alive("goldenhour", s.hero_aura, h, T.dark + 3, h + 8)
    ribbons(s.hero_aura, s.half.x, s.half.z, gold, h + 8, 34, T.dark + 3)
    for k in (h + 15, h + 30, h + 45):
        for n in ("gh_sun", "gh_core"):
            glow(MATS[n], *pulse(k, 2.6, 13, rest=1.2))
        hit(k, .05)
        S.wave(k, 2.4, 2)
    s.rims(h, "#FFB53A", "#FF8A3D", 4600, 120, 1)
    key_to(s, h, 5200)
    s.black(T.dark)
    # a silhouette in front of a sun as high as the stage
    with incoll("BACKDROP"):
        big = sun_disc("SUNSET", 7.6, None, (0, 9.5, 5))
    move(big, (d - 2, (0, 9.5, 2.4), "sine.o"), (d + 60, (0, 9.5, 6.6), "sine.io"), (T.end, (0, 9.5, 7.0)))
    show(big, d - 2)
    drop_pieces(s.aura, "rib", "sun", "band")
    aura.alive("goldenhour", s.aura, d, T.end, d + 8)
    ribbons(s.aura, 1.34, 1.875, gold, d + 8, 40, T.end)
    with incoll("BACKDROP"):  # and the melody runs over the whole stage
        for i in range(3):
            pts = [(x, 1.2 + .5 * i - .02 * x * x, 4.2 + 1.5 * i + (1.1 + .25 * i) * math.sin(x * (.62 + .07 * i) + i * 2.1)) for x in [(-13 + 26 * j / 80) * (1 if i % 2 else -1) for j in range(81)]]
            o = grow_curve("staff", pts, [.15, 1, 1, 1, .15], gold[i % 2], flat=.15 - .03 * i)
            grow(o, (d + 6 + 5 * i, 0, "sine.io"), (d + 46 + 5 * i, 1))
            show([o], d + 6 + 5 * i)
    s.finale(front=14, halo=.22, back=800, key=12500, flash_=.2)
    s.confetti(T.wide)
    s.cameras(open_=lambda u, k: (at(2.8 - .7 * u, -10.4 - .7 * u, .9 + .4 * u), at(-.3 * u, 0, 2.4 + .7 * u), 30, mix(3, 0, u)), hero=s.cam_hero(22, -20, 12.8, -.5, 42), drop=s.cam_drop(4.8, 8.6, -.2, 3.9, 28, -1.3), wide=s.cam_wide(6.2, 2.6))


def dragon_head(name):
    """The head that is the bell of the saxophone (items.jadeserpent). It looks along its own x."""
    had = set(bpy.data.objects)
    items.jadeserpent()
    new = [o for o in bpy.data.objects if o not in had]
    head = next(o for o in new if base(o) == "head")
    keep = set(all_objs(head))
    for o in new:
        if o not in keep:
            bpy.data.objects.remove(o)
    solid_all(head)
    head.parent, head.matrix_basis = None, Matrix()
    head.name = name
    return head


def thin(v):
    """How thick a tail is, from its tip (0) to where the body begins (1)."""
    return 1 - (1 - clamp(v)) ** 1.9


def taper():
    """The same as a curve, for the taper of a tube."""
    o = bpy.data.objects.get("TAPER_tail")
    if not o:
        c = bpy.data.curves.new("TAPER_tail", "CURVE")
        sp = c.splines.new("POLY")
        sp.points.add(24)
        for i, p in enumerate(sp.points):
            p.co = (i / 24, max(.015, thin(i / 24)), 0, 1)
        o = bpy.data.objects.new("TAPER_tail", c)
        bpy.context.scene.collection.objects.link(o)
        o.hide_render = o.hide_viewport = True
    return o


def snake(name, pts, thick, f0, f1, body, end, sway=.0, ease=smooth, ribs=30, lit_=None, tail=.24):
    """The serpent on its way along `pts`: a jade body with golden rings and a glowing crest that move with it, and the
    head of the saxophone. body, tail: how long they are, as a share of the way."""
    tail = min(tail, .995 - body)
    P = [V((p.x, p.y, p.z)) for p in lib.cr(pts, 14)]
    dist = [0.]
    for a, b in zip(P, P[1:]):
        dist.append(dist[-1] + (b - a).length)
    L = dist[-1]
    jade, gold, lit = MATS["js_j"], MATS["js_g"], MATS["js_gl"]
    glow(shine(gold, "#FFC45A"), (0, .16))
    if lit_:  # far away, with light behind it, it has to shine by itself
        jade = shine(jade.copy(), "#25C98C")
        glow(jade, (0, lit_))
    else:
        glow(shine(jade, "#2FE6A0"), (0, .34, "const"))
    o = grow_curve(name, P, [thick] * len(P), jade, 5)
    where = lambda u: _along(P, dist, clamp(u) * L)
    fr = list(range(f0, end + 1))
    u = [ease(clamp((k - f0) / (f1 - f0))) for k in fr]
    samples(o.data, "bevel_factor_end", fr, [max(.002, x) for x in u])
    samples(o.data, "bevel_factor_start", fr, [clamp(x - body) for x in u])
    show([o], f0, end)
    late = next((k for k, x in zip(fr, u) if x > body + .004), None)
    if late:  # the tail is a tube of its own that follows the body and gets thinner
        o2 = grow_curve(name + "_tail", P, [thick] * len(P), jade, 5)
        o2.data.taper_object, o2.data.use_map_taper, o2.data.taper_radius_mode = taper(), True, "MULTIPLY"
        samples(o2.data, "bevel_factor_end", fr, [clamp(x - body) for x in u])
        samples(o2.data, "bevel_factor_start", fr, [clamp(x - body - tail) for x in u])
        show([o2], late, end)

    def frame(x):
        """Where the body is at a share of the way: x forward, z up."""
        p, q = where(x), where(x + .012)
        t = (q - p) if (q - p).length > 1e-4 else p - where(x - .012)
        m = orient(t, (0, 0, -1))  # its z runs along the body, its y points up
        return p, Matrix((m.col[2], -m.col[0], m.col[1])).transposed().to_4x4()
    loop = _shape("collar", lambda: ring("x", (0, 0, 0), 1., .13, None, (0, 90, 0), 24, 6))
    fin = _shape("crest", lambda: prism("x", [(-.75, 0), (.55, 0), (.1, .5), (-.55, 1.5), (-.6, .6)], .16, None, bev=0))
    length = body * L
    gap = max(thick * 2.6, length / ribs)
    for i in range(int((length + (.8 * tail * L if late else 0)) / gap)):
        for me, mat, k_, lift in ((loop, gold, 1.03, 0), (fin, lit, .62, .82)):
            q = spawn("scale", me, mat, 1)[0]
            back_ = ((i + (.5 if lift else 0)) * gap + thick * 1.2) / L

            def at_body(k, back_=back_, k_=k_, lift=lift):
                x = u[int(k) - f0] - back_
                p, m = frame(x)
                w = 1 if back_ < body else thin(1 - (back_ - body) / tail)
                s_ = thick * k_ * w * smooth(x * L / (thick * 2)) if x > 0 else .001
                return Matrix.Translation(p) @ m @ Matrix.Translation((0, 0, lift * thick * w)) @ scl(max(.001, s_))
            bake(q, f0, end, at_body, 1 if f1 - f0 < 60 else 2)
            show([q], f0, end)
    if late:  # and ends in a flame
        flame_ = _shape("tuft", lambda: prism("x", [(.1, -.1), (.1, .1), (-.35, .62), (-1.15, .95), (-.75, .35), (-1.9, 0), (-.75, -.35), (-1.15, -.95), (-.35, -.62)], .14, None, bev=0))
        q = spawn("tuft", flame_, lit, 1)[0]

        def at_tip(k):
            x = u[int(k) - f0] - body - .97 * tail
            p, m = frame(max(x, 0))
            return Matrix.Translation(p) @ m @ scl(max(.001, thick * 2.2 * smooth(x * L / (thick * 3))))
        bake(q, f0, end, at_tip)
        show([q], late, end)
    hd = dragon_head(name + "_head")

    def fn(k):
        p, m = frame(u[int(k) - f0])
        nod = rot(6 * math.sin(k * .17), 5 * math.sin(k * .21), 8 * math.sin(k * .13)) if sway else Matrix()
        return Matrix.Translation(p) @ m @ nod @ scl(thick * 3.5)
    bake(hd, f0, end, fn)
    show(hd, f0, end)
    return o, hd


def _along(P, dist, x):
    import bisect
    i = min(max(bisect.bisect_right(dist, x) - 1, 0), len(P) - 2)
    return P[i].lerp(P[i + 1], clamp((x - dist[i]) / max(1e-6, dist[i + 1] - dist[i])))


def jadeserpent(s):
    S, C, T = s.S, s.C, s.T
    f, h, d = T.open, T.hero, T.drop
    # something is alive in there
    fr = list(range(T.turn, f + 1))
    for i in range(3):
        samples(C.pos, "rotation_euler", fr, [rad((1.2 + 5.5 * (k - T.turn) / 15) * (0, 1, .7)[i] * math.sin(k * (0, 2.3, 1.7)[i] + i)) for k in fr], i)
    turn(C.pos, (f + 5, (0, 0, 0)))
    turn(C.lid, (T.turn + 2, (0, 0, 0), "quad.o"), (T.turn + 4, (0, 0, -9), "quad.i"), (T.turn + 7, (0, 0, 0), "quad.o"), (T.turn + 9, (0, 0, -15), "quad.i"), (T.turn + 12, (0, 0, -2), "lin"), (f, (0, 0, -2), "expo.o"), (f + 7, (0, 0, -136), "sine.io"), (f + 16, (0, 0, -112), "sine.io"), (f + 24, (0, 0, -118)))
    for k in (T.turn + 4, T.turn + 9):
        hit(k, .14)
    glow(C.mat["b_seam"], (T.turn, 2, "lin"), (f, 5))
    paint(C.mat["b_seam"], (0, "#FFE3B0", "const"), (T.turn + 1, "#2FE6A0", "const"))
    s.inside(f, "#2FE6A0", 420)
    s.rims(f, "#2FE6A0", "#D8F27A", 4400, 130)
    S.colours(f + 3, "#5FF0B8", over=3)
    hit(f, .4, .7, .025)
    shock(f, MARK + V((0, 0, .06)), light("fx_js", "#2FE6A0", 2., shape="ring"), 9, 18)
    mist = smoke("fx_jade", "#9FD8BE", .26)
    puffs(f, MARK, mist, 18, 4.6, .9, (.8, 1.7), (34, 54), .9, True, ring_=.8)
    # out of the case, past the camera, and round it
    o = MARK
    way = [C.at((-.1, .1, -.9)), C.at((0, -.5, .6)), o + V((.9, -3.2, 2.2)), o + V((3.0, -4.6, 2.6)), o + V((4.3, -1.6, 3.5)), o + V((2.0, 1.9, 4.6)), o + V((-2.4, 1.6, 4.0)), o + V((-3.6, -1.2, 2.6)), o + V((-1.4, -3.6, 1.5)),
           o + V((1.6, -3.3, 1.7)), o + V((3.1, -.4, 3.0)), o + V((1.2, 1.7, 5.2)), o + V((-1.5, .6, 6.0)), o + V((-1.9, -2.0, 5.2))]
    with incoll("SERPENT"):
        snake("SERPENT_1", way, .23, f - 1, h + 2, .52, h, ease=lambda x: x ** .8)
    s.gone(h)
    # it winds up around the sax, and rests with its head beside it
    way = [V((math.cos(rad(a)) * r, math.sin(rad(a)) * r * .9, z)) for a, r, z in [(-90 + 855 * t, 3.4 - .8 * t, -3.6 + 5.6 * t ** 1.05) for t in [i / 26 for i in range(27)]]]
    way += [V((-2.0, -1.5, 2.45)), V((-2.35, -2.3, 2.5))]
    with incoll("SERPENT"):
        snake("SERPENT_2", [HERO + p for p in way], .21, h - 12, h + 46, .9, T.dark + 3, .5, ease=lambda x: 1 - (1 - x) ** 2, ribs=44)
    for o in list(coll("SERPENT").objects):
        if value(o, "hide_render", 0, h - 5) == 0 and value(o, "hide_render", 0, h + 2) == 0:
            show([o], h, T.dark + 3, anew=True)
    move(s.hero, (h, HERO + V((0, 0, -.4)), "sine.o"), (T.dark + 4, HERO + V((0, 0, .1))))
    turn(s.spin, (h, (0, 0, 60), "cubic.o"), (h + 36, (0, 0, -8), "sine.io"), (T.dark + 4, (0, 0, 12)))
    size(s.spin, (h, .001, "const"), (h + 13, .001, "back.o"), (h + 25, 1))
    heat([m for m in s.tool_mats if m != MATS["js_g"]], "#2FE6A0", (h + 12, .34, "lin"), (h + 14, 1.5, "sine.o"), (h + 34, .14))
    shock(h + 14, HERO + V((0, -.6, 0)), MATS["fx_js"], 5.6, 16, (90, 0, 0))
    sparks(h + 14, HERO, MATS["a_js2"], 60, (0, -.4, .3), 110, (3, 10), (16, 32), (.02, .05), g=-3, seed=4)
    hit(h + 14, .25, .4, .015)
    drop_pieces(s.hero_aura, "spirit", "sp", "hd")
    aura.alive("jadeserpent", s.hero_aura, h, T.dark + 3, h + 14)
    s.rims(h, "#2FE6A0", "#CFF5A0", 4600, 70, 1)
    key_to(s, h, 6500)
    s.black(T.dark)
    # the hermit, with the spirit at his feet and over his shoulder, and one as large as the stage behind him
    drop_pieces(s.aura, "spirit", "sp", "hd")
    aura.alive("jadeserpent", s.aura, d, T.end, d + 6)
    with incoll("SERPENT"):
        # one dragon as large as the stage: up behind the curtain, once round the hermit, and it looks at us
        far = [(-19, 9, -2), (-13, 7, 5), (-8.0, 5.4, 9.6), (-1, 4.8, 10.6), (6.0, 5, 9.4), (8.8, 4.6, 6.2), (6.8, 3.8, 3.4), (2.6, 3.4, 2.6), (-3.0, 3.6, 3.0), (-6.6, 3.0, 4.6), (-7.6, 1.4, 6.8), (-7.0, -.4, 7.9), (-5.6, -1.6, 7.5), (-4.4, -2.1, 6.7)]
        snake("SERPENT_4", [V(p) for p in far], .60, d - 3, d + 66, .96, T.end + 1, .5, ease=lambda x: 1 - (1 - x) ** 2, ribs=34, lit_=.5)
    s.finale(front=9, halo=.22, back=900, key=9500, flash_=.2)
    s.confetti(T.wide, 90)
    ready()
    s.cameras(open_=lambda u, k: (at(3.2 - 1.6 * u, -11.2 - .4 * u, 1.3 + .7 * u), at(0, 0, 2.7 + .5 * u), 28, mix(-5, 3, u)), hero=s.cam_hero(-26, 18, 13.4, .7, 40), drop=s.cam_drop(4.6, 8.6, -.2, 3.9, 27, -1.3), wide=s.cam_wide(6.0, 2.2))


# ================================================================ violin case
def petal_mesh():
    return _shape("petalmesh", lambda: auras.petal((0, 0, 0), 1., None, (0, 0, 0), .7))


def thornrose(s):
    S, C, T = s.S, s.C, s.T
    f, h, d = T.open, T.hero, T.drop
    vine, thorn, red, red2 = (MATS[n] for n in ("tr_v", "tr_t", "tr_p", "tr_p2"))
    pinks = [MATS[n] for n in ("a_tr1", "a_tr2", "a_tr3")]
    rnd = random.Random(8)
    # thorns creep out of the seam and around the case, and roses open on them
    wide = lambda z: mix(1.06, .5, smooth((z + .4) / 1.9))
    with incoll("VINES"), under(C.model):
        for i in range(5):
            a0, turns, up = TAU * i / 5 + .4, 1.25 * (1 if i % 2 else -1), 1 if i % 3 else .8
            path = lambda t: V((math.cos(a0 + turns * TAU * t) * (wide(-1.75 + 3.6 * t * up) + .12), math.sin(a0 + turns * TAU * t) * .62, -1.75 + 3.6 * t * up))
            pts = [path(j / 60) for j in range(61)]
            v = grow_curve("vine", pts, [.07, .06, .05, .02], vine, 3)
            k0 = DECIDE + 1 + 2 * i
            grow(v, (k0, 0, "sine.io"), (f + 3, 1, "lin"), (f + 9, 1, "quad.i"), (f + 20, 1))
            shrink(v, (f + 9, 0, "quad.i"), (f + 20, .995))
            show([v], k0, f + 20)
            for j in range(4, 58, 5):
                n = V((pts[j].x, pts[j].y * 2.4, 0)).normalized() + V((0, 0, rnd.uniform(-.4, .6)))
                o = crystal("thorn", pts[j], .045, .2, thorn, [math.degrees(x) for x in n.to_track_quat("Z", "Y").to_euler()], 4, .95)
                k = k0 + (f + 3 - k0) * math.acos(1 - 2 * j / 60) / math.pi
                sprout(o, int(k) + 1, 5)
                show([o], int(k) + 1, f + 12, anew=True)
            for t in (.42, .8):
                p = path(t)
                if p.y > -.05:
                    p = path(t + .13)
                if p.y < 0:
                    r = rnd.uniform(.2, .32)
                    g = group("BLOOM", p + V((0, -.12, 0)))
                    with under(g):
                        items.rose((0, 0, 0), r, red, red2, (78, 0, rnd.uniform(-25, 25)))
                    solid_all(g)
                    k = int(k0 + (f - k0) * t) + 3
                    size(g, (k, .001, "back.o"), (k + 9, 1, "lin"), (f + 10, 1, "quad.i"), (f + 17, .001))
                    turn(g, (k, (0, 120, 0), "cubic.o"), (k + 12, (0, 0, 0)))
                    show(g, k, f + 17)
    turn(C.lid, (f, (0, 0, 0), "sine.i"), (f + 9, (0, 0, -8), "expo.o"), (f + 24, (0, 0, -126), "sine.io"), (f + 36, (0, 0, -117)))
    hit(f + 9, .28, .5, .015)
    s.lift_out(f + 20, 2.4, .5, -22)
    s.inside(f + 8, "#FF7FA3", 420)
    s.rims(f, "#FF5C8A", "#FFB08A", 4400, 130, 10)
    S.colours(f + 10, "#FF9DB8", over=10)
    me = petal_mesh()
    p = C.now((0, -.6, .1), f + 12)
    sparks(f + 9, p, pinks, 120, (0, -.8, .5), 95, (3, 10), (28, 46), (.07, .19), me=me, tumble=True, g=-3.2, drag=2.4, seed=2)
    with incoll("PETALS"):  # a whirl of them round the case
        for i, o in enumerate(spawn("petal", me, pinks[0], 34) + spawn("petal", me, pinks[1], 34)):
            a, r, z, v, q, w = rnd.uniform(0, TAU), rnd.uniform(1.7, 3.6), rnd.uniform(-1.5, 3.5), rnd.uniform(1.4, 2.8), rnd.uniform(.08, .17), rnd.uniform(-5, 5)
            k0 = f + 9 + rnd.randint(0, 12)
            bake(o, k0, h, lambda k, a=a, r=r, z=z, v=v, q=q, w=w, k0=k0: Matrix.Translation(MARK + V((math.cos(a + v * (k - k0) / 30) * r, math.sin(a + v * (k - k0) / 30) * r * .8, max(.1, z + 1.7 * (k - k0) / 30 + .8)))) @ Euler((w * k / 30, a + w * k / 40, w * k / 50)).to_matrix().to_4x4() @ scl(q * clamp((k - k0) / 6) + .001), 2)
            show([o], k0, h)
    s.gone(h)
    # the violin in the whirl. Its roses open one by one, the bow draws two strokes
    move(s.hero, (h, HERO + V((0, 0, -3.6)), "cubic.o"), (h + 26, HERO, "sine.io"), (T.dark + 4, HERO + V((0, 0, .16))))
    turn(s.spin, (h, (0, 0, -200), "cubic.o"), (h + 30, (0, 0, -12), "sine.io"), (T.dark + 4, (0, 0, 14)))
    for i, g in enumerate(o for o in s.tool.children if base(o) == "rose"):
        k, r = h + 14 + 6 * i, [math.degrees(x) for x in g.rotation_euler]
        size(g, (h, .001, "const"), (k, .001, "back.o"), (k + 10, 1))
        sparks(k + 2, s.on_tool(g.location), pinks, 9, (0, -1, .4), 80, (1, 4), (18, 30), (.05, .11), me=me, tumble=True, g=-3, drag=2, seed=60 + i)
    bow = next(o for o in s.tool.children if base(o) == "bow")
    b0, b1 = bow.matrix_basis.copy(), Matrix.Translation((0, -.46, -.18)) @ rot(0, 76, 0)

    def stroke(k):
        u = smooth((k - h - 20) / 9) * (1 - smooth((k - h - 50) / 9))
        l0, r0, _ = b0.decompose()
        l1, r1, _ = b1.decompose()
        x = .85 * math.sin(math.pi * (k - h - 29) / 15) * u
        return Matrix.Translation(l0.lerp(l1, u)) @ r0.slerp(r1, u).to_matrix().to_4x4() @ Matrix.Translation((0, 0, x))
    bake(bow, h, T.dark + 4, stroke, scale=False)
    aura.alive("thornrose", s.hero_aura, h, T.dark + 3, h + 5)
    s.rims(h, "#FF5C8A", "#FFC2A0", 4600, 70, 1)
    key_to(s, h, 9500)
    s.black(T.dark)
    # a bud as large as the queen opens on the stage
    show(s.stand, T.dark + 2, None, anew=True)
    outer, inner = M("bd_petal", "#D92A5E", .5, coat=.3), M("bd_petal2", "#FF7FA3", .55, coat=.2)
    for m, c in ((outer, "#FF2F6E"), (inner, "#FF8FB2")):
        glow(shine(m, c), (T.dark, .02, "sine.io"), (d - 1, .16, "expo.o"), (d + 2, .5, "sine.io"), (d + 30, .10))
    with incoll("BACKDROP"):
        for lay, (n, r, high, open_, m) in enumerate(((5, 3.15, 3.15, 58, inner), (6, 3.45, 3.0, 72, outer), (7, 3.75, 2.7, 84, outer))):
            for i in range(n):
                a = 360 / n * i + lay * 27 + 90
                front = abs((a + 90 + 180) % 360 - 180)
                hinge = group("HINGE", MARK + V((math.cos(rad(a)) * r, math.sin(rad(a)) * r, -.25)), (0, 0, a + 90))
                with under(hinge):
                    lean = group("LEAN")
                    with under(lean):
                        rounder(auras.petal((0, 0, high), high, m, (0, 0, 0), .42))
                shut, wide_ = -29 + 2 * lay, open_ + (40 if front < 62 else 0)
                k = d - 1 + 3 * (2 - lay)
                turn(lean, (T.dark + 2, (shut, 0, 0), "sine.i"), (k, (shut + 4, 0, 0), "back.o"), (k + 24, (wide_, 0, 0), "sine.io"), (T.end, (wide_ + 4, 0, 0)))
                if front < 62:  # the ones towards us fold away, or they would go through the camera
                    size(lean, (k, 1, "sine.o"), (k + 9, .5, "sine.io"), (k + 24, .42))
                solid_all(hinge)
                show(hinge, T.dark + 2)
        for q in (-1, 1):  # and thorns climb the masts
            pts = [(q * 10 + math.cos(t * 1.9) * .75, 1.3 + math.sin(t * 1.9) * .75, .2 + t * .72) for t in [j / 5 for j in range(72)]]
            v = grow_curve("vine", pts, [.13, .11, .09, .04], vine, 3)
            grow(v, (d, 0, "sine.io"), (d + 52, 1))
            show([v], d)
            for j in range(5, 70, 9):
                g = group("BLOOM", V(pts[j]) + V((0, -.2, 0)))
                with under(g):
                    items.rose((0, 0, 0), .5, red, red2, (70, 0, rnd.uniform(-30, 30)))
                solid_all(g)
                sprout(g, d + 6 + int(52 * math.acos(1 - 2 * j / 72) / math.pi), 10, to=(1, 1, 1))
                show(g, d + 6 + int(52 * math.acos(1 - 2 * j / 72) / math.pi), anew=True)
    with incoll("LIGHTS"):
        heart = lamp("LGT_Bud", "POINT", MARK + V((0, 0, 3.2)), "#FF5C8A", 0, None, 1.4, haze=1.4)
    power(heart, (T.dark + 2, 0, "sine.io"), (d - 1, 420, "lin"), (d + 2, 900, "expo.o"), (d + 26, 120))
    sparks(d + 2, MARK + V((0, 0, 4)), pinks, 110, (0, -.3, 1), 80, (5, 13), (34, 60), (.09, .24), me=me, tumble=True, g=-4, drag=2.0, seed=9)
    aura.alive("thornrose", s.aura, d, T.end, d + 8)
    rain(d + 6, T.end, (me,), pinks, 110, (1.2, 2.4), (.09, .2), late=1.8, name="PETALRAIN", seed=5, sway=.8)
    s.finale(front=10, halo=.4, key=10500)
    s.cameras(open_=lambda u, k: (at(2.7 - .7 * u, -9.4 - .8 * u, 1.5 + .4 * u), at(-.3 * u, 0, 2.3 + .4 * u), 32, mix(-3, 1, u)), hero=s.cam_hero(-22, 18, 12.6, .3, 41), drop=s.cam_drop(-.6, 11.6, .8, 3.9, 35, 1.8))


def spread_wings(root, f, over=18, late=5, folded=.12):
    """Feathers of items.wing turn out of a closed wing, one after the other. Returns nothing: only keys."""
    fs = [o for o in all_objs(root) if base(o) in ("feather", "q")]
    top = max(abs(o.rotation_euler.y) for o in fs) or 1
    for o in fs:
        a = math.degrees(o.rotation_euler.y)
        k = f + late * (1 - abs(o.rotation_euler.y) / top)
        k = round(k)
        turn(o, (k, (0, a * folded, 0), "back.o"), (k + over, (0, a, 0)))


def great_wings(name, loc, scale_, mats, f, end=None, tilt=8):
    """A pair of wings, as on the violin, but as large as you like."""
    g = group(name, loc)
    with under(g):
        for q in (-1, 1):
            w = group("w", (q * .35 * scale_, 0, 0), (0, q * tilt, 0))
            with under(w):
                items.wing(q, mats, shine(M("bd_arm", "#E9B649", .35, .4), "#FFC860"), scale_, 11, 6, 122, 1.9)
    glow(MATS["bd_arm"], (0, .3))
    solid_all(g)
    spread_wings(g, f, 26, 14, .06)
    size(g, (f, .35, "back.o"), (f + 22, 1))
    show(g, f, end)
    return g


def halcyon(s):
    S, C, T = s.S, s.C, s.T
    f, h, d = T.open, T.hero, T.drop
    white, cream, blush, gold = (MATS[n] for n in ("hc_w", "hc_c", "hc_b", "hc_g"))
    lit = [M("bd_w1", "#FFF6E0", .5), M("bd_w2", "#FFE6B4", .5), M("bd_w3", "#F7CF7E", .5), gold]
    for m, c in zip(lit[:3], ("#FFF1CF", "#FFDFA0", "#FFC766")):
        glow(shine(m, c), (0, .34))
    # it gets light and quiet, and the case leaves the ground
    s.dim(T.turn + 2, .45, 16)
    sky = beam("SKY", (0, -1.2, 34), (0, -1.2, 1.2), "#FFEFC8", 1.0, 3.6, 1.7, 1.6)
    level(sky, (T.turn + 4, 0, "sine.io"), (f + 6, .65, "lin"), (h, .8))
    show([sky], T.turn + 4, T.dark + 3)
    level(sky, (T.dark - 1, .55, "lin"), (T.dark + 3, 0))
    keys(C.pos, "location", [(f - 3, MARK.z, "sine.io"), (f + 22, MARK.z + 1.0, "sine.io"), (h, MARK.z + 1.25)], 2)
    feather = _shape("feathermesh", lambda: items.feather(1., .34, None, (0, 0, 0), (0, 0, 0)))
    with incoll("WINGS"):
        w = great_wings("CASEWINGS", (0, .75, 2.75), 2.1, lit, f - 3, h)
        w.parent = C.pos
    turn(C.lid, (f + 4, (0, 0, 0), "cubic.io"), (f + 30, (0, 0, -120), "sine.io"), (f + 40, (0, 0, -117)))
    hit(f, .14, .4)
    s.lift_out(f + 20, 2.2, .9, 18)
    s.inside(f + 8, "#FFE9B8", 380)
    s.rims(f, "#FFE2A8", "#FFD0A0", 4200, 110, 14)
    S.colours(f + 14, "#FFE9C0", over=14)
    sparks(f + 2, MARK + V((0, .4, 3.4)), [white, cream], 46, (0, -.4, .6), 110, (2, 7), (40, 60), (.22, .5), me=feather, tumble=True, g=-1.4, drag=2.2, seed=3)
    s.gone(h)
    # the violin opens its wings
    move(s.hero, (h, HERO + V((0, 0, -2.4)), "sine.o"), (h + 34, HERO, "sine.io"), (T.dark + 4, HERO + V((0, 0, .22))))
    turn(s.spin, (h, (0, 0, -110), "cubic.o"), (h + 30, (0, 0, -10), "sine.io"), (T.dark + 4, (0, 0, 12)))
    for g in (o for o in s.tool.children if base(o) in ("wing", "winglet")):
        spread_wings(g, h + 13, 14, 6, .1)
        k = V(g.scale)
        size(g, (h, tuple(k * .4), "const"), (h + 12, tuple(k * .4), "back.o"), (h + 26, tuple(k)))
    hit(h + 16, .16, .35)
    sparks(h + 16, HERO, [white, cream], 34, (0, -.3, .4), 120, (2, 7), (34, 56), (.14, .32), me=feather, tumble=True, g=-1.2, drag=2.4, seed=6)
    aura.alive("halcyon", s.hero_aura, h, T.dark + 3, h + 15)
    s.rims(h, "#FFE2A8", "#FFFFFF", 3800, 50, 1)
    key_to(s, h, 5600)
    s.black(T.dark)
    # she comes down between wings as wide as the stage
    aura.alive("halcyon", s.aura, d, T.end, d + 10)
    lift = 5.2
    move(s.player, (d - 1, (0, 0, s.top + lift), "sine.o"), (d + 50, (0, 0, s.top)))
    turn(s.player, (d - 1, (0, 0, -70), "sine.o"), (d + 50, (0, 0, 0)))
    with incoll("BACKDROP"):
        great_wings("STAGEWINGS", (0, 5.2, 4.4), 5.6, lit, d, None, 4)
        g = group("BIGHALO", (0, 6.4, 7.4))
        with under(g):
            hot = M("bd_halo", "#FFE2A0", e=1.)
            for r, t in ((4.4, .13), (4.9, .05)):
                ring("halo", (0, 0, 0), r, t, hot, (90, 0, 0), 128, 8)
            for i in range(48):
                L = 2.4 if i % 4 == 0 else (1.2 if i % 2 == 0 else .7)
                prism("ray", [(-.09, 5.2), (.09, 5.2), (0, 5.2 + L)], .03, hot, (0, 0, 0), (0, 7.5 * i, 0), bev=0)
        fuse([o for o in g.children], "HALO_mesh", g)
        size(g, (d + 4, .001, "back.o"), (d + 24, 1))
        turn(g, (d + 4, (0, -40, 0), "sine.o"), (T.end, (0, 14, 0)))
        show(g, d + 4)
        sky2 = beam("SKY2", (0, -1.2, 40), (0, -1.2, 1.5), "#FFEFC8", 1.0, 4.2, 1.9, 1.6)
    level(sky2, (d - 1, 0, "lin"), (d + 2, .4, "sine.io"), (d + 60, .22))
    show([sky2], d - 1)
    rain(d + 4, T.end, (feather,), (white, cream), 60, (.9, 1.8), (.25, .55), late=2.2, spin=2.2, sway=1.2, name="FEATHERS", seed=9)
    s.finale(front=6, halo=.26, back=700, key=7800, soft=800, flash_=.12, top=2300)
    s.confetti(T.wide, 60)
    s.cameras(open_=lambda u, k: (at(2.4 - 1.0 * u, -10.8 - .8 * u, 1.0 + .5 * u), at(0, 0, 2.9 + .9 * u), 28, mix(2, 0, u)), hero=s.cam_hero(18, -16, 13.0, -.4, 40), drop=s.cam_beside(lift, 51))


# ================================================================ mic case
def bubbles(f, end, at_, n, mat, r=(.5, 2.2), up=(1.6, 3.6), size_=(.05, .17), seed=0, late=24):
    """Rings that rise and wobble, as in auras.a_sirencall."""
    rnd = random.Random(seed)
    me = _shape("bubblemesh", lambda: ring("x", (0, 0, 0), 1., .11, None, seg=24, rseg=5))
    for o in spawn("bubble", me, mat, n):
        a, q, v, w, k0 = rnd.uniform(0, TAU), rnd.uniform(*r), rnd.uniform(*up), rnd.uniform(*size_), f + rnd.randint(0, late)
        z = rnd.uniform(0, .6)
        life = min(end, k0 + rnd.randint(34, 62))
        if life - k0 < 6:
            continue
        bake(o, k0, life, lambda k, a=a, q=q, v=v, w=w, k0=k0, z=z, life=life: Matrix.Translation(V(at_) + V((math.cos(a) * q + .14 * math.sin(k * .2 + a), math.sin(a) * q * .8, z + v * (k - k0) / FPS))) @ rot(90 + 16 * math.sin(k * .15 + a), 0, 12 * math.sin(k * .11)) @ scl(max(.001, w * min(1, (k - k0) / 5) * min(1, (life - k) / 4))), 2)
        show([o], k0, life)


def shell_fan(name, loc, L, mats, f, over=26, n=13, lines=None, end=None):
    """A scallop, like the head of the microphone, that opens rib by rib."""
    g = group(name, loc)
    with under(g):
        for i in range(n):
            a = -82 + 164 * i / (n - 1)
            hi = L * (1 - .2 * abs(i - (n - 1) / 2) / ((n - 1) / 2))
            w = L * .155
            r = group("RIB", (0, .02 * (i % 2) * L, 0))
            with under(r):
                prism("rib", [(-w * .16, 0), (w * .16, 0), (w, hi * .86), (w * .55, hi), (-w * .55, hi), (-w, hi * .86)], L * .11, mats[i % 2], bev=L * .038, seg=2)
                if lines:
                    prism("ribg", [(-w * .07, hi * .3), (w * .07, hi * .3), (w * .18, hi * .84), (-w * .18, hi * .84)], .02, lines, (0, -L * .066, 0), bev=0)
            k = f + int(7 * abs(a) / 82)
            turn(r, (k, (0, a * .07, 0), "back.o"), (k + over, (0, a, 0)))
    solid_all(g)
    show(g, f, end)
    return g


def sirencall(s):
    S, C, T = s.S, s.C, s.T
    f, h, d = T.open, T.hero, T.drop
    a1, a2, a3 = (MATS[n] for n in ("a_sc1", "a_sc2", "a_sc3"))
    ripple_ = light("fx_sc", "#2FD8D0", 1.5, shape="ring")
    # the sea is in the case: it lifts the lid and rises
    s.swing(f, 12, 10, "back.o")
    hit(f, .26, .5, .015)
    mouth = C.now((0, 0, .5), f + 14)
    s.inside(f, "#4FF0E6", 420)
    s.rims(f, "#2FD8D0", "#7FB8FF", 4300, 120, 8)
    S.colours(f + 8, "#7FF0EA", over=8)
    for k in range(f, h, 7):
        shock(k, MARK + V((0, 0, .04)), ripple_, 7.5, 34, top=.8)
    with incoll("WATER"):
        col = beam("COLUMN", mouth, mouth + V((0, .1, 8)), "#2FD8D0", 1.0, 1.9, 1.0, 1.5)
        for i in range(12):  # rings of water on their way up
            k = f + 1 + 4 * i
            o = spawn("swell", _shape("swellmesh", lambda: ring("x", (0, 0, 0), 1., .055, None, seg=64, rseg=6)), (a1, a2, a3)[i % 3], 1)[0]
            bake(o, k, min(h, k + 34), lambda q, k=k, i=i: Matrix.Translation(mouth + V((0, 0, .1 + 6.8 * ((q - k) / 34) ** 1.2))) @ rot(9 * math.sin(q * .3 + i), 9 * math.cos(q * .26 + i), 0) @ scl(mix(.75, 2.0, smooth((q - k) / 34)) * (1 - .9 * smooth((q - k - 24) / 10))))
            show([o], k, min(h, k + 34))
    level(col, (f - 1, 0, "lin"), (f + 6, .8, "sine.io"), (h, .9))
    show([col], f, h)
    bubbles(f, h, mouth, 70, a2, (.2, 1.6), (2.4, 5.2), seed=1, late=30)
    sparks(f, mouth, a2, 60, (0, -.1, 1), 38, (5, 12), (22, 40), (.02, .05), g=-12, seed=2, floor=MARK.z)
    s.gone(h)
    # the shell opens, and the pearl in it starts to sing
    move(s.hero, (h, HERO + V((0, 0, -4.4)), "cubic.o"), (h + 26, HERO, "sine.io"), (T.dark + 4, HERO + V((0, 0, .16))))
    turn(s.spin, (h, (0, 0, -170), "cubic.o"), (h + 28, (0, 0, -10), "sine.io"), (T.dark + 4, (0, 0, 12)))
    head = next(o for o in s.tool.children if base(o) == "head")
    for g in (o for o in head.children if base(o) == "fan"):
        for o in (o for o in g.children if base(o) in ("rib", "ribg")):
            a = math.degrees(o.rotation_euler.y)
            turn(o, (h, (0, a * .1, 0), "const"), (h + 14, (0, a * .1, 0), "back.o"), (h + 30, (0, a, 0)))
    pearl = MATS["sc_co"]
    glow(pearl, (0, 1.2, "const"), (h, .1, "const"), (h + 22, .1, "sine.i"), (h + 29, 3.2, "expo.o"), (h + 44, 1.4))
    hit(h + 29, .18, .45, .012)
    top = HERO + V((0, -.4, 1.4))
    for k in (h + 29, h + 36, h + 43, h + 50):
        shock(k, top, ripple_, 5.2, 22, (90, 0, 0), .9)
    bubbles(h + 4, T.dark + 3, HERO + V((0, 0, -3)), 36, a2, (1.2, 3.4), seed=3)
    aura.alive("sirencall", s.hero_aura, h, T.dark + 3, h + 16)
    s.rims(h, "#2FD8D0", "#9FD0FF", 4400, 60, 1)
    key_to(s, h, 4600)
    s.black(T.dark)
    # she rises out of the floor, and a shell as large as the stage opens behind her
    show(s.stand, d - 2, None, anew=True)
    move(s.stand, (d - 2, MARK + V((0, 0, -8.6)), "cubic.o"), (d + 26, MARK, "lin"))
    for i, k in enumerate(range(d + 2, T.end - 20, 13)):
        shock(k, MARK + V((0, 0, .06)), ripple_, 3.65 if k < T.wide else 9, 26 if k < T.wide else 36, top=.5 if k < T.wide else .7)
    with incoll("BACKDROP"):
        pearlm, coral = M("bd_pearl", "#F3EDE4", .25, .05, coat=.8), M("bd_coral", "#F2997C", .45)
        for m, c in ((pearlm, "#BFF5F0"), (coral, "#FF8F70")):
            glow(shine(m, c), (0, .10))
        shell_fan("SHELL", (0, 3.2, 2.2), 9.2, (pearlm, coral), d + 2, 26, 15, M("bd_line", "#4FF0E6", e=1.))
    bubbles(d, T.end, (0, 0, 1.1), 90, a2, (2.5, 9.5), (1.4, 3.4), (.08, .3), 5, 70)
    aura.alive("sirencall", s.aura, d, T.end, d + 16)
    s.finale(front=9, halo=.22, back=900, key=11000, soft=2200, flash_=.15)
    keys(S.front.data, "specular_factor", [(d - 1, .03, "const")])  # the shell would mirror it
    s.confetti(T.wide, 70)
    s.cameras(open_=lambda u, k: (at(3.4 - .8 * u, -10.2 - .8 * u, 2.2 + .4 * u), at(0, 0, 2.4 + 1.1 * u), 30, mix(-3, 1, u)), hero=s.cam_hero(-20, 18, 13.0, .4, 40), drop=s.cam_drop(4.4, 8.8, 0, 3.8, 27, -1.2), wide=s.cam_wide(6.4, 3.0))


def implode(f0, f1, to, mats, n, r=(4, 9), seed=0, size_=(.03, .09), me=None):
    """Everything is pulled in. The nearer it comes, the faster and longer it gets."""
    rnd = random.Random(seed)
    from kit import splinter
    for i in range(n):
        o = spawn("pulled", me or splinter(), mats[i % len(mats)], 1)[0]
        a, b, R = rnd.uniform(0, TAU), rnd.uniform(-.6, 1.2), rnd.uniform(*r)
        p = V(to) + V((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b) * .75, math.sin(b))) * R
        k0 = rnd.randint(f0, max(f0, f1 - 16))
        k1, w, tw = k0 + rnd.randint(13, 18), rnd.uniform(*size_), rnd.uniform(.6, 1.4)

        def fn(k, p=p, k0=k0, k1=k1, w=w, tw=tw):
            u = clamp((k - k0) / (k1 - k0))
            q = Matrix.Rotation(tw * u * u, 4, V((0, .6, 1)).normalized()) @ (p - V(to))
            q2 = Matrix.Rotation(tw * (u + .05) ** 2, 4, V((0, .6, 1)).normalized()) @ (p - V(to))
            x, y = V(to) + q * (1 - u ** 2.4), V(to) + q2 * (1 - min(1, u + .05) ** 2.4)
            t = (y - x) if (y - x).length > 1e-5 else V((0, 0, 1))
            g = min(1, u * 5) * (1 - .55 * u)
            return Matrix.Translation(x) @ t.to_track_quat("Z", "Y").to_matrix().to_4x4() @ scl(w * g, w * g, w * g * (1.6 + 9 * u))
        bake(o, k0, k1, fn)
        show([o], k0, k1)


def black_sun(name, loc, R, f, spikes=72, parent=None, late=8):
    """The moon in front of the sun of auras.a_eclipse, in any size."""
    g = group(name, loc)
    g.parent = parent
    c1, c2, c3 = (MATS[n] for n in ("a_ec1", "a_ec2", "a_ec3"))
    rnd = random.Random(17)
    with under(g):
        cyl("moon", (0, -.12 * R, 0), R, .05, M("bd_moon", "#0A080A", .9), axis="y", seg=96, bev=0)
        ring("rim", (0, -.10 * R, 0), R * 1.01, R * .022, c2, (90, 0, 0), 128, 8)
        cor = group("CORONA")
        with under(cor):
            for i in range(spikes):
                a = 360 / spikes * i + rnd.uniform(-1, 1)
                L = R * (.13 + .52 * abs(math.sin(rad(a * 1.5 + 30))) ** 2 * rnd.uniform(.6, 1.1))
                o = prism("co", [(-.05 * R, 0), (.05 * R, 0), (rnd.uniform(-.035, .035) * R, L)], .02, c1 if i % 2 else c3, (math.sin(rad(a)) * R, 0, math.cos(rad(a)) * R), (0, a, 0), bev=0)
                k = f + rnd.randint(0, late)
                seq = [(k, (1, 1, .001), "back.o"), (k + 8, (1, 1, 1), "sine.io")]
                seq += [(q, (1, 1, 1 + rnd.uniform(-.28, .32)), "sine.io") for q in range(k + 14, k + 200, 9)]
                size(o, *seq)
    solid_all(g)
    return g, cor


def eclipse(s):
    S, C, T = s.S, s.C, s.T
    f, h, d = T.open, T.hero, T.drop
    c1, c2, blk = MATS["a_ec1"], MATS["a_ec2"], MATS["a_ecb"]
    # it swallows the light: bulb by bulb, lamp by lamp, everything goes into the lock
    k0 = T.turn + 1
    for o in S.bulbs + S.signbulbs:
        x = abs((o.matrix_world.translation if o in S.signbulbs else o.location).x)
        k = k0 + int(13 * (1 - x / 10))
        level(o, (k, S.bulb_rest, "expo.o"), (k + 2, 2.2, "quad.i"), (k + 5, .015, "const"))
    for i, k in ((0, k0), (4, k0 + 2), (1, k0 + 5), (3, k0 + 7), (2, k0 + 10)):
        r = S.lamps[i]
        S.aim(i, (k - 1, tuple(value(r["aim"], "location", j, k - 1) or r["aim"].location[j] for j in range(3)), "quad.i"), (k + 6, C.lock_at))
        S.spots((i,), (k, .3, "lin"), (k + 3, .55, "quad.i"), (k + 8, 0, "const"))
    s.dim(k0, .04, 17)
    for m in S.strips:
        glow(m, (k0, .25, "lin"), (k0 + 12, .01, "const"))
    implode(k0 - 2, f + 6, C.lock_at, [M("fx_ivory", "#FFE3B0", e=1.), c2, c1], 130, seed=1)
    hit(f - 2, .1)
    s.swing(f + 2, 16, 4, "sine.io")
    s.no_seam(f + 3)
    mouth = C.now((0, 0, .6), f + 20)
    implode(f + 4, f + 26, mouth, [c1, c2, blk], 70, (3, 8), 2)
    # out of the dark a red ring lights up
    fire_ = f + 24
    with incoll("RISING"):
        g, cor = black_sun("DARKSTAR", mouth, 1.25, fire_, 56, late=5)
    move(g, (f + 8, mouth + V((0, 0, .2)), "sine.io"), (fire_, mouth + V((0, .3, 2.9)), "sine.io"), (h, mouth + V((0, .3, 3.2))))
    size(g, (f + 8, .001, "sine.io"), (fire_ - 2, .8, "back.o"), (fire_ + 8, 1.25))
    turn(cor, (fire_, (0, 0, 0), "lin"), (h, (0, 24, 0)))
    show(g, f + 8, h)
    show(cor, fire_, h, anew=True)
    rim_ = next(o for o in g.children if base(o) == "rim")
    show([rim_], fire_ - 1, h, anew=True)
    with incoll("LIGHTS"):
        red = lamp("LGT_Dark", "POINT", mouth + V((0, -1.0, 3.0)), "#FF3B4E", 0, None, .8, haze=2)
    power(red, (fire_ - 1, 0, "lin"), (fire_, 1500, "expo.o"), (fire_ + 12, 700, "const"), (h, 0))
    hit(fire_, .42, .8, .03)
    shock(fire_, mouth + V((0, -.2, 2.9)), light("fx_ec", "#FF3B4E", 2.2, shape="ring"), 7, 16, (90, 0, 0))
    s.rims(fire_, "#FF2F45", "#FF7A5A", 3600, 60, 2)
    s.gone(h)
    # the moon slides in front of the sun behind the microphone
    with incoll("SUN"):
        hot = M("bd_sunwhite", "#FFF3DC", e=1.)
        neon(hot)[0].default_value = 1.3
        disc_ = cyl("WHITESUN", HERO + V((0, 2.6, 0)), 2.35, .04, hot, axis="y", seg=96, bev=0)
        moon = cyl("MOON", HERO + V((0, 2.2, 0)), 2.42, .04, M("bd_moon", "#0A080A", .9), axis="y", seg=96, bev=0)
        shine_ = cyl("SUNGLOW", HERO + V((0, 2.75, 0)), 1., .001, light("fx_sunglow", "#FFD9A8", .75, 1.7, "disc"), seg=64, bev=0)
        shine_.rotation_euler, shine_.scale, shine_.color = (rad(90), 0, 0), (5.6, 5.6, 1), (0, 0, 0, 1)
    solid(disc_, moon)
    t0 = h + 26
    move(moon, (h, HERO + V((5.4, 2.2, 1.5)), "sine.io"), (t0, HERO + V((0, 2.2, 0))))
    level(shine_, (h, 1, "sine.i"), (t0, 0))
    show([disc_, shine_], h, t0 + 1)
    show([moon], h, t0 + 1)
    move(s.hero, (h, HERO + V((0, 0, -.7)), "sine.o"), (T.dark + 4, HERO + V((0, 0, .1))))
    turn(s.spin, (h, (0, 0, 70), "sine.o"), (t0 + 6, (0, 0, 0), "sine.io"), (T.dark + 4, (0, 0, -14)))
    gl = MATS["ec_gl"]
    glow(gl, (0, 1.35, "const"), (h, .02, "const"), (t0, .02, "lin"), (t0 + 1, 3, "expo.o"), (t0 + 14, 1.35))
    glow(MATS["ec_co"], (0, 1.35, "const"), (h, .02, "const"), (t0, .02, "lin"), (t0 + 1, 3, "expo.o"), (t0 + 14, 1.35))
    key = S.key
    power(key, (h - 1, 0, "lin"), (h + 1, 5200, "sine.io"), (t0 - 2, 500, "lin"), (t0 + 2, 6500, "const"))
    tint(key, (0, "#FFF0DC", "const"), (h, "#FFF0DC", "const"), (t0, "#FFC6C0", "const"), (T.dark + 5, "#FFF0DC", "const"))
    s.rims(h, "#FFE0C0", "#FFE0C0", 2600, 60, 1)
    s.rims(t0, "#FF2F45", "#FF5A4A", 5200, 60, 1)
    hit(t0, .45, .8, .03)
    shock(t0, HERO + V((0, -.5, 0)), MATS["fx_ec"], 7, 16, (90, 0, 0))
    aura.alive("eclipse", s.hero_aura, t0 - 1, T.dark + 3, t0 - 12)
    s.black(T.dark)
    # behind its lord the sun is black, and as high as the stage
    implode(T.dark + 2, d + 4, (0, -1.2, 5.4), [c1, blk], 80, (5, 12), 3)
    with incoll("BACKDROP"):
        big, cor = black_sun("ECLIPSE", (0, 8.5, 7.0), 5.0, d, 84, late=10)
    turn(cor, (d, (0, 0, 0), "lin"), (T.end, (0, 20, 0)))
    size(big, (d - 1, .9, "back.o"), (d + 14, 1))
    show(big, d - 1)
    aura.alive("eclipse", s.aura, d, T.end, d - 6)
    s.finale(front=14, halo=.42, back=1300, key=12000, soft=950, flash_=.2)
    s.confetti(T.wide, 70)
    s.cameras(open_=lambda u, k: (at(-3.0 + .9 * u, -10.4 - 1.0 * u, 1.6 + .2 * u), at(0, 0, 2.2 + 1.5 * smooth(u)), 29, mix(4, -2, u)), hero=s.cam_hero(-16, 14, 12.8, -.2, 40, 0))


ENDINGS.update(goldenhour=goldenhour, jadeserpent=jadeserpent, thornrose=thornrose, halcyon=halcyon, sirencall=sirencall, eclipse=eclipse)
