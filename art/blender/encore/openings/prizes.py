"""The second part of the films: what comes out of the case, and whoever plays it. Twelve endings, none like another.

Each function in ENDINGS moves four things: how the case opens (T.open), how the instrument comes up (T.hero), the breath
in the dark (T.dark), and how its player arrives (T.drop).
"""
from kit import *
import aura
import auras
import boxes
import figures
import items
from cases import Case
from stage import AMBER, MARK, WINE, forget
from timeline import BEAT, DECIDE, LOCK, Marks

SEEN = {"legend": AMBER, "mythic": WINE}
HERO = MARK + V((0, 0, 3.5))
at = lambda x, y, z: MARK + V((x, y, z))


def heat(mats, color, *seq):
    """Solid materials that glow for a while, like iron in a forge. color: one, or keys for it."""
    for mt in mats:
        if not mt.get("glow") and mt.node_tree.nodes.get("Principled BSDF"):
            if isinstance(color, str):
                paint(mt, (seq[0][0], color, "const"))
            else:
                paint(mt, *color)
            glow(mt, *seq)


def recolor(mat, *seq):
    """Keys for the colour of a surface: (frame, "#RRGGBB", way)."""
    nt = mat.node_tree
    hs = next((n for n in nt.nodes if n.type == "HUE_SAT"), None)
    key_sock(mat, hs.inputs["Color"] if hs else nt.nodes["Principled BSDF"].inputs["Base Color"], [(k[0], (*hexrgb(k[1]), 1), *k[2:]) for k in seq])


def beam(name, p, q, color, r0=.06, r1=.6, strength=1., soft=2.2):
    """A beam of light from p to q. Dark until it gets keys (level)."""
    p, q = V(p), V(q)
    o = lathe(name, [(r0, 0), (r1, 1)], light("mt_" + name, color, strength, soft, "cone"), seg=40, smooth=80)
    o.matrix_world = Matrix.Translation(p) @ (q - p).to_track_quat("Z", "Y").to_matrix().to_4x4() @ scl(1, 1, (q - p).length)
    o.color = (0, 0, 0, 1)
    return o


def sprout(o, f, over=12, way="back.o", to=None):
    """Grows out of its own origin."""
    k = V(to or o.scale)
    size(o, (f, tuple(k * .001), way), (f + over, tuple(k)))
    show([o], f)


def rain(f, end, mesh, mats, n, speed=(2.6, 4.2), scale=(1, 1), wide=(-9.5, 9.5), deep=(-7, 1.5), top=13.2, spin=5., late=1.1, seed=12, name="RAIN", sway=.5, now_=False, fade=0):
    """Things that fall over the whole stage, or rise if the speed is below 0. now_: they are everywhere at once."""
    rnd = random.Random(seed)
    out = []
    with incoll(name):
        for i in range(n):
            o = spawn(name.lower(), mesh[i % len(mesh)], mats[i % len(mats)], 1)[0]
            x, y, t0, v, q = rnd.uniform(*wide), rnd.uniform(*deep), rnd.uniform(-.1, late), rnd.uniform(*speed), rnd.uniform(*scale)
            a, b, c = (rnd.uniform(-spin, spin) for _ in range(3))
            z0 = rnd.uniform(1.2, top) if now_ else top

            def fn(k, x=x, y=y, t0=t0, v=v, a=a, b=b, c=c, q=q, z0=z0):
                t = (k - f) / FPS - (0 if now_ else t0)
                g = q * (clamp((k - f) / fade) if fade else 1)
                return Matrix.Translation((x + sway * math.sin(t * 2 + a), y + .6 * sway * math.sin(t * 1.6 + b), z0 - v * max(t, 0))) @ Euler((a * t + b, b * t, c * t)).to_matrix().to_4x4() @ scl(max(.001, g))
            bake(o, f, end, fn, 2, scale=bool(fade) or q != 1)
            show([o], f if now_ else f + max(0, int(t0 * FPS)))
            out.append(o)
    return out


def cracks(name, z, r0, r1, n, mat, f, over=10, end=None, seed=0, thick=.05, centre=None):
    """The floor breaks open in lines that run outwards."""
    rnd = random.Random(seed)
    c = centre or MARK
    with incoll("CRACKS"):
        for i in range(n):
            a = TAU * (i + rnd.uniform(-.25, .25)) / n
            pts, R = [], r0
            while R < r1:
                pts.append((c.x + math.cos(a) * R, c.y + math.sin(a) * R, z))
                R += rnd.uniform(.35, .8)
                a += rnd.uniform(-.55, .55) / max(R, 1)
            if len(pts) < 3:
                continue
            o = grow_curve(name, pts, [thick, thick * .8, thick * .5, .006], mat, 2)
            o.scale.z, o.location.z = .35, z * .65
            grow(o, (f, 0, "expo.o"), (f + over + rnd.randint(0, 5), 1))
            show([o], f, end)


