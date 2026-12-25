"""Endings: the keyboard case (ice, or white light that breaks into seven) and the covered drums (an earthquake, or no
weight at all)."""
from prizes import *
from prizes import _shape


# ================================================================ keyboard case
def frostkeys(s):
    S, C, T = s.S, s.C, s.T
    f, h, d = T.open, T.hero, T.drop
    ice, ice2, white = (MATS[n] for n in ("fk_ice", "fk_ice2", "fk_white"))
    rnd = random.Random(5)
    # frost creeps over the case
    recolor(C.mat["b_shell"], (DECIDE + 2, "#2C8C85", "sine.io"), (f + 6, "#A9DDF2"))
    recolor(C.mat["b_br"], (DECIDE + 2, "#E0A94A", "sine.io"), (f + 6, "#D5F1FF"))
    with incoll("ICE"), under(C.model):
        for i in range(44):
            q = rnd.uniform(0, 4.5 + 1.6)
            x, y, a = (q - 2.25, -.82, 180) if q < 4.5 else (2.27 * (1 if i % 2 else -1), q - 4.5 - .8, 90 * (1 if i % 2 else -1))
            out = (rnd.uniform(28, 95), 0, 0) if a == 180 else (0, a * rnd.uniform(.3, 1.05), 0)
            o = crystal("frost", (x, y, rnd.uniform(-.38, -.02)), rnd.uniform(.05, .12), rnd.uniform(.2, .62), (ice, ice2, white)[i % 3], out, 6, .5)
            sprout(o, DECIDE + 3 + rnd.randint(0, 20), 9)
    turn(C.lid, (f, (0, 0, 0), "back.o"), (f + 5, (-11, 0, 0), "sine.io"), (f + 10, (-13, 0, 0), "cubic.io"), (f + 31, (-113, 0, 0), "sine.io"), (f + 40, (-108, 0, 0)))
    hit(f, .16, .35)
    s.inside(f + 7, "#8FDCFF", 420)
    power(C.amber, (f, 60 * C.lit, "sine.io"), (f + 8, 8))  # on the frost it would burn a hole into the picture
    s.rims(f, "#7FD6FF", "#CFF3FF", 4600, 130, 12)
    S.colours(f + 12, "#BFEFFF", over=12)
    # cold air pours over the rim and spreads on the floor
    fog, mid = smoke("fx_fog", "#DFF5FF", .34, 2.3), C.now((0, 0, .1), f + 12)
    for i, o in enumerate(spawn("fog", puff_mesh(), fog, 46)):
        k, a, q = f + 3 + rnd.randint(0, 32), rnd.uniform(0, TAU), rnd.uniform(.8, 1.25)
        way = V((math.cos(a), math.sin(a), 0))
        p = mid + V((way.x * 2.2, way.y * .75, .1))
        low = V((p.x + way.x * 1.7, p.y + way.y * 1.7, MARK.z + .15))
        move(o, (k, p, "sine.o"), (k + 8, p + way * .6 + V((0, 0, .06)), "sine.i"), (k + 22, low, "sine.o"), (k + 46, low + way * 1.7))
        size(o, (k, .18 * q, "sine.io"), (k + 9, (.5 * q, .5 * q, .34 * q), "sine.io"), (k + 22, (.95 * q, .95 * q, .42 * q), "sine.io"), (k + 46, (1.6 * q, 1.6 * q, .5 * q)))
        level(o, (k, 0, "sine.io"), (k + 7, .9, "sine.io"), (k + 24, .75, "sine.io"), (k + 46, 0))
        show([o], k, min(k + 46, h))
    up = beam("ICEUP", mid, mid + V((0, .4, 10)), "#9FE4FF", 1.5, 3.4, .9)
    level(up, (f + 8, 0, "sine.io"), (f + 28, .8, "lin"), (h, 1))
    show([up], f, h)
    s.gone(h)
    # ice breaks out of the floor, and the keyboard rises in the middle of it
    move(s.hero, (h, HERO + V((0, 0, -4.8)), "cubic.o"), (h + 28, HERO + V((0, 0, -.1)), "sine.io"), (T.dark + 4, HERO + V((0, 0, .15))))
    turn(s.spin, (h, (0, 0, -50), "cubic.o"), (h + 32, (0, 0, -8), "sine.io"), (T.dark + 4, (0, 0, 10)))
    with incoll("ICE"):
        for i in range(30):
            a = -90 + 34 + (360 - 68) * i / 29
            r, hi = 3.0 + .8 * (i % 2) + rnd.uniform(-.2, .2), rnd.uniform(1.2, 3.6) * (1.15 if i % 2 else .8)
            p = MARK + V((math.cos(rad(a)) * r, math.sin(rad(a)) * r, -.1))
            o = crystal("spike", p, .24 + .09 * hi, hi, (ice2, ice, white)[i % 3], (-math.sin(rad(a)) * rnd.uniform(10, 24), math.cos(rad(a)) * rnd.uniform(10, 24), rnd.uniform(0, 60)), 6, .4)
            k = h + 1 + int(13 * abs(i - 14.5) / 14.5)
            sprout(o, k, 9)
            show([o], k, T.dark + 4, anew=True)
    for k in range(h + 1, h + 15, 3):
        hit(k, .07)
    sparks(h + 2, [MARK + V((x, .6, .2)) for x in (-3, -1, 1, 3)], [ice, white], 60, (0, -.1, 1), 50, (4, 10), (20, 40), (.05, .14), me=_shard(), tumble=True, floor=MARK.z, seed=2)
    aura.alive("frostkeys", s.hero_aura, h, T.dark + 3, h + 12)
    s.rims(h, "#5FC4F5", "#BFEBFF", 3600, 45, 1)
    power(S.key, (h - 1, value(S.key.data, "energy", 0, h - 1), "lin"), (h + 1, 3000, "const"))
    s.black(T.dark)
    # the explorer, frozen into a block. It cracks, and flies apart
    clear = M("fx_ice", "#BFE9FF", .07, 0, coat=1., alpha=.34)
    shine(clear, "#6FCBFF")
    glow(clear, (0, .12))
    with incoll("BLOCK"):
        block = crystal("BLOCK", MARK + V((0, 0, .05)), 3.5, 9.2, clear, (0, 0, 12), 7, .2)
        rime = grow_curve("SPLIT", [tuple(MARK + V(p)) for p in ((-1.2, -3.2, 1.0), (-.5, -3.3, 2.4), (-.9, -3.3, 3.4), (.2, -3.3, 4.4), (-.2, -3.2, 5.6), (.7, -3.0, 6.6))], [.02, .05, .03], M("fx_split", "#F2FCFF", e=1.), 2)
    ready([clear])
    show([block], T.dark + 3, d)
    show([rime], T.dark + 6, d)
    grow(rime, (T.dark + 6, 0, "expo.i"), (d - 1, 1))
    show(s.stand, T.dark + 3, None, anew=True)
    with incoll("LIGHTS"):
        cold = lamp("LGT_Block", "POINT", MARK + V((0, -2.6, 3.4)), "#7FD6FF", 0, None, 1.)
        behind = lamp("LGT_BlockBack", "POINT", MARK + V((0, 2.6, 4.5)), "#BFEFFF", 0, None, 1.)
    power(cold, (T.dark + 3, 0, "sine.io"), (d - 2, 160, "lin"), (d, 700, "expo.o"), (d + 16, 0))
    power(behind, (T.dark + 3, 0, "sine.io"), (d - 2, 420, "lin"), (d, 900, "expo.o"), (d + 16, 0))
    skin = [MARK + V((math.cos(a) * 3.1, math.sin(a) * 3.1, z)) for z in (1, 2.6, 4.2, 5.8, 7.4) for a in [TAU * i / 9 + z for i in range(9)]]
    sparks(d, skin, [ice, ice2, white], 150, (0, -.45, .35), 115, (4, 13), (28, 54), (.12, .5), me=_shard(), tumble=True, g=-15, drag=.5, floor=MARK.z, seed=6, eye=at(4.1, -8.0, 0))
    puffs(d, MARK + V((0, 0, 1.5)), fog, 16, 5.0, 2.2, (.9, 2.0), (30, 50), .9, ring_=2.4)
    with incoll("BACKDROP"):  # a crown of ice over the whole stage
        for i in range(23):
            a = -86 + 172 * i / 22
            L = (6.6 if i % 2 else 9.4) * (1 - .22 * abs(a) / 86)
            m = M("bd_ice1", "#3E9FD8", e=1.) if i % 2 else M("bd_ice2", "#86D2F6", e=1.)
            neon(m)[0].default_value = .62 if i % 2 else .56
            o = crystal("crown", (math.sin(rad(a)) * 1.6, 2.1, 1.4 + math.cos(rad(a)) * 1.0), .40 if i % 2 else .58, L, m, (0, a, 0), 6, .5)
            sprout(o, d + 1 + int(abs(i - 11) * 1.2), 13)
    aura.alive("frostkeys", s.aura, d, T.end, d + 4)
    heat(s.player_mats, "#BFEFFF", (T.dark, .5, "const"), (d - 1, .5, "sine.o"), (d + 26, 0))
    snow = _shape("flakemesh", lambda: ico("x", (0, 0, 0), 1., None, sub=2))
    rain(d, T.end, (snow,), [M("fx_snow", "#F4FCFF", e=1.)], 170, (.7, 1.5), (.02, .055), now_=True, fade=14, name="SNOW", seed=7)
    s.finale(front=9, key=9000, halo=.45, flash_=.35)
    s.confetti(T.wide, 70)

    def above(u, k):
        v = smooth((k - f) / (h - f))
        return at(2.9 - 1.6 * v, -8.2 - .7 * v, 5.4 - 2.0 * v), at(0, 0, 1.75 + .7 * v), 32, mix(-4, 1, v)
    s.cameras(open_=above, hero=s.cam_hero(-20, 16, 13.4, 2.4, 40, -.25), drop=s.cam_drop(4.6, 8.4, -.2, 3.9, 27, -1.2), wide=s.cam_wide(6.4, 3.0))


