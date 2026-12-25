from lib import *

V = Vector
WARM = "#FFE3B0"
BOXES = {  # key: (label, shell colour, lining)
    "guitar": ("Guitar Case", "#7A4B2C", "#B23A2E"),
    "keyboard": ("Keyboard Case", "#2C8C85", "#7A2E2A"),
    "drum": ("Covered Drums", "#C8402F", "#2B2A2E"),
    "sax": ("Sax Case", "#D9A02E", "#2F3F63"),
    "violin": ("Violin Case", "#8E3527", "#2E3B4E"),
    "mic": ("Mic Flight Case", "#4A4952", "#2B2A2E"),
}


def common(key):
    lab, c, lin = BOXES[key]
    return dict(shell=M("b_shell", c, .48, 0, noise=.12, nscale=9, coat=.25), lin=M("b_lin", lin, .95, noise=.1, nscale=20),
                br=M("b_br", "#E0A94A", .22, 1.), dark=M("b_dark", "#2B2A2E", .5), st=M("b_st", "#F3E7D1", .7),
                al=M("b_al", "#C6C7CC", .28, .9), seam=M("b_seam", WARM, e=1., boost=7), sil=M("b_sil", "#FFF3D6", e=1., boost=2.5), cav=M("b_cav", "#F09A2E", e=1., boost=2),
                o=M("b_leg", "#E07A1F", .3, coat=.8), w=M("b_myt", "#A3195B", .3, coat=.8))


def pick_shape(s):
    h = [(0, -1.0), (.36, -.62), (.78, .12), (.9, .52), (.72, .8), (.3, .9)]
    pts = [(x * s, z * s) for x, z in h] + [(-x * s, z * s) for x, z in reversed(h[1:])]
    return [(v.x, v.y) for v in cr(pts, 4, True)]


def lock(m, loc, s=.3, rot=(0, 0, 0)):
    """Pick-shaped lock, split into the two grades: orange Legend half, wine Mythic half."""
    g = group("lock", loc, rot)
    with under(g):
        P = pick_shape(s)
        prism("lk0", [(x * 1.28, z * 1.24) for x, z in P], .07, m["br"], (0, .02, 0), bev=.02)
        L = [p for p in P if p[0] <= 1e-6] + []
        prism("lkl", [(min(x, -.012), z) for x, z in P if x <= .001], .1, m["o"], bev=.012)
        prism("lkr", [(max(x, .012), z) for x, z in P if x >= -.001], .1, m["w"], bev=.012)
        cyl("key", (0, -.06, .16 * s), .16 * s, .05, m["sil"], axis="y", seg=14, bev=0)
        prism("key", [(-.07 * s, 0), (.07 * s, 0), (.12 * s, -.42 * s), (-.12 * s, -.42 * s)], .05, m["sil"], (0, -.06, .12 * s), bev=0)


def smooth_outline(h, sub=4, sym=True):
    pts = h + ([(-x, z) for x, z in reversed(h[1:-1])] if sym else [])
    return [(v.x, v.y) for v in cr(pts, sub, True)]


def sc(o, k, kz=None, c=(0, 0)):
    kz = kz or k
    return [(c[0] + (x - c[0]) * k, c[1] + (z - c[1]) * kz) for x, z in o]


def ring_on(o, y, r, mat):
    tube("trim", [(x, y, z) for x, z in o], r, mat, 8, closed=True, curve=False)


def handle(m, loc, rot, L=.7):
    g = group("handle", loc, rot)
    with under(g):
        tube("hd", [(0, 0, -L / 2), (.16, 0, -L / 2 + .06), (.2, 0, 0), (.16, 0, L / 2 - .06), (0, 0, L / 2)], [.05, .075, .085, .075, .05], m["dark"], 10)
        for s in (-1, 1):
            box("hb", (.0, 0, s * L / 2), (.12, .16, .16), m["br"], bev=.03)