class Prize:
    def __init__(s, S, C, item):
        s.S, s.C, s.item, s.T = S, C, item, Marks(item)
        s.name, s.family, s.grade, s.c1, s.c2 = items.ITEMS[item]
        s.gc, s.mythic = SEEN[s.grade], s.T.mythic
        with incoll("HERO"):
            s.hero = group("HERO_pos", HERO)
            with under(s.hero):
                s.spin = group("HERO_spin")
                with under(s.spin):
                    s.tool = items.build(item, rot=items.CARD[item][0])
            solid_all(s.tool)
            bpy.context.view_layer.update()
            lo, hi = lib.bbox(all_objs(s.tool))
            k = 3.75 / max(hi.x - lo.x, hi.z - lo.z)
            mid = (lo + hi) / 2 - HERO
            s.tool.scale, s.tool.location = (k,) * 3, -mid * k
            s.half = V((hi.x - lo.x, hi.y - lo.y, hi.z - lo.z)) * k / 2
            s.hero.scale = (1.22,) * 3
            bpy.context.view_layer.update()
            s.tool_rest = s.tool.matrix_world.copy()
            s.hero_aura = aura.build(item, s.half.x, s.half.z, False, s.hero, "HERO_aura")
        with incoll("PLAYER"):
            s.stand = group("PLAYER_pos", MARK)
            with under(s.stand):
                s.plinth = group("PLINTH")
                with under(s.plinth):
                    s.top = figures.plinth(s.grade, s.c1, s.c2)
                s.player = group("PLAYER", (0, 0, s.top))
                with under(s.player):
                    figures.build(item)
            glass = [o for o in all_objs(s.player) if base(o) == "glass"]
            solid(*glass)
            fuse([o for o in all_objs(s.plinth) if o.type == "MESH"], "SM_Plinth", s.plinth)
            s.body = [fuse([o for o in all_objs(s.player) if o.type == "MESH" and o not in glass], "SM_Player", s.player)] + glass
            s.aura = aura.build(item, 1.34, 1.875, True, s.stand, "AURA")
            s.aura.location, s.aura.scale = (0, .1, s.top + 2.8), (2.75 / 1.875,) * 3
        plate = MATS["pl_plate"].node_tree.nodes["Principled BSDF"].inputs
        plate["Base Color"].default_value, plate["Metallic"].default_value, plate["Roughness"].default_value = (*hexrgb("#8C8479"), 1), .3, .6
        if s.grade == "legend":  # bronze is dark where there is no room to reflect
            for n, m in MATS.items():
                if n.startswith("f_") and not m.get("glow") and n.endswith(item):
                    q = m.node_tree.nodes["Principled BSDF"].inputs
                    q["Metallic"].default_value = min(q["Metallic"].default_value, .34)
        s.tool_mats = [m for n, m in MATS.items() if m.users and n[:2] == s._prefix()]
        s.player_mats = [m for n, m in MATS.items() if n.startswith("f_") and n.endswith(item)]
        bright([m for n, m in MATS.items() if n.startswith("a_")], 1.12)
        bright([m for m in s.tool_mats if m.get("glow")], 1.35)
        bright([m for n, m in MATS.items() if n.startswith("f_") or n.startswith("pl_gl")], 1.35)
        ready()
        show(s.hero, s.T.hero, s.T.dark + 2)
        show(s.stand, s.T.drop)

    def on_tool(s, p):
        """A point of the instrument in the world, in the middle of its shot."""
        return s.tool_rest @ V(p)

    def bundles(s, sort):
        """Splits the instrument into parts that come one by one. sort(name, place) gives the part something belongs to."""
        out = {}
        for o in list(s.tool.children):
            k = sort(base(o), V(o.location) if o.type == "EMPTY" else middle(o))
            if k not in out:
                out[k] = group("PART_" + k)
                out[k].parent = s.tool
            o.parent = out[k]
        return out

    def dim(s, f, k, over=10):
        """The stage lights go down to a share of what they were."""
        S = s.S
        for lt in [S.key, S.front, S.top, S.left, S.right] + S.wash + [r["light"] for r in S.lamps]:
            v = value(lt.data, "energy", 0, f)
            if v:
                power(lt, (f, v, "sine.io"), (f + over, v * k, "const"))
        for r in S.lamps:
            level(r["beam"], (f, value(r["beam"], "color", 0, f) or 0, "sine.io"), (f + over, (value(r["beam"], "color", 0, f) or 0) * k, "const"))

    def _prefix(s):
        return {"forgefire": "ff", "stormsplit": "st", "frostkeys": "fk", "prismatica": "pr", "stonequake": "sq", "ringfall": "rf", "goldenhour": "gh",
                "jadeserpent": "js", "thornrose": "tr", "halcyon": "hc", "sirencall": "sc", "eclipse": "ec"}[s.item]

    # -------------------------------------------------- the lock
    def lock(s):
        C, T, f = s.C, s.T, DECIDE
        l, r, plate, _ = C.halves()
        leg, myt, p, n = C.mat["b_leg"], C.mat["b_myt"], C.lock_at, C.lock_way
        e = n.to_track_quat("Z", "Y").to_euler()
        tilt = [math.degrees(a) for a in e]
        amber = light("fx_ring_l", AMBER, 2.2, shape="ring")
        fire = M("fx_spark_l", "#FFB35C", e=1.)
        bright([fire], 2.6)
        k, q = .55 if s.mythic else 1., C.lit
        glow(leg, (f, 1.05, "expo.o"), (f + 1, 6 * k, "expo.o"), (f + 9, 1.9 * k, "lin"))
        glow(myt, (f, 0, "lin"))
        power(C.amber, (f, 15 * q, "expo.o"), (f + 1, 115 * k * q, "expo.o"), (f + 10, 48 * k * q, "lin"))
        power(C.wine, (f, 0, "lin"))
        shock(f, p + n * .15, amber, 2.6, 13, tilt, k)
        sparks(f, p + n * .1, fire, int(26 * k), n, 78, (3, 9), (8, 18), seed=3)
        hit(f, .16 * k, .5 * k)
        w = T.turn
        if s.mythic:
            wine, red = light("fx_ring_m", WINE, 3., shape="ring"), M("fx_spark_m", "#FF5CA8", e=1.)
            bright([red], 2.6)
            for x in (w - 6, w - 3):  # something is wrong with the orange half
                hit(x, .06)
            glow(leg, (w - 7, 1.1, "lin"), (w - 5, .6, "lin"), (w - 3, 1, "lin"), (w, .3, "lin"), (w + 2, 0))
            power(C.amber, (w - 7, 25 * q, "lin"), (w, 7 * q, "lin"), (w + 2, 0))
            glow(myt, (w - 8, 0, "quad.i"), (w - 1, 1, "lin"), (w, 9, "expo.o"), (w + 10, 2.4, "lin"), (T.open, 5))
            power(C.wine, (w - 8, 0, "quad.i"), (w - 1, 14 * q, "lin"), (w, 170 * q, "expo.o"), (w + 10, 75 * q, "lin"), (T.open, 125 * q))
            C.throw([l], w, (-2.6, -2.4, 1.4), (300, 120, 500), 20)
            shock(w, p + n * .2, wine, 4.4, 15, tilt)
            shock(w + 4, p + n * .2, wine, 3.0, 13, tilt, .6)
            sparks(w, p + n * .1, red, 44, n, 82, (4, 12), (10, 22), seed=5)
            hit(w, .42, 1.0, .03)
        else:
            glow(leg, (T.open, 4))
            power(C.amber, (T.open, 90 * q))
            C.throw([r], f + 2, (2.2, -1.8, 1.2), (300, 120, 500), 20)
        s.lock_end = min(T.open - 1, w + 14)

    def swing(s, f, over=12, past=12, how="expo.o"):
        """The lid opens."""
        lid, z = s.C.lid, s.C.key in ("guitar", "violin", "sax")
        far = -118 if z else (-108 if s.C.key == "keyboard" else -112)
        a = lambda d: (0, 0, d) if z else (d, 0, 0)
        turn(lid, (f, (0, 0, 0), how), (f + over, a(far - past), "sine.io"), (f + over + 8, a(far + past * .3), "sine.io"), (f + over + 15, a(far)))

    def inside(s, f, color, watts=900, until=None):
        """Light out of the open case."""
        C, end = s.C, until or s.T.hero
        s.no_seam(f)
        r, g, b = hexrgb(color)
        watts *= .36 * clamp(.36 / (.21 * r + .72 * g + .07 * b + .04), .4, 1)
        with incoll("LIGHTS"):
            up = C.key in ("keyboard", "mic")
            lt = lamp("LGT_Inside", "POINT", (0, -.4, 2.3) if up else (0, -2.3, .2), color, 0, None, .5, haze=3., parent=C.model)
        power(lt, (f - 1, 0, "lin"), (f + 2, watts, "sine.io"), (end - 1, watts * .8, "const"), (end, 0))
        big = {"drum": .55, "violin": .72, "sax": .85}.get(C.key, .8)  # a whole drum kit of light is a lot of light
        if C.key == "mic":  # the bright one inside comes up through the lid
            g = next(o for o in C.model.children if base(o) == "silmic")
            show(g, f + 2, None, anew=True)
            z = g.location.copy()
            move(g, (f + 2, z - V((0, 0, 1.9)), "back.o"), (f + 20, z))
        for n, c in (("b_cav", s.c1), ("b_sil", s.c2)):
            paint(C.mat[n], (f - 1, c, "const"))
            glow(C.mat[n], (f - 1, 1, "lin"), (f + 3, 1.2 * big if n == "b_sil" else .5, "sine.io"), (end, 1.9 * big if n == "b_sil" else .4))
        return lt

    def no_seam(s, f):
        """The light in the seam is a plate as large as the case: once the lid is off it would hide what is inside."""
        if s.C.lid:
            show([s.C.seam], None, f + 2)

    def lift_out(s, f0, far=2.9, high=.45, yaw=26):
        """The shape of light leaves the case and comes towards us, until the cut to the real thing."""
        C, h = s.C, s.T.hero
        for o in (o for o in C.sil if base(o) == "sil"):
            r, m = o.matrix_basis.copy(), middle(o)

            def fn(k, r=r, m=m):
                u = clamp((k - f0) / (h - f0))
                e = .55 * smooth(u) + .45 * u ** 3
                return Matrix.Translation((0, -far * e, high * e)) @ around(m, rot(-6 * e, 0, yaw * e) @ scl(1 + .05 * math.sin(k * .5) * e)) @ r
            bake(o, f0, h, fn)

    def rays(s, f, color=None, end=None, back_=1.6, grow_=1.25):
        """The fan of light of the shop picture (boxes.burst), behind the case."""
        C, end = s.C, end or s.T.hero
        n0 = set(bpy.data.objects)
        g = group("BURST")
        g.parent = C.pos
        with incoll("BURST"), under(g):
            boxes.burst(2.1, 2.3, (0, 0), 0)
        for o in all_objs(g):
            if base(o) != "ray" and o != g:
                bpy.data.objects.remove(o)
        g.location = (0, back_, FEET_MID.get(C.key, 2.4))
        for i, c in enumerate((s.gc, "#FFF6DF", s.c1, s.gc, "#FFE3C0", s.c1)):
            paint(MATS[f"bu{i}"], (f, c, "const"))
        size(g, (f, .15, "back.o"), (f + 12, grow_, "lin"), (end, grow_ * 1.12))
        turn(g, (f, (0, 0, 0), "lin"), (end + 10, (0, 22, 0)))
        ready()
        show(g, f, end)
        return g

    def gone(s, f):
        """The case has done its work, with everything that hangs on it."""
        show(s.C.pos, None, f)
        for o in all_objs(s.C.pos):  # whatever was said about later does not count any more
            for path in ("hide_render", "hide_viewport"):
                fc = fcurve(o, path)
                for k in [k for k in fc.keyframe_points if k.co[0] > f][::-1]:
                    fc.keyframe_points.remove(k)
                fc.update()

    # -------------------------------------------------- lights out, lights on
    def black(s, f, over=4):
        S = s.S
        for lt in [S.key, S.front, S.left, S.right, S.top] + S.wash + S.back + [r["light"] for r in S.lamps]:
            v = value(lt.data, "energy", 0, f)
            if v:
                power(lt, (f, v, "lin"), (f + over, 0, "const"))
        for r in S.lamps:
            for n in ("beam", "lens"):
                level(r[n], (f, value(r[n], "color", 0, f) or 0, "lin"), (f + over, 0, "const"))
        for m in S.strips:
            glow(m, (f, .25, "lin"), (f + over, .02, "const"))
        S.bulbs_to(f, S.bulb_rest)
        S.bulbs_to(f + over, .02)

    def rims(s, f, c1, c2=None, watts=5200, wash=150, over=3):
        """The lights from behind and on the curtain take the colour of what came out."""
        for lt, c, w in ((s.S.left, c1, watts), (s.S.right, c2 or c1, watts), (s.S.wash[0], c1, wash), (s.S.wash[1], c2 or c1, wash)):
            v = value(lt.data, "energy", 0, f - 1) or 0
            tint(lt, (f - 1, "#" + _hex(lt, f - 1), "lin"), (f + over, c, "const"))
            power(lt, (f - 1, v, "lin"), (f + over, w, "const"))

    def finale(s, front=9, halo=.7, sweep=True, back=2600, key=10500, sign=None, colors=None, flash_=.3, soft=1500, top=5000):
        """The curtain opens on a silhouette, then the stage lights come on, the sign, and the people jump."""
        S, T, f = s.S, s.T, s.T.drop
        S.part(f - 3, 17)
        em = MATS["set_halo"].node_tree.nodes["Emission"].inputs[0]
        em.default_value = (*hexrgb(s.c1), 1)
        r, g, b = hexrgb(s.c1)
        dim = clamp(.42 / (.21 * r + .72 * g + .07 * b + .06), .45, 1.1)  # pale colours are much brighter than deep ones
        halo, back = halo * dim, back * dim
        level(S.halo, (f - 1, 0, "lin"), (f + 2, halo, "sine.io"), (T.end, halo * .85))
        for lt in S.back:
            tint(lt, (f - 1, s.c1, "const"))
            power(lt, (f - 1, 0, "lin"), (f + 1, back * .9, "expo.o"), (f + 20, back * .65, "lin"), (T.end, back * .55))
        edge = 4200 if s.mythic else 6200  # the mythic ones are lacquered
        if s.mythic:  # and would show every lamp as a white spot
            for lt, k in ((S.key, .015), (S.top, .015), (S.front, .10), (S.left, .2), (S.right, .2)):
                keys(lt.data, "specular_factor", [(f - 1, k, "const")])
        for lt, c, w in ((S.left, s.c1, edge), (S.right, s.c2 if s.c2 != "#FFFFFF" else s.c1, edge), (S.wash[0], s.c1, 150), (S.wash[1], s.c1, 150)):
            tint(lt, (f - 1, c, "const"))
            power(lt, (f - 1, 0, "lin"), (f + 1, w * 1.5 * dim, "expo.o"), (f + 24, w * .75 * dim))
        power(S.top, (f + front - 1, 0, "lin"), (f + front + 5, top, "sine.io"), (f + front + 40, top * .82))
        power(S.key, (f + front - 1, 0, "lin"), (f + front + 5, key))
        power(S.front, (f + front - 1, 0, "lin"), (f + front + 10, soft))
        S.colours(f - 1, *(colors or (s.c1, s.c2 if s.c2 != "#FFFFFF" else s.c1, s.c1)))
        S.spots(range(5), (f - 1, 0, "const"), (f, 1.5, "sine.io"), (f + 20, .9))
        if sweep:
            for i in range(5):
                q = i - 2
                S.aim(i, (f - 1, (q * .6, -1.2, 1.1), "expo.o"), (f + 22, (q * 3.4, -5.4, 1.1), "sine.io"), (T.wide + 20, (q * 1.6, -2.6, 1.1), "sine.io"), (T.end, (q * 2.4, -4.4, 1.1)))
        for m, c in zip(S.strips, (s.c1, s.c1)):
            glow(m, (f - 1, .02, "const"), (f, 2.4, "expo.o"), (f + 24, 1.2))
        S.wave(f, 9, 1.1, 18)
        S.run(T.wide + 2, T.end)
        S.sign(sign or T.wide + 3, 3)
        S.cheer(T.wide, T.end)
        shock(f, MARK + V((0, 0, .08)), light("fx_drop", s.c1, 1.2, shape="ring"), 6.4, 16)  # not as far as the camera
        hit(f, .42, flash_, .025)

    def confetti(s, f, n=130):
        """Picks and stars in the colours of the two ratings, from the truss."""
        mats = [M("cf_1", "#FF9A3D", .4), M("cf_2", "#C2277A", .4), M("cf_3", "#FFF1D0", .4), M("cf_4", s.c1, .4)]
        for m in mats:
            m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = .35
            m.node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value
        me = _shape("pickmesh", lambda: prism("x", boxes.pick_shape(.15), .03, None, bev=0))
        st = _shape("starmesh", lambda: star("x", (0, 0, 0), .15, None, 5, .45, .03))
        rain(f, s.T.end, (st, me, me), mats, n, name="CONFETTI")

    # -------------------------------------------------- cameras
    def cameras(s, hero=None, drop=None, wide=None, open_=None):
        T, C = s.T, s.C
        s.cam_lock()
        shot("CAM_05", s.lock_end, T.hero, open_ or s.cam_open(), 34)
        shot("CAM_06", T.hero, T.dark, hero or s.cam_hero(), 44)
        shot("CAM_07", T.dark, T.wide, drop or s.cam_drop(), 30)
        shot("CAM_08", T.wide, T.end, wide or s.cam_wide(), 31)

    def cam_lock(s):
        """CAM_04 of the shared part goes on until the case opens."""
        p, n, x = s.C.lock_at, s.C.lock_way, V((0, 0, 1)).cross(s.C.lock_way).normalized()
        away, side, up, lens = s.C.lock_cam

        def path(u, f):
            v = (f - LOCK) / (DECIDE - LOCK)
            near = mix(away, away * .62, smooth(v)) + .9 * smooth((f - DECIDE) / 10) * (1 if f >= DECIDE else 0)
            return p + n * near + x * side * (1 - min(v, 1.4)) + V((0, 0, up * (1 - min(v, 1.4)))), p + V((0, 0, -.05)), lens, mix(-5, 2, min(v, 1.6))
        shot("CAM_04", LOCK, s.lock_end, path, stop=2.2)

    def cam_open(s, side=2.6, far=9.6, low=1.4, look_=2.7, lens=30):
        T = s.T
        near = lambda f: smooth((f - T.open - 12) / (T.hero - T.open - 12))
        return lambda u, f: (at(side + .5 * u - .9 * near(f), -far - 1.4 * smooth((f - T.open) / 10) + 2.3 * near(f), low + .3 * u), at(-.5 * smooth((f - T.open) / 12) + .4 * near(f), 0, look_), lens, 3 * (1 - u))

    def cam_hero(s, a0=-34, a1=20, far=12.4, up=.4, lens=42, look_=.1):
        def path(u, f):
            a = rad(mix(a0, a1, 1 - (1 - u) ** 1.6))
            return HERO + V((math.sin(a) * far, -math.cos(a) * far * (1 - .08 * u), up + .5 * u)), HERO + V((0, 0, look_)), lens, mix(4, -1, u)
        return path

    def cam_drop(s, side=-3.4, far=8.6, low=-.35, look_=4.0, lens=27, travel=1.5):
        T = s.T

        def path(u, f):
            v = max(0, (f - T.drop) / (T.wide - T.drop))
            return at(side + travel * v, -far + .9 * v, low + .5 * v), at(0, 0, look_ + .15 * v), lens, mix(-4, 0, smooth(v)) * (1 if side < 0 else -1)
        return path

    def cam_beside(s, lift, over, side=-3.6, far=10.6, eye=3.9, look_=2.9, lens=31):
        """Comes down together with somebody who comes down (sine.o, from T.drop - 1), at the height of their eyes."""
        T = s.T

        def path(u, k):
            z = lift * (1 - math.sin(math.pi / 2 * clamp((k - T.drop + 1) / over)))
            v = smooth(max(0, (k - T.drop) / (T.wide - T.drop)))
            return at(side * (1 - .6 * v), -far + .8 * v, s.top + eye + z), at(0, 0, s.top + look_ + z), lens, mix(-3, 0, v)
        return path

    def cam_wide(s, x0=5.2, x1=.9, y0=-12.2, y1=-15.8, z0=1.9, z1=1.95, lens=26):
        T = s.T

        def path(u, f):
            v = 1 - (1 - clamp((f - T.wide) / 44)) ** 3
            return (mix(x0, x1, v), mix(y0, y1, v), mix(z0, z1, v)), (0, -.6, mix(5.7, 6.25, v)), lens, mix(3, 0, v)
        return path


