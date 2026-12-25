from lib import *
import items

STATUE = False      # True when the aura wraps a statue that stands on a plinth

"""Every aura has its own shape language. W, H = half width / half height of what it wraps.
Origin = centre of the subject. ground = z of the floor (for statues), None = floating."""


def place(ax, W, H, a, k=1.):
    """Point on the ellipse around the subject, a in degrees, 0 = right, 90 = top."""
    return Vector((math.cos(rad(a)) * W * k, 0, math.sin(rad(a)) * H * k))


def flame(n, base, h, w, mat, lean=0., seed=0):
    r = random.Random(seed)
    s = r.choice((-1, 1))
    pts = [(0, 0, 0), (s * w * .35 + lean * .2, 0, h * .3), (-s * w * .3 + lean * .5, 0, h * .62), (s * w * .25 + lean, 0, h)]
    return tube(n, [Vector(base) + Vector(p) for p in pts], [w * .25, w * .62, w * .34, .004], mat, 7, 5, flat=.55, smooth=30)


def a_forgefire(W, H):
    o = M("a_ff1", "#FF6A1F", e=1., alpha=.9)
    m = M("a_ff2", "#FF9A3D", e=1.)
    i = M("a_ff3", "#FFD98A", e=1.)
    r = random.Random(2)
    n = 15
    for k in range(n):
        t = k / (n - 1)
        x = (t * 2 - 1) * W * 1.32
        edge = abs(t - .5) * 2
        z = -H * (1.04 - .5 * edge ** 2)
        h = H * (1.0 + .75 * max(0, math.cos((t - .5) * math.pi)) ** .6) * r.uniform(.72, 1.12)
        q = .95 + .1 * (k % 2)
        w = .52 * r.uniform(.8, 1.15)
        flame("fl", (x, q, z), h, w, o, -x * .12, k)
        flame("fl", (x * .97, q - .14, z - .02), h * .7, w * .66, m, -x * .1, k)
        flame("fl", (x * .94, q - .26, z - .04), h * .42, w * .4, i, -x * .06, k)
    for k in range(38):                         # embers
        p = Vector((r.uniform(-1.35, 1.35) * W, r.uniform(-.5, .8), r.uniform(-.6, 1.3) * H))
        if abs(p.x) < W * .8 and p.z < H * .95:
            p.x = math.copysign(W * r.uniform(1.0, 1.45), p.x)
        box("em", p, (.055,) * 3 if k % 3 else (.095,) * 3, i if k % 2 else m, (r.uniform(0, 90), r.uniform(0, 90), 0), bev=0)


def bolt(p0, p1, w, mat, seed=0, n=7, amp=.22, branch=None):
    r = random.Random(seed)
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    side = Vector((-d.z, 0, d.x)).normalized()
    L = d.length
    pts = [p0]
    for i in range(1, n):
        t = i / n
        pts.append(p0 + d * (t + r.uniform(-.04, .04)) + side * ((-1) ** i) * r.uniform(.5, 1.) * amp * L * .35 + Vector((0, r.uniform(-.1, .1), 0)))
    pts.append(p1)
    tube("bolt", pts, [w, w * .9, w * .6, .006], mat, 4, curve=False, smooth=0)
    if branch:
        for q in (2, 4):
            e = pts[q] + (side * r.choice((-1, 1)) * .6 + d.normalized() * .5) * L * .22
            tube("br", [pts[q], (pts[q] + e) / 2 + side * .08, e], [w * .5, w * .4, .004], mat, 4, curve=False, smooth=0)


def a_stormsplit(W, H):
    b = M("a_st1", "#5CC8FF", e=1.)
    c = M("a_st2", "#EFFBFF", e=1.)
    d = M("a_st3", "#2F8FE6", e=1., alpha=.85)
    for i, (a0, a1, k0, k1, y) in enumerate(((118, 172, 1.3, 1.24, .3), (60, 10, 1.3, 1.26, .3), (205, 252, 1.25, 1.22, .2), (-25, -70, 1.25, 1.22, .2), (100, 140, 1.42, 1.5, .6), (80, 42, 1.42, 1.5, .6), (190, 160, 1.55, 1.4, .7), (-12, 22, 1.55, 1.4, .7))):
        p, q = place(0, W, H, a0, k0), place(0, W, H, a1, k1)
        p.y = q.y = y
        bolt(p, q, .1 if i < 4 else .06, b if i < 4 else d, i + 3, 8, .3, True)
        if i < 4:
            p.y = q.y = y - .06
            bolt(p, q, .045, c, i + 3, 8, .3)
    for i, s in enumerate((-1, 1)):             # strikes from above and to the ground
        bolt((s * W * .9, .5, H * 1.45), (s * W * 1.2, .3, H * .5), .09, b, 30 + i, 6, .3, True)
        bolt((s * W * 1.1, .3, -H * .45), (s * W * .75, .3, -H * 1.3), .09, b, 40 + i, 6, .3, True)
    r = random.Random(5)
    for i in range(22):
        a = r.uniform(0, 360)
        p = place(0, W, H, a, r.uniform(1.12, 1.5))
        star("sp", (p.x, r.uniform(-.2, .5), p.z), r.uniform(.06, .14), c if i % 2 else b, 4, .18, .02, (0, r.uniform(0, 90), 0))