def _shard():
    return _shape("shard", lambda: ico("x", (0, 0, 0), 1., None, (1, .75, .34), 1, jitter=.28, seed=3))


def prismatica(s):
    S, C, T = s.S, s.C, s.T
    f, h, d = T.open, T.hero, T.drop
    SP = items.SPEC
    # the stage goes dark. One white ray finds the lock
    s.black(T.turn + 5, 5)
    white = M("fx_white", "#FFFFFF", e=1.)
    bright([white], 2.6)
    k0, src, to = f - 9, V((-11, -5.5, 13.5)), C.lock_at.copy()
    with incoll("RAYS"):
        ray = lathe("RAY", [(.045, 0), (.045, 1)], white, seg=10)
        ray.matrix_world = Matrix.Translation(src) @ (to - src).to_track_quat("Z", "Y").to_matrix().to_4x4()
        veil = beam("RAYVEIL", src, to, "#FFFFFF", .14, .22, .55, 1.4)
    L = (to - src).length
    size(ray, (k0, (1, 1, .001), "lin"), (k0 + 3, (1, 1, L)))
    level(veil, (k0 + 2, 0, "lin"), (k0 + 5, 1))
    show([ray, veil], k0, h)
    glow(C.mat["b_seam"], (T.turn, 2, "lin"), (k0 + 2, .4, "lin"), (k0 + 4, 3, "lin"), (f, 5))
    paint(C.mat["b_seam"], (0, "#FFE3B0", "const"), (k0 + 3, "#FFFFFF", "const"))
    with incoll("LIGHTS"):
        spot_ = lamp("LGT_Ray", "POINT", to + V((-.7, -1.4, .9)), "#FFFFFF", 0, None, .3)
    power(spot_, (k0 + 2, 0, "lin"), (f - 1, 40, "lin"), (f + 5, 130, "lin"), (h - 1, 130, "const"), (h, 0))  # slowly: the third flash in a second would be one too many
    hit(k0 + 3, .10)
    sparks(k0 + 3, to, white, 26, (-.4, -1, .5), 70, (3, 8), (10, 20), (.012, .03), seed=1)
    # the lid flies open and the light comes out in its seven colours, one after the other
    s.swing(f, 9, 14)
    hit(f, .3, .28, .02)
    s.inside(f, "#FFFFFF", 90)
    p0 = C.now((0, 0, .12), f + 20)
    with incoll("RAYS"), incoll("RAYS"):
        for i, c in enumerate(SP):
            a, k = rad(90 + (3 - i) * 17.5), f + 3 + 4 * i
            q = p0 + V(((i - 3) * .56, 0, 0))
            b = beam(f"PB{i}", q, q + V((math.cos(a), .10, math.sin(a))) * 13, c, .20, 1.35, 1.5, 1.7)
            level(b, (k - 1, 0, "lin"), (k, 1.35, "expo.o"), (k + 10, .85, "lin"), (h, .9))
            show([b], k - 1, h)
            with incoll("LIGHTS"):
                lt = lamp(f"LGT_PB{i}", "POINT", q + V((0, -.5, 1.0)), c, 0, None, .4)
            power(lt, (k - 1, 0, "lin"), (k, 130, "expo.o"), (k + 10, 60, "lin"), (h - 1, 60, "const"), (h, 0))
            hit(k, .06)
            sparks(k, q, M(f"fx_sp{i}", c, e=1.), 12, (math.cos(a), -.1, math.sin(a)), 30, (5, 12), (12, 24), (.015, .035), g=-5, seed=i)
    s.gone(h)
    # the keytar comes in like a wheel and stops in front of its fan
    move(s.hero, (h, HERO + V((7.0, 1.0, -2.2)), "cubic.o"), (h + 24, HERO, "sine.io"), (T.dark + 4, HERO + V((0, 0, .18))))
    turn(s.spin, (h, (0, -900, 0), "cubic.o"), (h + 30, (0, 0, -12), "sine.io"), (T.dark + 4, (0, 0, 14)))
    aura.alive("prismatica", s.hero_aura, h, T.dark + 3, h + 14)
    for i in range(7):  # a light runs along its ribbon
        m = MATS[f"pr_s{i}"]
        glow(m, *[k for q in range(h, T.dark, 18) for k in pulse(q + 2 * i + 2, 2.6, 9, rest=1.0)])
    s.rims(h, SP[0], SP[4], 5200, 0, 1)
    power(S.key, (h - 1, 0, "lin"), (h + 1, 8200, "const"))
    power(S.front, (h - 1, 0, "lin"), (h + 1, 420, "const"))
    s.black(T.dark)
    # in the dark the seven colours come back one by one, from behind; together they are white
    show(s.stand, T.dark + 2, None, anew=True)
    with incoll("BACKDROP"):
        for i, c in enumerate(SP):
            a, k = rad(90 + (3 - i) * 19), T.dark + 2 + 2 * i
            q = V(((i - 3) * .5, 2.3, 2.0))
            b = beam(f"BB{i}", q, q + V((math.cos(a), 0, math.sin(a))) * 15, c, .5, 2.7, 1.25, 1.4)
            level(b, (k - 1, 0, "lin"), (k + 2, .42, "lin"), (d - 1, .45, "lin"), (d + 1, .8, "expo.o"), (d + 24, .42, "sine.io"), (T.end, .38))
            turn(b, (d, [math.degrees(v) for v in b.rotation_euler], "sine.io"), (T.end, [math.degrees(v) + (0, (i - 3) * 3.2, 0)[j] for j, v in enumerate(b.rotation_euler)]))
            show([b], k - 1)
            with incoll("LIGHTS"):
                lt = lamp(f"LGT_BB{i}", "SPOT", ((i - 3) * 2.6, 2.6, 8.5), c, 0, MARK + V((0, 0, 3.4)), .5, 50, haze=.4)
            power(lt, (k - 1, 0, "lin"), (k + 2, 1300, "lin"), (d, 2200, "expo.o"), (d + 22, 800))
    aura.alive("prismatica", s.aura, d, T.end, d + 1)
    s.finale(front=5, halo=.18, colors=(SP[0], SP[1], SP[3], SP[4], SP[6]), back=500, key=9500, flash_=.2)
    s.confetti(T.wide)
    s.cameras(open_=lambda u, k: (at(-2.2 + 1.0 * u, -10.6 - .5 * u, 1.5), at(0, 0, 3.5), 28, mix(3, -1, u)), hero=s.cam_hero(18, -18, 13.2, 0, 40))