FEET_MID = {"guitar": 2.4, "keyboard": 1.2, "drum": 2.0, "sax": 2.1, "violin": 2.0, "mic": 2.0}


def _hex(lt, f):
    c = [value(lt.data, "color", i, f) for i in range(3)]
    c = [lt.data.color[i] if x is None else x for i, x in enumerate(c)]
    return "".join(f"{round(255 * clamp(1.055 * x ** (1 / 2.4) - .055 if x > .0031308 else x * 12.92)):02X}" for x in c)


def _shape(name, make):
    from kit import _mesh
    return _mesh(name, make)


# ================================================================ guitar case
def fire(name, spots, f0, f1, born, tall, wide, parent, mats, away=None, seed=0):
    """Flames of the asset set (auras.flame), standing on the given points."""
    root, w = group(name), aura.flicker()
    root.parent = parent
    r = random.Random(seed)
    with under(root):
        for i, (p, k) in enumerate(spots):
            h, b = tall * k * r.uniform(.75, 1.15), wide * r.uniform(.85, 1.2)
            for m, q, dy in zip(mats, (1, .7, .42), (0, -.12, -.24)):
                auras.flame("fl", (p[0], p[1] + dy, p[2]), h * q, b * (q * .9 + .1), m, 0, seed * 50 + i)
    kids = list(root.children)
    for i, o in enumerate(kids):
        p = aura.Piece(o, i, len(kids))
        end = (lambda f: 1 - smooth((f - away) / 7)) if away else (lambda f: 1)
        bake(o, f0, f1, lambda f, p=p: w(p, (f - born) / FPS) @ around(p.foot, scl(1, 1, max(.001, end(f)))) if away else w(p, (f - born) / FPS))
    return root