def flake(loc, s, mat, rot):
    g = group("flake", loc, rot)
    with under(g):
        for k in range(6):
            h = group("arm", (0, 0, 0), (0, 60 * k, 0))
            with under(h):
                box("a", (0, 0, s * .5), (s * .1, .035, s), mat, bev=0)
                for q in (-1, 1):
                    box("b", (q * s * .14, 0, s * .66), (s * .08, .035, s * .36), mat, (0, q * 50, 0), bev=0)


def a_frostkeys(W, H):
    g = M("a_fk1", "#BDEFFF", e=1.)
    w = M("a_fk2", "#F6FDFF", e=1.)
    ic = M("a_fk3", "#7FCBF2", e=1., alpha=.8)
    r = random.Random(7)
    # crown of ice spikes fanning out behind
    n = 25
    for i in range(n):
        a = 4 + 172 * i / (n - 1)
        L = (1.1 if i % 2 else 1.75) * r.uniform(.85, 1.1)
        p = Vector((math.cos(rad(a)) * W * .92, .95, math.sin(rad(a)) * max(H, 1.) * .95 - .25))
        crystal("sp", p, .11 if i % 2 else .16, L, ic if i % 2 else g, (0, 90 - a, 0), 6, .5)
    for i, (x, z, s) in enumerate(((-1.12, 1.55, .42), (1.1, 1.75, .5), (-1.3, -.9, .34), (1.28, -.95, .4), (-.25, 2.05, .26), (.55, 1.35, .2), (-.75, -1.5, .22), (.5, -1.65, .28), (-1.42, .4, .24), (1.45, .5, .22))):
        if STATUE:
            if z < -.95:
                continue
            z, x = z * .72, x * 1.45
        flake((x * W, -.3 if abs(x) > .9 else .4, z * max(H, 1.)), s, w if i % 2 == 0 else g, (0, 20 * i, 18 if i % 2 else -18))
    for i in range(40):
        p = place(0, W, max(H, 1.2), r.uniform(0, 360), r.uniform(1.05, 1.5))
        ico("dot", (p.x, r.uniform(-.4, .5), p.z), r.uniform(.02, .055), w, sub=1)


def a_prismatica(W, H):
    r = random.Random(1)
    # white ray in, spectrum fan out
    n = 7
    for i, c in enumerate(items.SPEC):
        m = M(f"a_pr{i}", c, e=1., alpha=.92, fade=(1.1, 3.25))
        m2 = M(f"a_prb{i}", c, e=1., alpha=.85, fade=(.9, 2.35))
        a0, a1 = 14 + 22 * i, 14 + 22 * (i + 1) - 5
        L = 3.0 + .3 * math.sin(i * 1.3)
        prism("beam", [(0, 0), (math.cos(rad(a0)) * L, math.sin(rad(a0)) * L), (math.cos(rad(a1)) * L, math.sin(rad(a1)) * L)], .03, m, (0, 1.0 + i * .02, -.5), bev=0)
        a0, a1 = 196 + 22 * i, 196 + 22 * (i + 1) - 9
        L = 2.1 + .25 * math.cos(i * 1.9)
        prism("beam", [(0, 0), (math.cos(rad(a0)) * L, math.sin(rad(a0)) * L), (math.cos(rad(a1)) * L, math.sin(rad(a1)) * L)], .03, m2, (0, 1.2 + i * .02, -.2), bev=0)
    w = M("a_prw", "#FFFFFF", e=1.)
    for i in range(20):
        a = 18 * i + r.uniform(-6, 6)
        k = r.uniform(2.0, 2.75)
        s = r.uniform(.07, .19)
        m = M(f"a_prt{i % 7}", items.SPEC[i % 7], e=1.)
        g = group("t", (math.cos(rad(a)) * k, r.uniform(-.4, .4), math.sin(rad(a)) * k), (0, r.uniform(0, 120), r.uniform(-30, 30)))
        with under(g):
            if i % 3 == 0:
                P = [(-s, 0, -s * .7), (s, 0, -s * .7), (0, 0, s)]
                tube("tri", P, .022, w, 5, closed=True, curve=False)
            else:
                prism("tri", [(-s, -s * .7), (s, -s * .7), (0, s)], .05, m, bev=0)