def shaped_case(key, m, o, c, D, hinge, opened, inner, locks_, latches):
    """Case with an instrument outline. Lid in front, opens like a door on the left edge."""
    prism("back", o, D * .52, m["shell"], (0, D * .27, 0), bev=.07)
    ring_on(sc(o, 1.005), .03, .05, m["br"])
    ring_on(sc(o, 1.0), D * .46, .035, m["dark"])
    if not opened:
        prism("seam", sc(o, .992, .994, c), .05, m["seam"], (0, -.005, 0), bev=0)
    lid = group("lid", (hinge, -.0, 0), (0, 0, -118 if opened else 0))
    with under(lid):
        sub = group("lids", (-hinge, 0, 0))
        with under(sub):
            prism("lid", o, D * .46, m["shell"], (0, -D * .26, 0), bev=.09, seg=3)
            ring_on(sc(o, 1.005), -.045, .05, m["br"])
            ring_on(sc(o, .84, .88, c), -D * .49, .016, m["st"])           # stitching
            locks_()
            if opened:
                prism("lidlin", sc(o, .9, .93, c), .05, m["lin"], (0, .0, 0), bev=.02)
    for x, z, a in latches:
        box("latch", (x, -.01, z), (.16, .3, .3), m["br"], (0, a, 0), bev=.035)
        box("latch2", (x, -.02, z), (.2, .16, .14), m["dark"], (0, a, 0), bev=.03)
    if opened:
        prism("lin", sc(o, .92, .945, c), .05, m["lin"], (0, .0, 0), bev=.02)
        ring_on(sc(o, .93, .955, c), -.03, .05, m["shell"])
        prism("cavg", sc(inner, 1.12, 1.08, c), .02, m["cav"], (0, -.03, 0), bev=0)
        prism("sil", inner, .16, m["sil"], (0, -.1, 0), bev=.03)


def b_guitar(op):
    m = common("guitar")
    o = smooth_outline([(0, -1.85), (.72, -1.78), (1.12, -1.35), (1.08, -.8), (.8, -.38), (.74, -.05), (.88, .3), (.8, .66), (.46, .9), (.36, 1.2), (.35, 2.05), (.46, 2.25), (.44, 2.62), (.26, 2.8), (0, 2.82)])
    inn = smooth_outline([(0, -1.4), (.5, -1.36), (.76, -1.05), (.72, -.72), (.48, -.42), (.46, -.12), (.6, .2), (.62, .52), (.34, .3), (.12, .35), (.09, 1.0), (.09, 2.0), (.2, 2.15), (.2, 2.48), (0, 2.55)], 3)

    def locks_():
        lock(m, (0, -.42, -1.0), .42)
        prism("belt", [(-.79, -.3), (.79, -.3), (.76, -.02), (-.76, -.02)], .05, m["dark"], (0, -.4, 0), bev=.015)
        box("buckle", (0, -.45, -.16), (.34, .05, .36), m["br"], bev=.03)
        box("bk2", (0, -.48, -.16), (.18, .04, .2), m["dark"], bev=.02)
        for x, z in ((-.62, .38), (.62, .38), (0, 2.5)):
            star("s", (x, -.44, z), .13, m["br"], 5, .45, .05)
    shaped_case("guitar", m, o, (0, 0), .84, -1.1, op, inn, locks_, ((1.12, -1.2, 0), (.78, -.2, 0), (.42, 1.25, 0), (.46, 2.35, 0)))
    handle(m, (.86, .1, .2), (0, 0, 0), .7)
    for x in (-.5, .5):
        box("foot", (x, .1, -1.88), (.36, .5, .14), m["dark"], bev=.04)