def forgefire(s):
    S, C, T = s.S, s.C, s.T
    f = T.open
    hot = [MATS[n] for n in ("a_ff1", "a_ff2", "a_ff3")]
    ember = MATS["a_ff3"]
    for m, c in zip(hot, ("#FF5A10", "#FF8F2A", "#FFCB60")):  # a little deeper than in the shop picture: the bloom makes them paler
        paint(m, (0, c, "const"))
    # the case itself starts to glow before it bursts
    glow(C.mat["b_seam"], (DECIDE, 2, "quad.i"), (f, 6))
    heat([C.mat["b_shell"]], "#FF3A08", (DECIDE + 3, 0, "quad.i"), (f, .9, "sine.io"), (T.hero, .5))
    s.swing(f, 9, 16)
    s.lift_out(f + 12)
    s.inside(f, "#FF7A2E", 700)
    s.rays(f)
    s.rims(f, "#FF6A1F", "#FF9A3D")
    sparks(f, C.at((0, -.4, .2)), ember, 90, (.2, -1, .8), 75, (5, 16), (16, 36), (.03, .07), seed=1, floor=MARK.z)
    puffs(f, MARK, smoke("fx_soot", "#5A3A2A", .4), 14, 4.4, 1.6, (.8, 1.7), ring_=1.)
    shock(f, MARK + V((0, 0, .06)), light("fx_ff", "#FF7A2E", 2.6, shape="ring"), 9, 18)
    hit(f, .5, 1.2, .03)
    o = [(math.cos(rad(a)) * 1.45, .55, math.sin(rad(a)) * .4 - 1.75) for a in range(180, 361, 20)]
    fire("CASEFIRE", [(p, 1.25 - .5 * abs(p[0]) / 1.5) for p in o], f, T.hero, f, 4.6, .8, C.model, hot, seed=1)
    show(bpy.data.objects["CASEFIRE"], f, T.hero)
    s.gone(T.hero)
    # the guitar is forged: white hot out of the fire, three blows, then it has cooled down
    h = T.hero
    move(s.hero, (h, HERO + V((0, 0, -4.4)), "back.o"), (h + 16, HERO, "sine.io"), (h + 38, HERO + V((0, 0, .18)), "sine.io"), (T.dark + 4, HERO))
    turn(s.spin, (h, (0, 0, -400), "expo.o"), (h + 26, (0, 0, -16), "sine.io"), (T.dark + 4, (0, 0, 14)))
    iron = lambda *a: [(k, c, "lin") for k, c in a]
    heat(s.tool_mats, iron((h, "#FFC46A"), (h + 16, "#FF8A24"), (h + 17, "#FFC46A"), (h + 25, "#FF6A10"), (h + 26, "#FFAA48"), (h + 34, "#FF4A00"), (h + 35, "#FF8A24"), (h + 48, "#D22800")), (h, 3, "lin"), (h + 16, 1.0, "lin"), (h + 17, 2.6, "expo.o"), (h + 25, .7, "lin"), (h + 26, 2, "expo.o"), (h + 34, .4, "lin"), (h + 35, 1.3, "expo.o"), (h + 48, 0))
    for i, k in enumerate((h + 16, h + 25, h + 34)):
        sparks(k, HERO + V(((-.3, .5, 0)[i], -.6, (-.6, .2, -1.2)[i])), ember, 70, (0, -.4, 1), 95, (5, 15), (14, 30), (.025, .06), seed=20 + i, floor=MARK.z)
        shock(k, HERO + V((0, -.4, 0)), MATS["fx_ff"], 4.2, 12, (90, 0, 0), .5)
        hit(k, .2, .14)
    aura.alive("forgefire", s.hero_aura, h, T.dark + 3, h + 4)
    s.rims(h, "#FF6A1F", "#FFB35C", 6500, 60, 1)
    with incoll("LIGHTS"):
        glowlight = lamp("LGT_Fire", "POINT", HERO + V((0, .9, -1.2)), "#FF6A1F", 0, None, 1.2, haze=1.5)
    fr = list(range(h, T.end))
    burn = [(700 if k < T.dark else 0) * (1 + .3 * noise.noise(V((k * .31, 0, 0)))) * smooth((k - h) / 8) for k in fr]
    burn = [b if k < T.dark else (0 if k < T.drop else 1500 * (1 + .3 * noise.noise(V((k * .31, 4, 0))))) for b, k in zip(burn, fr)]
    samples(glowlight.data, "energy", fr, burn)
    s.black(T.dark)
    # the blacksmith stands in a wall of fire, still red from the heat
    d = T.drop
    aura.alive("forgefire", s.aura, d, T.end, d - 4)
    wall = [((x, 1.9 + .35 * math.sin(x * 2.1), 0), .75 + .35 * math.cos(x * .5) ** 2) for x in [(-8.4 + 1.05 * i) for i in range(17)] if abs(x) > 1.9]
    root = fire("FIREWALL", wall, d, T.end, d - 1, 5.2, 1.5, None, hot, seed=3)
    root.location = (0, -.2, 1.07)
    show(root, d)
    heat(s.player_mats, iron((d - 1, "#FFA040"), (d + 12, "#FF5A08"), (d + 44, "#C42400")), (d - 1, 1.3, "sine.o"), (d + 12, .7, "sine.io"), (d + 44, 0))
    heat(s.tool_mats, iron((d - 1, "#FFA040"), (d + 12, "#FF5A08"), (d + 40, "#C42400")), (d - 1, 1.2, "sine.o"), (d + 40, 0))
    sparks(d, [at(x, .4, .3) for x in (-3, -1.5, 0, 1.5, 3)], ember, 120, (0, -.1, 1), 38, (7, 17), (26, 56), (.03, .075), g=-7, seed=40)
    s.finale(front=12)
    s.confetti(T.wide)
    s.cameras()