def a_stonequake(W, H):
    g1 = M("a_sq1", "#B4E84A", e=1.)
    g2 = M("a_sq2", "#E9FFB5", e=1.)
    rk = M("a_sqr", "#6E685D", .9, noise=.3, nscale=5)
    r = random.Random(12)
    # shock rings on the ground, broken like fault lines
    for q, (k, rr) in enumerate(((1.12, .045), (1.36, .035), (1.6, .022))):
        for s in range(9):
            a0 = 40 * s + q * 13
            sp = r.uniform(24, 36)
            pts = [(math.cos(rad(a0 + sp * j / 5)) * W * k * (1 + .035 * (-1) ** j), math.sin(rad(a0 + sp * j / 5)) * W * k * .8 * (1 + .035 * (-1) ** j), 0) for j in range(6)]
            tube("shock", pts, [.004, rr, rr, .004], g1 if q else g2, 6, curve=False, loc=(0, .1, -H * 1.02))
    # floating boulders split by light
    for i in range(15):
        a = -28 + 236 * i / 14
        k = 1.2 + .2 * (i % 3) * .6
        s = r.uniform(.16, .36) * (1.1 if i % 4 == 0 else .8)
        p = place(0, W, H, a, k)
        g = group("bo", (p.x, r.uniform(-.2, .5), p.z), [r.uniform(0, 90) for _ in range(3)])
        with under(g):
            ico("r", (0, 0, s * .22), s, rk, (1, 1, .62), 1, jitter=.16, seed=i)
            ico("r", (0, 0, -s * .55), s * .86, rk, (1, 1, .5), 1, jitter=.16, seed=i + 40)
            ico("c", (0, 0, -s * .18), s * .84, g1, (1, 1, .3), 1)
    for i in range(24):                         # dust lifting straight up
        x = r.uniform(-1.4, 1.4) * W
        z = r.uniform(-1., .9) * H
        box("ln", (x, .7, z), (.026, .026, r.uniform(.18, .6)), g1, bev=0)


def a_ringfall(W, H):
    v = M("a_rf1", "#A07CFF", e=1.)
    v2 = M("a_rf2", "#D3C2FF", e=1.)
    g = M("a_rf3", "#FFE3B0", e=1.)
    pl = [M("a_rfp1", "#D9775A", .5, noise=.25, nscale=3), M("a_rfp2", "#5AA7C9", .4, noise=.25, nscale=3), M("a_rfp3", "#E3C07A", .5, noise=.2, nscale=2)]
    k = max(W, H * 1.05)
    for i, (rr, rot, m, w) in enumerate(((1.22, (18, 24, 0), v, .03), (1.36, (14, -28, 0), v2, .022), (1.5, (82, 0, 12), v, .018))):
        ring("orb", (0, .25, 0), k * rr, w, m, rot, 96, 6)
        q = group("o", (0, .25, 0), rot)
        with under(q):
            for j, a in enumerate((200 + 40 * i, 20 + 50 * i)):
                R_ = k * rr
                s = (.24, .15)[j]
                ball("pl", (math.cos(rad(a)) * R_, math.sin(rad(a)) * R_, 0), s, pl[(i + j) % 3])
                if j == 0:
                    ring("plr", (math.cos(rad(a)) * R_, math.sin(rad(a)) * R_, 0), s * 1.6, .035, g, (24, 10, 0), 32, 6, .3)
            tube("trail", [(math.cos(rad(a)) * k * rr, math.sin(rad(a)) * k * rr, 0) for a in range(120 + 40 * i, 201 + 40 * i, 8)], [.003, .05, .09], g, 8, curve=False)
    r = random.Random(3)
    for i in range(30):
        p = place(0, k, k, r.uniform(0, 360), r.uniform(1.0, 1.55))
        star("s", (p.x, r.uniform(.2, .9), p.z), r.uniform(.05, .17), g if i % 3 == 0 else v2, 4, .16, .02)