def b_violin(op):
    m = common("violin")
    o = smooth_outline([(0, -1.75), (.66, -1.7), (.92, -1.3), (.9, -.6), (.74, .1), (.5, .8), (.4, 1.5), (.36, 1.9), (.18, 2.05), (0, 2.06)])
    inn = smooth_outline([(0, -1.3), (.36, -1.26), (.56, -.98), (.5, -.62), (.3, -.42), (.3, -.2), (.44, .02), (.42, .3), (.2, .46), (.07, .5), (.06, 1.3), (.12, 1.5), (.08, 1.7), (0, 1.74)], 3)

    def locks_():
        lock(m, (0, -.42, -.7), .36)
        for q in (-1, 1):
            tube("strap", [(q * .12, -.4, 1.75), (q * .16, -.42, .8), (q * .2, -.42, .2)], .03, m["br"], 6)
        prism("shield", sc(pick_shape(.3), 1), .05, m["dark"], (0, -.4, .55), bev=.02)
        star("s", (0, -.45, .6), .16, m["br"], 5, .45, .05)
        if op:
            tube("bow", [(-.26, .06, -1.3), (-.14, .06, 0), (-.08, .06, 1.5)], .035, m["sil"], 8)
            link("hair", (-.36, .06, -1.25), (-.16, .06, 1.45), .018, m["sil"])
    shaped_case("violin", m, o, (0, 0), .82, -.92, op, inn, locks_, ((.94, -1.0, -3), (.78, .0, -14), (.45, 1.1, -10)))
    tube("shoulder", [(.4, .3, 1.7), (1.2, .35, 1.1), (1.55, .3, -.1), (1.35, .3, -1.1), (.85, .3, -1.35)], .1, m["dark"], 8, flat=.35)
    for x in (-.42, .42):
        box("foot", (x, .1, -1.78), (.32, .5, .14), m["dark"], bev=.04)


def b_sax(op):
    m = common("sax")
    pts = [(-.5, -1.85), (.45, -1.9), (1.1, -1.6), (1.36, -1.0), (1.3, -.3), (1.0, .12), (.6, .3), (.42, .7), (.4, 1.6), (.2, 2.05), (-.35, 2.15), (-.72, 1.85), (-.82, .9), (-.9, -.3), (-.95, -1.3)]
    o = smooth_outline(pts, 4, False)
    c = (.1, -.1)
    # J silhouette with a bell
    path = [(-.3, 1.75), (-.42, 1.5), (-.42, .6), (-.4, -.5), (-.25, -1.15), (.2, -1.35), (.6, -1.05), (.72, -.45), (.86, -.1)]
    w = [.05, .07, .11, .15, .2, .23, .25, .3, .42]
    P = cr([(x, z, 0) for x, z in path], 5)
    WW = lerpl(w, len(P))
    left, right = [], []
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        left.append((p.x - t.y * WW[i], p.y + t.x * WW[i]))
        right.append((p.x + t.y * WW[i], p.y - t.x * WW[i]))
    inn = left + right[::-1]

    def locks_():
        lock(m, (.28, -.44, -.85), .42)
        for i in range(3):
            tube("arc", [(.28 + (.62 + .2 * i) * math.cos(rad(a)), -.43, -.85 + (.62 + .2 * i) * math.sin(rad(a))) for a in range(20, 161, 20)], .022, m["dark"], 6)
        box("tape", (-.2, -.43, 1.25), (.66, .04, .3), m["st"], (0, -6, 0), bev=.012)
        star("s", (-.2, -.47, 1.25), .1, m["dark"], 5, .45, .03)
    shaped_case("sax", m, o, c, .86, -.93, op, inn, locks_, ((1.36, -.9, 0), (.8, .22, -60), (.42, 1.3, 0)))
    handle(m, (.42, .1, .95), (0, 0, 0), .66)
    for x in (-.5, .5):
        box("foot", (x, .1, -1.92), (.34, .5, .14), m["dark"], bev=.04)