def stormsplit(s):
    S, C, T = s.S, s.C, s.T
    f = T.open
    b1, b2, b3 = MATS["a_st1"], MATS["a_st2"], MATS["a_st3"]
    glow(C.mat["b_seam"], (T.turn, 2, "quad.i"), (f, 5))
    storm(s, f - 1)

    # three strikes from above, the last one tears the lid off
    def strikes(k, to, seed, top=14., w=.13):
        for j in range(2):
            with incoll("BOLTS"):
                n0 = set(bpy.data.objects)
                p0 = V((to[0] + (.9 - 1.6 * j) * (1 if seed % 2 else -1), to[1] + .5, top))
                auras.bolt(p0, to, w * (1 - .3 * j), b1, seed * 7 + j, 10, .16, True)
                auras.bolt(p0 + V((0, -.08, 0)), V(to) + V((0, -.08, 0)), w * .45 * (1 - .3 * j), b2, seed * 7 + j, 10, .16)
                new = solid(*[o for o in bpy.data.objects if o not in n0])
            show(new, k + 2 * j, k + 2 * j + 3)
    top = C.at((0, 0, 2.8))
    for i, k in enumerate((f - 8, f)):
        strikes(k, top + V(((-.2, .15)[i], 0, 0)), i + 1)
        sparks(k, top, b2, 40, (0, -.3, .5), 100, (4, 13), (10, 24), (.02, .05), seed=60 + i)
        hit(k, (.3, .6)[i], (.7, 1.3)[i], (.02, .04)[i])
    lid = C.lid
    m0 = lid.matrix_basis.copy()

    def fly(k):
        t = max(0, k - f) / FPS
        return Matrix.Translation((-9 * t, -4.5 * t, 6.5 * t - 9 * t * t)) @ around((1.0, 0, 0), rot(160 * t, -210 * t, -420 * t)) @ m0
    bake(lid, f, f + 34, fly, scale=False)
    show(lid, None, f + 34)
    s.lift_out(f + 10, 3.2, .6, -24)
    s.inside(f, "#8FE0FF", 700)
    for i, k in enumerate(range(f + 9, h_ := T.hero, 5)):  # it draws lightning out of the dark
        r = random.Random(40 + i)
        a = r.uniform(-.2, math.pi + .2)
        p = C.at((0, -.5 - .06 * i, .3))
        q = p + V((math.cos(a) * 4.6, r.uniform(-.4, .8), math.sin(a) * 3.6))
        with incoll("BOLTS"):
            n0 = set(bpy.data.objects)
            auras.bolt(q, p + (q - p).normalized() * 1.1, .06, b1, 200 + i, 9, .24, True)
            auras.bolt(q + V((0, -.05, 0)), p + (q - p).normalized() * 1.1 + V((0, -.05, 0)), .028, b2, 200 + i, 9, .24)
            new = solid(*[o for o in bpy.data.objects if o not in n0])
        show(new, k, min(k + 3, h_))
        hit(k, .04)
    s.rays(f)
    s.rims(f, "#4FB4FF", "#9A7CFF")
    puffs(f, MARK, smoke("fx_mist", "#8FA6C4", .3), 14, 4.4, 1.2, (.8, 1.6), ring_=1.)
    shock(f, MARK + V((0, 0, .06)), light("fx_st", "#6FD0FF", 2.6, shape="ring"), 9, 18)
    s.gone(T.hero)

    # two halves on their way to each other, lightning in between, then they slam together
    h, join = T.hero, T.hero + 2 * BEAT
    side = {"L": [], "R": [], "neck": [], "core": []}
    for o in list(s.tool.children):
        n = base(o)
        x = middle(o).x
        if n in ("halfL", "inlayL"):
            side["L"].append(o)
        elif n in ("halfR", "inlayR", "knob"):
            side["R"].append(o)
        elif n in ("neck", "board", "fret", "dot", "head", "headl", "peg", "string"):
            side["neck"].append(o)
        elif n != "shard":
            side["core"].append(o)
    ways = {"L": ((-3.4, 0, -.5), (0, -70, 40)), "R": ((3.4, 0, .4), (0, 80, -30)), "neck": ((0, 0, 4.2), (0, 0, 160)), "core": ((0, 0, 0), (0, 0, 0))}
    for n, obs in side.items():
        g = group("PART_" + n)
        g.parent = s.tool
        for o in obs:
            o.parent = g
        away, spin = V(ways[n][0]), ways[n][1]

        def fn(k, away=away, spin=spin):
            u = clamp((k - h) / (join - h))
            v = 1 - (1.0 if u >= 1 else .55 * smooth(u * 1.4) + .45 * u ** 6)
            j = V((noise.noise(V((k * .5, away.x, 1))), 0, noise.noise(V((k * .5, away.x, 2))))) * .12 * (1 if u < 1 else 0)
            return Matrix.Translation(away * v + j) @ rot(*[a * v for a in spin])
        if n != "core":
            bake(g, h, join + 1, fn, scale=False)
        else:
            size(g, (h, .001, "const"), (join - 1, .001, "lin"), (join, 1))
    solid_all(s.tool)
    move(s.hero, (h, HERO, "sine.io"), (T.dark, HERO + V((0, 0, .2))))
    turn(s.spin, (h, (0, 0, -26), "sine.io"), (join, (0, 0, -8), "sine.io"), (T.dark + 3, (0, 0, 18)))
    for i, k in enumerate(range(h + 3, join, 4)):  # arcs between the halves
        with incoll("BOLTS"):
            n0 = set(bpy.data.objects)
            r = random.Random(i)
            u = 1 - (k - h) / (join - h)
            p, q = HERO + V((-3.4 * u - .5, -.3, r.uniform(-1.4, .6))), HERO + V((3.4 * u + .5, -.3, r.uniform(-1.4, .6)))
            auras.bolt(p, q, .075, b1, 90 + i, 8, .22, True)
            auras.bolt(p + V((0, -.05, 0)), q + V((0, -.05, 0)), .035, b2, 90 + i, 8, .22)
            new = solid(*[o for o in bpy.data.objects if o not in n0])
        show(new, k, k + 3)
    shock(join, HERO + V((0, -.5, 0)), MATS["fx_st"], 6.5, 15, (90, 0, 0))
    sparks(join, HERO + V((0, -.4, -.4)), b2, 90, (0, -1, 0), 100, (6, 16), (10, 24), (.02, .055), seed=70)
    heat(s.tool_mats, "#8FE0FF", (join - 1, 0, "lin"), (join, 3, "expo.o"), (join + 12, 0))
    hit(join, .5, 1.1, .035)
    aura.alive("stormsplit", s.hero_aura, join, T.dark + 3, join)
    s.rims(h, "#4FB4FF", "#6FD0FF", 6500, 70, 1)
    s.black(T.dark)

    # a bolt into the raised hand
    d = T.drop
    hand = MARK + V((-2.0, -.25, s.top + 6.2))
    for i, k in enumerate((d, d + 5)):
        strikes(k, hand, 11 + i, 15.5, .17)
    sparks(d, hand, b2, 90, (0, 0, 1), 110, (5, 14), (14, 30), (.02, .055), seed=80)
    aura.alive("stormsplit", s.aura, d, T.end, d + 2)
    heat(s.player_mats, "#6FD0FF", (d - 1, 2.4, "expo.o"), (d + 14, 0))
    for i, x in enumerate((-8.2, 8.2, -6.6, 6.6)):  # columns of lightning at both sides, one after the other
        for q, k in enumerate(range(d + 6 + 9 * i, T.end, 38)):
            strikes(k, V((x, -.6, 1.1)), 30 + i * 9 + q, 11.5, .1)
    s.finale(front=10)
    s.confetti(T.wide)
    s.cameras(hero=s.cam_hero(24, -22, 12.6, -.2, 40))


def storm(s, f):
    """The warm stage light fails."""
    S = s.S
    for lt in (S.top, S.key, S.front):
        v = value(lt.data, "energy", 0, f)
        power(lt, (f - 10, v or 0, "lin"), (f, (v or 0) * .25, "lin"))
    S.spots(range(5), (f - 8, .3, "lin"), (f, 0, "const"))
    for lt, k in ((S.top, 1.0),):
        tint(lt, (f - 2, "#FFF3E0", "lin"), (f + 1, "#BFE6FF", "lin"))


ENDINGS = {"forgefire": forgefire, "stormsplit": stormsplit}