# ================================================================ covered drums
def boulder(p, r, rock, core, seed):
    """Two halves of a stone with light in the crack, as in auras.a_stonequake."""
    g = group("BOULDER", p, [random.Random(seed).uniform(0, 90) for _ in range(3)])
    with under(g):
        ico("r", (0, 0, r * .22), r, rock, (1, 1, .62), 1, jitter=.16, seed=seed)
        ico("r", (0, 0, -r * .55), r * .86, rock, (1, 1, .5), 1, jitter=.16, seed=seed + 40)
        ico("c", (0, 0, -r * .18), r * .84, core, (1, 1, .3), 1)
    return g


def stonequake(s):
    S, C, T = s.S, s.C, s.T
    f, h, d = T.open, T.hero, T.drop
    g1, rock = MATS["a_sq1"], MATS["a_sqr"]
    calm_top(MATS["sq_hide"])
    crack, soil = M("fx_crack", "#B4E84A", e=1.), smoke("fx_soil", "#A8977C", .36)
    bright([crack], 2)
    # two more blows from below, then the floor breaks and the cloth is blown away
    for i, k in enumerate((f - 9, f - 4)):
        C.cover.more(C, (k, 1.1 + .3 * i, "kick"))
        hit(k, .22 + .1 * i, .2)
        cracks("CRACK", MARK.z + .02, 2.2, 3.66, 7, crack, k, 7, h, seed=i)
    C.cover.fly(f, h - f, "blast")
    show(C.sil, f)
    show(C.cover.high, f + 7, None, anew=True)
    C.throw([C.lock], f, (2.2, -8, 6), (420, 160, 300), 26)
    cracks("CRACK", MARK.z + .02, .4, 3.66, 13, crack, f, 8, h, seed=9)
    cracks("CRACK", 1.12, 3.9, 9.5, 16, crack, f + 2, 12, None, seed=10, thick=.07)
    hit(f, .7, 1.0, .035)
    hit(f + 9, .2)
    s.inside(f, "#D9FF8A", 500)
    s.rays(f, back_=2.2, grow_=1.35)
    s.rims(f, "#9CDB3A", "#E2C27A")
    puffs(f, MARK, soil, 26, 5.6, 1.6, (.9, 2.0), (34, 56), 1, True, ring_=2.2)
    shock(f, MARK + V((0, 0, .08)), light("fx_sq", "#B4E84A", 2.2, shape="ring"), 11, 18)
    sparks(f, [MARK + V((math.cos(a) * 2.6, math.sin(a) * 2.6, .1)) for a in [TAU * i / 10 for i in range(10)]], [rock], 70, (0, 0, 1), 48, (6, 15), (26, 46), (.08, .3), me=_shard(), tumble=True, g=-17, drag=.3, floor=MARK.z - .4, seed=4)
    s.gone(h)

    # the kit comes together stone by stone, each with its own blow
    def sort(n, p):
        if p.y > .2 and abs(p.x) > 1.:
            return "cymL" if p.x < 0 else "cymR"
        return "floor" if p.x > 1.05 else "snare" if p.x < -1.05 else "toms" if p.z > .45 else "kick"
    part = s.bundles(sort)
    plan = {"kick": (h + 5, (0, 0, -6), (0, -.2, -.35)), "floor": (h + 12, (5, 0, 6), (1.5, -.3, -.3)), "snare": (h + 17, (-5, 0, 6), (-1.4, -.4, 0)),
            "toms": (h + 23, (0, 0, 7), (0, 0, .9)), "cymL": (h + 29, (-7, 0, 3), (-1.35, .4, 1.6)), "cymR": (h + 33, (7, 0, 3), (1.4, .4, 1.8))}
    for i, (n, (k, off, p)) in enumerate(plan.items()):
        g, off = part[n], V(off)

        def fn(q, k=k, off=off, i=i):
            u = clamp((q - k + 9) / 9)
            back = .06 * math.exp(-(q - k) / 3) * math.cos((q - k) * 1.2) if q >= k else 0
            return Matrix.Translation(off * (1 - u ** 2.2) + V((0, 0, back))) @ rot(*[(60, -90, 70)[j] * (1 - u) * (1 if i % 2 else -1) for j in range(3)])
        bake(g, k - 10, k + 14, fn, scale=False)
        show(g, k - 9, T.dark + 2, anew=True)
        w = s.on_tool(p)
        hit(k, .17 if n != "kick" else .3, .12)
        sparks(k, w + V((0, -.6, 0)), [rock, crack], 22, (0, -.6, .7), 85, (3, 9), (14, 28), (.04, .13), me=_shard(), tumble=True, seed=30 + i)
        puffs(k, w, soil, 6, 1.5, .4, (.35, .8), (16, 26), .7)
    fire_ = h + 41
    gl = MATS["sq_gl"]
    glow(gl, (0, 1.35, "const"), (h, .03, "const"), (fire_ - 1, .03, "lin"), (fire_, 4, "expo.o"), (fire_ + 14, 1.35, "const"))
    hit(fire_, .3, .55, .02)
    shock(fire_, HERO + V((0, -.8, -.2)), MATS["fx_sq"], 6.5, 15, (90, 0, 0))
    move(s.hero, (h, HERO, "sine.io"), (T.dark + 4, HERO + V((0, 0, .1))))
    turn(s.spin, (h, (0, 0, -16), "sine.io"), (T.dark + 4, (0, 0, 6)))
    aura.alive("stonequake", s.hero_aura, fire_, T.dark + 3, fire_)
    s.rims(h, "#9CDB3A", "#F0D79A", 5600, 70, 1)
    s.black(T.dark)
    # the warrior falls from the sky with his drums
    show(s.stand, d - 4, None, anew=True)
    move(s.stand, (d - 5, MARK + V((0, 0, 17)), "quad.i"), (d, MARK, "lin"))
    aura.alive("stonequake", s.aura, d, T.end, d + 3)
    cracks("CRACK", 1.12, 3.0, 11, 24, crack, d, 10, None, seed=21, thick=.09)
    hit(d, .9, 0, .03)
    hit(d + 11, .22)
    puffs(d, MARK, soil, 30, 6.8, 1.8, (1.0, 2.4), (40, 64), 1, True, ring_=2.4)
    sparks(d, [MARK + V((math.cos(a) * 3.8, math.sin(a) * 3.8, -.3)) for a in [TAU * i / 14 for i in range(14)]], [rock], 90, (0, 0, 1), 46, (7, 17), (30, 54), (.1, .4), me=_shard(), tumble=True, g=-17, drag=.3, floor=1.1, seed=8)
    rnd = random.Random(3)
    with incoll("BACKDROP"):  # stones of the stage itself rise
        for i in range(16):
            x = (-1 if i % 2 else 1) * rnd.uniform(4.3, 9.2)
            p = V((x, rnd.uniform(-3.4, 1.6), .6))
            up, r = rnd.uniform(1.6, 8.0), rnd.uniform(.3, .95)
            g = boulder(p, r, rock, g1, i + 60)
            solid_all(g)
            r0, k0, w = g.matrix_basis.to_3x3().to_4x4(), d + rnd.randint(3, 16), rnd.uniform(-.7, .7)
            bake(g, k0, T.end, lambda q, p=p, up=up, r0=r0, k0=k0, w=w: Matrix.Translation(p + V((0, 0, up * (1 - (1 - clamp((q - k0) / 46)) ** 3) + .16 * math.sin((q - k0) * .07 + w * 9)))) @ rot(w * (q - k0) * .9, w * (q - k0) * .6, w * (q - k0)) @ r0, 2, scale=False)
            show(g, k0)
    s.finale(front=8, halo=.45, key=7000, soft=900)
    s.confetti(T.wide, 90)
    s.cameras(hero=s.cam_hero(-14, 14, 12.4, .9, 40, -.1))