def b_keyboard(op):
    m = common("keyboard")
    W, D, H = 4.5, 1.6, .42
    box("bot", (0, 0, -.22), (W, D, H), m["shell"], bev=.1, seg=3)
    box("rimb", (0, 0, .0), (W + .05, D + .05, .07), m["br"], bev=.02)
    lid = group("lid", (0, D / 2, .04), (-108 if op else 0, 0, 0))
    with under(lid):
        sub = group("l", (0, -D / 2, 0))
        with under(sub):
            box("top", (0, 0, .23), (W, D, H), m["shell"], bev=.1, seg=3)
            box("rimt", (0, 0, .04), (W + .05, D + .05, .06), m["br"], bev=.02)
            for x in (-1.45, 1.45):
                box("strap", (x, 0, .24), (.26, D + .06, .47), m["dark"], bev=.03)
                box("sb", (x, -D / 2 - .05, .2), (.34, .07, .22), m["br"], bev=.03)
            for i in range(7):                  # raised keys on the lid
                box("rk", (-.78 + i * .26, .12, .455), (.21, .9, .05), m["st"], bev=.02)
                if i % 7 not in (2, 6):
                    box("rb", (-.65 + i * .26, .27, .49), (.13, .56, .05), m["dark"], bev=.02)
            for x in (-1, 1):
                for y in (-1, 1):
                    box("cor", (x * (W / 2 - .12), y * (D / 2 - .12), .34), (.34, .34, .28), m["br"], bev=.07)
            if op:
                box("ll", (0, 0, .02), (W - .3, D - .3, .05), m["lin"], bev=.02)
                lock(m, (0, -.0, -.02), .0001)
    for x in (-1, 1):
        for y in (-1, 1):
            box("corb", (x * (W / 2 - .12), y * (D / 2 - .12), -.34), (.34, .34, .26), m["br"], bev=.07)
    if op:
        box("lin", (0, 0, .015), (W - .26, D - .26, .06), m["lin"], bev=.02)
        box("cav", (0, 0, .05), (W - .5, D - .5, .02), m["cav"], bev=0)
        n = 21
        kw = (W - .7) / n
        for i in range(n):
            box("sk", (-W / 2 + .35 + kw * (i + .5), -.12, .12), (kw * .8, .78, .1), m["sil"], bev=.012)
            if i % 7 not in (2, 6) and i < n - 1:
                box("sb", (-W / 2 + .35 + kw * (i + 1), .02, .2), (kw * .5, .46, .09), M("b_gold", "#F2B53A", e=1., boost=2), bev=.01)
        box("sp", (0, .44, .13), (W - .7, .24, .12), m["sil"], bev=.02)
    else:
        box("seam", (0, 0, .02), (W + .01, D + .01, .035), m["seam"], bev=0)
    lock(m, (0, -D / 2 - .06, -.02 if not op else -.2), .3 if not op else .22)
    for s in (-1, 1):
        g = group("h", (s * .62, -D / 2 - .02, -.22), (0, 0, 0))
        with under(g):
            box("hb", (0, -.03, 0), (.12, .1, .14), m["br"], bev=.03)
    tube("hd", [(-.62, -D / 2 - .06, -.24), (-.5, -D / 2 - .22, -.3), (0, -D / 2 - .26, -.32), (.5, -D / 2 - .22, -.3), (.62, -D / 2 - .06, -.24)], [.045, .065, .07, .065, .045], m["dark"], 8)