def note(loc, s, mat, rot=(0, 0, 0), double=False):
    g = group("note", loc, rot, s)
    with under(g):
        ico("h", (0, 0, 0), .2, mat, (1.2, .5, .85), 2, (0, -20, 0), smooth=60)
        box("st", (.2, 0, .42), (.06, .07, .85), mat, bev=.01)
        if double:
            ico("h", (.62, 0, .1), .2, mat, (1.2, .5, .85), 2, (0, -20, 0), smooth=60)
            box("st", (.82, 0, .52), (.06, .07, .85), mat, bev=.01)
            box("bm", (.51, 0, .89), (.68, .07, .16), mat, (0, -9, 0), bev=.01)
        else:
            tube("fl", [(.2, 0, .84), (.36, 0, .66), (.46, 0, .46), (.38, 0, .26)], [.09, .07, .05, .01], mat, 6, flat=.5)


def ribbon(n, pts, w, th, mat, sub=6):
    return tube(n, pts, w, mat, 8, sub, flat=th, smooth=60)


def a_goldenhour(W, H):
    g = M("a_gh1", "#FFC94D", e=1.)
    g2 = M("a_gh2", "#FFF0C2", e=1.)
    g3 = M("a_gh3", "#FFA62E", e=1., alpha=.85)
    # low sun behind, then a ribbon of melody spiralling out of the bell
    cyl("sun", (0, 1.7, -.15), 1.55, .02, M("a_ghs", "#FFB53A", e=1., alpha=.34), axis="y", seg=64, bev=0)
    for i in range(6):                          # sun bands
        z = -.55 - i * .2
        ww = 2 * math.sqrt(max(.02, 1.55 ** 2 - (z + .15) ** 2))
        box("band", (0, 1.66, z), (ww, .01, .085 - .008 * i), M("a_ghs2", "#FFD98A", e=1., alpha=.55), bev=0)
    k = W * 1.38
    for q, (m, ph, wd) in enumerate(((g, 20, .13), (g3, 200, .085))):
        pts, ws = [], []
        for j in range(30):
            t = j / 29
            a = ph + 640 * t
            ws.append(wd * (.62 + .38 * math.sin(rad(a))) * min(1, 6 * t, 6 * (1 - t)) + .003)
            rr = k * (.8 + .35 * math.sin(math.pi * t))
            pts.append((math.cos(rad(a)) * rr, math.sin(rad(a)) * rr * .8, -H * 1.0 + 2.15 * H * t))
        ribbon("rib", pts, ws, .22, m, 5)
    for i, (x, z, s, d) in enumerate(((1.5, .95, .52, True), (-1.62, .55, .46, False), (1.75, -.2, .4, False), (-1.45, -.75, .5, True), (.75, 1.3, .38, False), (-.95, 1.28, .34, False))):
        note((x * W, -.35, z * H), s, g2 if i % 2 else g, (0, 12 * (-1) ** i, 0), d)
    r = random.Random(4)
    for i in range(40):
        p = place(0, W * 1.3, H, r.uniform(0, 360), r.uniform(.9, 1.45))
        ico("d", (p.x, r.uniform(-.4, .6), p.z), r.uniform(.02, .05), g2, sub=1)