def ringfall(s):
    S, C, T = s.S, s.C, s.T
    f, h, d = T.open, T.hero, T.drop
    v, v2, g = MATS["a_rf1"], MATS["a_rf2"], MATS["a_rf3"]
    rnd = random.Random(6)
    # night falls, and nothing has weight any more
    s.dim(T.turn + 3, .16, 14)
    st = _shape("starmesh4", lambda: star("x", (0, 0, 0), 1., None, 4, .16, .02))
    with incoll("STARS"):
        for i, o in enumerate(spawn("star", st, g, 60) + spawn("star", st, v2, 80)):
            p, q, a = V((rnd.uniform(-15, 15), rnd.uniform(2.2, 2.7) if i % 5 else rnd.uniform(-3, 2), rnd.uniform(1.8, 13))), rnd.uniform(.03, .13), rnd.uniform(0, 9)
            k0 = f - 12 + rnd.randint(0, 34)
            bake(o, k0, T.end, lambda k, p=p, q=q, a=a, k0=k0: Matrix.Translation(p + V((.25 * math.sin(k * .012 + a), 0, .012 * (k - k0)))) @ scl(max(.001, q * clamp((k - k0) / 9) * (.6 + .4 * math.sin(k * .11 + a * 7)))), 3)
            show([o], k0)
    C.cover.fly(f, h - f, "float")
    show(C.sil, f)
    show(C.cover.high, f + 19, None, anew=True)
    r1 = C.lock.matrix_basis.copy()
    bake(C.lock, f, h, lambda k: Matrix.Translation((0, -1.1 * smooth((k - f) / 40), 2.6 * smooth((k - f) / 50))) @ r1 @ rot(-70 * smooth((k - f) / 45), 150 * smooth((k - f) / 45), 0), scale=False)
    hit(f, .16, .45, .02)
    shock(f, MARK + V((0, 0, .1)), light("fx_rf", "#A07CFF", 2.2, shape="ring"), 10, 34)
    s.inside(f + 4, "#B79CFF", 420)
    s.rims(f, "#8A63FF", "#FFD9A0", 4200, 90, 14)
    S.colours(f + 14, "#A07CFF", "#6F8CFF", over=14)
    for o in C.sil:  # the drums drift apart
        if o.parent != C.model:
            continue
        r0, a, b = o.matrix_basis.copy(), rnd.uniform(-1, 1), rnd.uniform(.3, 1.)
        bake(o, f, h, lambda k, r0=r0, a=a, b=b, o=o: Matrix.Translation((0, 0, b * 1.1 * smooth((k - f) / 45))) @ around(r0.translation, rot(9 * a * (k - f) / 45, 12 * b * (k - f) / 45, 0)) @ r0, 3, scale=False)
    with incoll("RING"):  # the golden ring that held the cloth opens around them
        big = ring("SATURN", (0, 0, 0), 1., .035, M("fx_ringgold", "#FFC05A", e=1.), seg=96, rseg=8)
    solid(big)
    bake(big, f, h, lambda k: Matrix.Translation(MARK + V((0, .1, 1.4 + .5 * smooth((k - f) / 40)))) @ rot(20 * smooth((k - f) / 30), 14 * smooth((k - f) / 30), 0) @ scl(mix(2.0, 3.7, 1 - (1 - clamp((k - f) / 36)) ** 3)))
    show([big], f, h)
    s.gone(h)

    # the kit comes together on orbits
    count = {}

    def sort(n, p):
        count[n] = count.get(n, 0) + 1
        return f"{n}{count[n]}"
    part = s.bundles(sort)
    order = sorted(part, key=lambda n: (n[:4] == "aste", n[:3] == "cym", n[:4] == "moon", n))
    for i, n in enumerate(order):
        k, a0, r = h + 8 + int(2.9 * i), rnd.uniform(0, TAU), 8.5 + 1.5 * (i % 3)

        def fn(q, k=k, a0=a0, r=r, i=i):
            u = 1 - (1 - clamp((q - h) / (k - h + 10))) ** 2.6
            a = a0 + (1 - u) * 5.2 * (1 if i % 2 else -1)
            R = r * (1 - u)
            return Matrix.Translation((math.cos(a) * R, math.sin(a) * R * .55, math.sin(a + 1) * R * .32)) @ rot(0, 0, 200 * (1 - u) * (1 if i % 2 else -1)) @ scl(mix(.45, 1, u))
        bake(part[n], h, k + 12, fn)
        if n[:4] != "aste":
            hit(k + 6, .05)
            shock(k + 6, HERO + V((0, -.4, 0)), MATS["fx_rf"], 3.2 + .3 * i, 16, (78, 10 * (i % 3) - 10, 0), .35)
    move(s.hero, (h, HERO + V((0, 0, -.2)), "sine.io"), (T.dark + 4, HERO + V((0, 0, .25))))
    turn(s.spin, (h, (0, 0, 24), "sine.io"), (T.dark + 4, (0, 0, -14)))
    aura.alive("ringfall", s.hero_aura, h + 16, T.dark + 3, h + 16)
    s.rims(h, "#8A63FF", "#FFD9A0", 5200, 40, 1)
    power(S.key, (h - 1, value(S.key.data, "energy", 0, h - 1), "lin"), (h + 1, 8000, "const"))
    s.black(T.dark)
    # a planet rises behind the stage, and the astronaut comes down slowly
    aura.alive("ringfall", s.aura, d, T.end, d + 6)
    z = s.top
    lift = 4.6
    turn(s.player, (d - 1, (0, 12, 40), "sine.o"), (d + 58, (0, 0, 0)))
    move(s.player, (d - 1, (0, 0, z + lift), "sine.o"), (d + 58, (0, 0, z), "sine.io"), (d + 80, (0, 0, z + .16), "sine.io"), (T.end, (0, 0, z + .02)))
    with incoll("BACKDROP"):
        pg = group("PLANET", (0, 12.5, 2))
        with under(pg):
            body = M("bd_planet", "#D9775A", .8, noise=.4, nscale=.35)
            shine(body, "#D9775A")
            glow(body, (0, .16))
            ball("planet", (0, 0, 0), 5.6, body, seg=64)
            tilt = group("tilt", (0, 0, 0), (-14, 12, 0))
            with under(tilt):
                gold = M("bd_ring", "#E8B65A", .4, .6)
                shine(gold, "#FFD08A")
                glow(gold, (0, .35))
                ring("r1", (0, 0, 0), 8.3, .95, gold, seg=128, rseg=6, flat=.03)
                ring("r2", (0, 0, 0), 10.0, .34, gold, seg=128, rseg=6, flat=.05)
        solid_all(pg)
        move(pg, (d - 4, (0, 12.5, -1.5), "sine.o"), (d + 64, (0, 12.5, 6.6), "sine.io"), (T.end, (0, 12.5, 7.0)))
        turn(pg, (d - 4, (0, 0, 0), "lin"), (T.end, (0, 0, 24)))
        show(pg, d - 4)
    with incoll("LIGHTS"):
        sunlight = lamp("LGT_Planet", "SPOT", (-15, 2, 15), "#FFE3C0", 0, (0, 12.5, 6), 1., 70, haze=0)
    power(sunlight, (d - 2, 0, "lin"), (d + 8, 10500))
    s.finale(front=10, halo=.22, back=1300, key=9000)
    s.confetti(T.wide, 70)
    s.cameras(open_=lambda u, k: (at(3.0 - .8 * u, -10.8 - .8 * u, 1.2 + .5 * u), at(0, 0, 2.6 + 1.0 * u), 29, mix(4, -3, u)), hero=s.cam_hero(24, -20, 12.8, .5, 40), drop=s.cam_beside(lift, 59, -3.0, 12.2, 3.6, 3.3))


ENDINGS.update(frostkeys=frostkeys, prismatica=prismatica, stonequake=stonequake, ringfall=ringfall)