def b_mic(op):
    m = common("mic")
    W, D, H = 2.1, 1.7, 1.7
    z1 = .55
    box("bot", (0, 0, -.45), (W, D, H), m["shell"], bev=.03)
    hl = .8

    def frame(z0, z1_, D=D):
        for x in (-1, 1):
            for y in (-1, 1):
                box("e", (x * W / 2, y * D / 2, (z0 + z1_) / 2), (.13, .13, z1_ - z0), m["al"], bev=.03)
        for z in (z0, z1_):
            for y in (-1, 1):
                box("e", (0, y * D / 2, z), (W, .13, .13), m["al"], bev=.03)
            for x in (-1, 1):
                box("e", (x * W / 2, 0, z), (.13, D, .13), m["al"], bev=.03)
    frame(-1.3, .4)
    for x in (-1, 1):
        for y in (-1, 1):
            ball("corner", (x * W / 2, y * D / 2, -1.3), .17, m["br"], seg=14)
            cyl("wheel", (x * W * .38, y * D * .34, -1.52), .16, .16, m["dark"], axis="x", seg=14)
    lid = group("lid", (0, D / 2, .47), (-112 if op else 0, 0, 0))
    with under(lid):
        sub = group("l", (0, -D / 2, -.47))
        with under(sub):
            box("top", (0, 0, .5 + hl / 2), (W, D, hl - .02), m["shell"], bev=.03)
            frame(.54, .5 + hl)
            for x in (-1, 1):
                for y in (-1, 1):
                    ball("corner", (x * W / 2, y * D / 2, .5 + hl), .17, m["br"], seg=14)
            handle(m, (0, 0, .5 + hl + .02), (90, -90, 90), .8)
            if op:
                box("foam", (0, 0, .5), (W - .2, D - .2, .06), m["lin"], bev=.02)
            for x in (-.62, .62):
                box("lt", (x, -D / 2 - .05, .72), (.26, .07, .3), m["br"], bev=.03)
    for x in (-.62, .62):
        box("lt", (x, -D / 2 - .05, .22), (.26, .07, .3), m["br"], bev=.03)
        cyl("lk", (x, -D / 2 - .09, .22), .08, .06, m["dark"], axis="y", seg=12)
    # tape strip and sound bars on the front
    box("tape", (0, -D / 2 - .012, -.92), (1.5, .04, .34), m["st"], (0, -3, 0), bev=.01)
    for i in range(13):
        h = .06 + .18 * abs(math.sin(i * .9 + .4))
        box("bar", (-.6 + i * .1, -D / 2 - .04, -.92 + (i - 6) * .005), (.05, .03, h), m["dark"], bev=0)
    lock(m, (0, -D / 2 - .05, -.3), .4)
    if op:
        box("lin", (0, 0, .42), (W - .18, D - .18, .06), m["lin"], bev=.02)
        box("cav", (0, 0, .46), (W - .5, D - .5, .02), m["cav"], bev=0)
        g = group("silmic", (0, -.05, .5), (0, 10, 0))
        with under(g):
            lathe("sh", [(.1, 0), (.14, .1), (.21, 1.05), (.25, 1.12), (.25, 1.22)], m["sil"], seg=20)
            ball("shh", (0, 0, 1.52), .38, m["sil"], (1, 1, 1.02))
            ring("shr", (0, 0, 1.5), .39, .035, M("b_gold", "#F2B53A", e=1., boost=2), seg=30)
    else:
        box("seam", (0, 0, .47), (W + .03, D + .03, .05), m["seam"], bev=0)


# ---------------------------------------------------------------- covered drums
KIT = [  # kind, loc, r, h, rot
    ("k", (0, .1, -.55), 1.0, 1.0, (90, 0, 0)), ("t", (-.55, .1, .72), .48, .5, (16, 8, 0)), ("t", (.55, .1, .75), .5, .5, (16, -8, 0)),
    ("f", (1.45, -.1, -.6), .62, 1.0, (0, 0, 0)), ("f", (-1.45, -.15, -.35), .52, .4, (6, 4, 0)),
    ("c", (-1.55, .55, 1.35), .72, .05, (8, 8, 0)), ("c", (1.6, .55, 1.6), .8, .05, (8, -8, 0)),
]


def simple_kit(body, rim, collide=False):
    obs = []
    for k, loc, r, h, rot in KIT:
        o = cyl("kit", loc, r, h, body, rot, 24, bev=.02)
        obs.append(o)
        if k != "c":
            for s in (-1, 1):
                g = group("g", loc, rot)
                with under(g):
                    ring("rim", (0, 0, s * h / 2), r, .05, rim, seg=28, rseg=6)
        else:
            obs.append(link("post", (loc[0], loc[1], -1.5), loc, .05, rim))
    obs.append(link("post", (-1.45, -.15, -1.5), (-1.45, -.15, -.5), .06, rim))
    if collide:
        for o in obs:
            c = o.modifiers.new("Collision", "COLLISION")
            o.collision.thickness_outer = .03
            o.collision.cloth_friction = 12
        fl = box("floor", (0, 0, -1.62), (14, 14, .2), None, bev=0)
        fl.modifiers.new("Collision", "COLLISION")
        fl.collision.thickness_outer = .02
        fl.collision.cloth_friction = 20
        obs.append(fl)
    return obs