def a_jadeserpent(W, H):
    g = M("a_js1", "#2FE6A0", e=1., alpha=.72, boost=4)
    g2 = M("a_js2", "#D2FFE9", e=1.)
    g3 = M("a_js3", "#14B87C", e=1.)
    k = W * 1.36
    pts = []
    N = 44
    for j in range(N):
        t = j / (N - 1)
        a = -500 + 700 * t
        rr = k * (1.2 - .1 * t)
        u = max(0, (t - .6) / .4)
        pts.append(Vector((math.cos(rad(a)) * rr, math.sin(rad(a)) * rr * .82 + .1, -H * 1.04 + .28 * t + 1.95 * H * u ** 1.15)))
    rads = [.01, .09, .15, .18, .19, .2, .2, .19, .17]
    tube("spirit", pts, rads, g, 10, 5, smooth=60)
    P = cr(pts, 5)
    RR = lerpl(rads, len(P))
    for i in range(6, len(P) - 4, 4):           # spine
        t = (P[i + 1] - P[i - 1]).normalized()
        u = (Vector((0, 0, 1)) - t * t.z).normalized()
        e = u.to_track_quat("Z", "Y").to_euler()
        crystal("sp", P[i] + u * RR[i] * .7, .07, .26, g2 if i % 8 else g3, [math.degrees(a) for a in e], 4, .9)
    # spirit head
    t = (P[-1] - P[-4]).normalized()
    g_ = group("hd", P[-1], [math.degrees(a) for a in t.to_track_quat("Z", "Y").to_euler()], 1.25)
    with under(g_):
        lathe("h", [(.12, -.1), (.24, .06), (.25, .24), (.17, .5), (.09, .66), (0, .7)], M("a_js4", "#2FE6A0", e=1.), seg=8, smooth=0)
        for s in (-1, 1):
            tube("hn", [(s * .16, .1, .08), (s * .34, .2, -.14), (s * .42, .3, -.42)], [.05, .035, .004], g2, 6)
            tube("wh", [(s * .1, -.05, .6), (s * .4, -.05, .72), (s * .6, -.02, .46)], [.02, .016, .003], g2, 6)
            ico("ey", (s * .19, .13, .3), .055, M("a_jse", "#FFE66B", e=1.), sub=1)
    r = random.Random(9)
    for i in range(20):                         # drifting scales
        p = place(0, W * 1.3, H, r.uniform(0, 360), r.uniform(1.0, 1.5))
        s = r.uniform(.06, .14)
        prism("sc", [(0, -s), (s * .8, 0), (0, s * 1.1), (-s * .8, 0)], .03, g if i % 2 else g2, (p.x, r.uniform(-.3, .5), p.z), (0, r.uniform(0, 180), r.uniform(-40, 40)), bev=0)


def petal(loc, s, mat, rot, curl=.5):
    bm = bmesh.new()
    N = 5
    g = []
    for i in range(N + 1):
        v = i / N
        w = s * .95 * math.sin(math.pi * min(.93, .12 + v * .8)) ** .8
        row = []
        for j in range(5):
            u = (j - 2) / 2
            row.append(bm.verts.new((u * w, -curl * s * (u * u * .55 + (v - .5) ** 2 * 1.3), s * 2 * (v - .5) + (.16 * s * abs(u) if v > .95 else 0))))
        g.append(row)
    for i in range(N):
        for j in range(4):
            bm.faces.new((g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j]))
    return from_bm(bm, "petal", mat, loc, rot, 0, 1, 60)


def a_thornrose(W, H):
    p1 = M("a_tr1", "#FF5C8A", e=1.)
    p2 = M("a_tr2", "#FFB3C8", e=1.)
    p3 = M("a_tr3", "#D92A5E", e=1.)
    r = random.Random(6)
    k = max(W * 1.45, 1.55)
    # petals caught in a rising whirl
    for i in range(96):
        t = i / 95
        a = 1180 * t + r.uniform(-14, 14)
        rr = k * (.86 + .5 * abs(t - .45)) * r.uniform(.92, 1.12)
        s = r.uniform(.13, .27)
        p = (math.cos(rad(a)) * rr, math.sin(rad(a)) * rr * .8 + .15, -H * 1.08 + 2.2 * H * t)
        if p[1] < 0 and abs(p[0]) < W * 1.05 and p[2] > -H * .75:
            continue
        petal(p, s * .8, (p1, p2, p3)[i % 3], (r.uniform(-50, 50), r.uniform(-110, 110), r.uniform(-60, 60)), r.uniform(.5, .9))
    # crown of thorns at the feet
    for q in range(3):
        pts = [(math.cos(rad(a)) * k * (.98 + .07 * math.sin(rad(a * 5 + q * 120))), math.sin(rad(a)) * k * .8 * (.98 + .07 * math.sin(rad(a * 5 + q * 120))), -H * 1.02 + .1 * math.cos(rad(a * 5 + q * 120))) for a in range(0, 360, 9)]
        tube("vn", pts, .032, p3 if q else p1, 6, closed=True, curve=False)
    for i in range(24):
        a = 15 * i
        crystal("th", (math.cos(rad(a)) * k, math.sin(rad(a)) * k * .8, -H * 1.0), .04, .3, p1, (r.uniform(-30, 30), 38 * (-1) ** i, 0), 4, .95)