def cloth(mat, trim, x0, x1, y0, y1, z, n=(96, 84), pins=(), frames=60, tassel=None):
    bm = bmesh.new()
    nx, ny = n
    grid = [[bm.verts.new((x0 + (x1 - x0) * i / nx, y0 + (y1 - y0) * j / ny, z)) for i in range(nx + 1)] for j in range(ny + 1)]
    for j in range(ny):
        for i in range(nx):
            bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
    me = bpy.data.meshes.new("cloth")
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("cloth", me)
    bpy.context.scene.collection.objects.link(o)
    md = o.modifiers.new("Cloth", "CLOTH")
    s = md.settings
    s.quality = 7
    s.mass = .35
    s.tension_stiffness = s.compression_stiffness = 18
    s.shear_stiffness = 8
    s.bending_stiffness = .8
    s.air_damping = 1.5
    if pins:
        vg = o.vertex_groups.new(name="pin")
        idx = [v.index for v in me.vertices if any((V((v.co.x, v.co.y)) - V(p)).length < .16 for p in pins)]
        vg.add(idx, 1, "REPLACE")
        s.vertex_group_mass = "pin"
    md.collision_settings.distance_min = .02
    md.collision_settings.collision_quality = 3
    sc_ = bpy.context.scene
    sc_.frame_start, sc_.frame_end = 1, frames
    md.point_cache.frame_end = frames
    for f in range(1, frames + 1):
        sc_.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get()
    ev = o.evaluated_get(dg)
    me2 = bpy.data.meshes.new_from_object(ev)
    co = [v.co.copy() for v in me2.vertices]
    bpy.data.objects.remove(o)
    q = finish(me2, "cloth", mat, smooth=80)
    sd = q.modifiers.new("sub", "SUBSURF")
    sd.levels = sd.render_levels = 1
    so = q.modifiers.new("sol", "SOLIDIFY")
    so.thickness = .035
    w = nx + 1
    border = [co[i] for i in range(0, nx + 1, 2)] + [co[nx + w * j] for j in range(2, ny + 1, 2)] + [co[ny * w + i] for i in range(nx - 2, -1, -2)] + [co[w * j] for j in range(ny - 2, 0, -2)]
    tube("hem", border, .05, trim, 7, closed=True, curve=False)
    corners = [co[0], co[nx], co[ny * w], co[ny * w + nx]]
    return q, corners


def b_drum(op):
    m = common("drum")
    vel = M("b_vel", "#C8402F", .75, noise=.06, nscale=14)
    vel.node_tree.nodes["Principled BSDF"].inputs["Sheen Weight"].default_value = .6
    if not op:
        cols = []
        for k, loc, r, h, rot in KIT:
            if k == "c":
                cols.append(cyl("px", (loc[0], loc[1], (loc[2] - 1.5) / 2), .62, loc[2] + 1.5, None, seg=20, r2=.17, bev=0))
                cols.append(ico("px", loc, .3, None, (1, 1, .6), 2))
            else:
                cols.append(cyl("px", loc, r, h, None, rot, 28, bev=.08))
        cols.append(cyl("px", (-1.45, -.15, -1.0), .4, 1.2, None, seg=20, bev=0))
        fl = box("floor", (0, 0, -1.62), (16, 16, .2), None, bev=0)
        cols.append(fl)
        for o in cols:
            o.modifiers.new("Collision", "COLLISION")
            o.collision.thickness_outer = .05
            o.collision.cloth_friction = 14 if o is not fl else 30
        q, cs = cloth(vel, m["br"], -3.5, 3.5, -3.0, 3.1, 2.1, (118, 102), (), 70)
        for o in cols:
            bpy.data.objects.remove(o)
        # gold rope around the bundle with the lock tag
        dg = bpy.context.evaluated_depsgraph_get()
        pts = []
        ev = q.evaluated_get(dg)
        for i in range(40):
            a = 2 * math.pi * i / 40
            d = V((math.cos(a), math.sin(a), 0))
            ok, loc, nn, fi = ev.ray_cast(V((d.x * 6, d.y * 6 + .1, -.32)), -d)
            r = V((loc.x, loc.y - .1, 0)).length if ok else 1.9
            pts.append((a, r))
        rs = [max(pts[(i + k) % 40][1] for k in (-1, 0, 1)) for i in range(40)]
        rs = [(rs[i - 1] + rs[i] * 2 + rs[(i + 1) % 40]) / 4 for i in range(40)]
        tube("rope", [(math.cos(pts[i][0]) * (rs[i] + .03), math.sin(pts[i][0]) * (rs[i] + .03) + .1, -.32 + .05 * math.sin(pts[i][0] * 3)) for i in range(40)], .065, m["br"], 8, closed=True)
        fr = min(range(40), key=lambda i: abs(pts[i][0] - 1.5 * math.pi))
        y = -(rs[fr] + .03) + .1
        lock(m, (0, y - .12, -.42), .4)
        for s in (-1, 1):
            tube("tail", [(0, y - .06, -.05), (s * .16, y - .1, -.6), (s * .3, y - .06, -1.05)], .045, m["br"], 7)
            lathe("tas", [(.02, .3), (.1, .26), (.09, .2), (.16, -.12), (0, -.12)], m["br"], (s * .3, y - .06, -1.26), seg=10)
    else:
        cols = simple_kit(m["sil"], M("b_gold", "#F2B53A", e=1., boost=2), True)
        q, cs = cloth(vel, m["br"], -3.0, 3.0, -.5, 3.4, 3.4, (104, 68), ((-1.75, .75), (.15, 1.25), (2.05, .75)), 60)
        for o in cols:
            if o.name.startswith("floor"):
                bpy.data.objects.remove(o)
        lock(m, (1.75, -1.55, -1.12), .36, (-12, 12, 0))
    DR = 2.5 if op else 2.95
    cyl("dais", (0, .1, -1.62), DR, .2, m["dark"], seg=48, bev=.05)
    ring("daisr", (0, .1, -1.55), DR, .05, m["br"] if op else m["seam"], seg=64)