def a_halcyon(W, H):
    g = M("a_hc1", "#FFE9B8", e=1.)
    w = M("a_hc2", "#FFFFFF", e=1.)
    g2 = M("a_hc3", "#FFD27A", e=1., alpha=.8)
    cz = H * .28
    # halo with long and short rays
    for rr, t, m in ((1.42, .05, g), (1.6, .02, w)):
        ring("halo", (0, 1.0, cz), rr, t, m, (90, 0, 0), 96, 6)
    for i in range(36):
        a = 10 * i
        L = .95 if i % 3 == 0 else (.5 if i % 3 == 1 else .32)
        prism("ray", [(-.045, 1.7), (.045, 1.7), (0, 1.7 + L)], .02, g if i % 3 else w, (0, 1.0, cz), (0, a, 0), bev=0)
    r = random.Random(11)
    for i in range(17):                         # feathers falling in a slow arc
        a = 195 + 150 * i / 16
        k = r.uniform(1.0, 1.35)
        p = place(0, max(W, 1.7), H, a, k)
        f = items.feather(r.uniform(.34, .6), .2, w if i % 2 else g, (p.x, r.uniform(-.5, .5), p.z), (r.uniform(-30, 30), r.uniform(-150, 150), 0))
    for i in range(34):
        p = place(0, max(W, 1.6), H, r.uniform(0, 360), r.uniform(1.0, 1.4))
        star("s", (p.x, r.uniform(-.3, .6), p.z), r.uniform(.04, .1), w, 4, .2, .02)


def a_sirencall(W, H):
    a1 = M("a_sc1", "#2FD8D0", e=1.)
    a2 = M("a_sc2", "#D5FFFB", e=1.)
    a3 = M("a_sc3", "#1FA7C4", e=1., alpha=.85)
    cz = H * .42
    # voice bars standing in a ring around the singer
    n = 56
    k = 1.9
    for i in range(n):
        a = 360 / n * i
        fr = .22 if math.sin(rad(a)) < -.15 else 1.
        h = .1 + fr * .95 * abs(math.sin(rad(a * 2.5)) * math.cos(rad(a * 1.5 + 20))) + .12 * (i % 2)
        box("bar", (math.cos(rad(a)) * k, math.sin(rad(a)) * k * .9, -H * .28), (.075, .075, h), a2 if i % 7 == 0 else a1, (0, 0, a), bev=0)
    # calls leaving the shell
    for s in (0, 180):
        for q, rr in enumerate((1.2, 1.55, 1.92)):
            ring("arc", (0, .35, cz), rr, .05 - .01 * q, (a2, a1, a3)[q], (90, 0, 0), 26, 6, arc=(s - 40 + q * 3, s + 40 - q * 3))
    for rr, t, m in ((1.15, .04, a1), (1.5, .03, a3), (1.9, .02, a2)):   # ripples at the base
        ring("rp", (0, .05, -H * 1.0), rr, t, m, (0, 0, 0), 72, 6)
    r = random.Random(13)
    for i in range(26):
        p = place(0, 1.75, H, r.uniform(0, 360), r.uniform(.85, 1.25))
        rr = r.uniform(.05, .15)
        ring("bub", (p.x, r.uniform(-.4, .5), p.z), rr, .016, a2, (90 + r.uniform(-20, 20), 0, 0), 20, 5)


def a_eclipse(W, H):
    c1 = M("a_ec1", "#FF3B4E", e=1.)
    c2 = M("a_ec2", "#FFC0B0", e=1.)
    c3 = M("a_ec3", "#B5122B", e=1., alpha=.85)
    blk = M("a_ecb", "#171317", .5)
    # black moon with a ragged corona
    y = 1.5
    cyl("moon", (0, y - .1, 0), 1.72, .06, blk, axis="y", seg=72, bev=0)
    ring("rim", (0, y - .14, 0), 1.74, .05, c2, (90, 0, 0), 96, 6)
    r = random.Random(17)
    n = 72
    for i in range(n):
        a = 360 / n * i + r.uniform(-1, 1)
        L = .22 + .85 * abs(math.sin(rad(a * 1.5 + 30))) ** 2 * r.uniform(.6, 1.1)
        prism("co", [(-.085, 1.72), (.085, 1.72), (r.uniform(-.06, .06), 1.74 + L)], .02, c1 if i % 2 else c3, (0, y, 0), (0, a, 0), bev=0)
    for i in range(22):                         # shadow shards pulled inward
        a = r.uniform(0, 360)
        k = r.uniform(1.9, 2.6)
        s = r.uniform(.08, .2)
        p = Vector((math.cos(rad(a)) * k, r.uniform(-.5, .4), math.sin(rad(a)) * k))
        prism("sh", [(-s * .35, -s), (s * .35, -s * .6), (0, s * 1.5)], .06, blk if i % 2 else c1, p, (0, 90 - a, 0), bev=0)


def build(key, W, H):
    globals()["a_" + key](W, H)