def burst(W, H, c=(0, 0), y=1.2, strong=True):
    """Light escaping from an open box: warm rays, with the two grade colours mixed in."""
    cols = [WARM, "#FF9A3D", "#FFF6DF", "#FF5C9A", WARM, "#FFB35C"]
    r = random.Random(5)
    n = 22
    R0 = max(W, H)
    for i in range(n):
        a = 360 / n * i + r.uniform(-4, 4)
        w = r.uniform(3, 6.5)
        L = R0 * r.uniform(1.5, 1.85)
        m = M(f"bu{i % 6}", cols[i % 6], e=1., alpha=.5, fade=(R0 * .3, R0 * 1.5))
        prism("ray", [(0, 0), (math.cos(rad(a - w)) * L, math.sin(rad(a - w)) * L), (math.cos(rad(a + w)) * L, math.sin(rad(a + w)) * L)], .02, m, (c[0], y + .01 * i, c[1]), bev=0)
    sp = [M("bs1", "#FFF6DF", e=1.), M("bs2", "#FF9A3D", e=1.), M("bs3", "#FF5C9A", e=1.)]
    for i in range(26):
        a = r.uniform(0, 360)
        k = r.uniform(1.0, 1.55)
        p = (c[0] + math.cos(rad(a)) * W * k, r.uniform(-.8, .4), c[1] + math.sin(rad(a)) * H * k)
        if i % 4 == 0:
            prism("pick", pick_shape(r.uniform(.09, .17)), .05, sp[1 + i % 2], p, (r.uniform(-30, 30), r.uniform(0, 360), r.uniform(-50, 50)), bev=0)
        else:
            star("st", p, r.uniform(.07, .2), sp[i % 3], 4, .16, .02)


def glints(W, H):
    sp = [M("bs1", "#FFF6DF", e=1.), M("bs2", "#FF9A3D", e=1.), M("bs3", "#FF5C9A", e=1.)]
    r = random.Random(8)
    for i, a in enumerate((28, 62, 118, 150, 205, 335)):
        star("gl", (math.cos(rad(a)) * W * 1.14, -.4, math.sin(rad(a)) * H * 1.1), .13 + .1 * (i % 3) * .8, sp[i % 3], 4, .15, .02)


def build(key, op):
    globals()["b_" + key](op)
