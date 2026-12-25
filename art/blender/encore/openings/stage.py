"""The Encore Stage as a film set: the model of ../r_stage.py, with lamps that turn, footlights that run, a curtain that
opens, a sign that goes on letter by letter, and people in front of it."""
from kit import *
import boxes
import figures

MARK = V((0, -1.2, 1.57))   # where everything happens: the top of the round riser
PIT = -4.9                  # the floor the people stand on
AMBER, WINE = "#FF9A3D", "#FF3F8E"


def scripts():
    """r_stage.py draws pictures when it runs; here only what it defines is wanted."""
    keep, sys.argv = sys.argv, ["x", "--", "x", "1", "1", "b", "none"]
    path = os.path.join(ENCORE, "r_stage.py")
    ns = {"__file__": path, "__name__": "r_stage"}
    exec(compile(open(path, encoding="utf-8").read().split("\nfor k in keys:")[0], path, "exec"), ns)
    sys.argv = keep
    return ns


def forget(prefix):
    """The asset scripts look materials up by name, so the next model would get the colours of the last one."""
    for n in [n for n in MATS if n.startswith(prefix)]:
        MATS[n].name = "old_" + n
        del MATS[n]


class Stage:
    def __init__(s, crowd=True):
        ns = scripts()
        keep = figures.plinth
        figures.plinth, ns["ico_ring"] = (lambda *a: 0), (lambda gr: None)
        with incoll("STAGE"):
            ns["stage"](None)
        figures.plinth = keep
        forget("b_")
        body = coll("STAGE")
        every = list(body.all_objects)
        kind = {}
        for o in every:
            kind.setdefault(base(o), []).append(o)
        for o in list(coll("AURA").all_objects) + [o for o in bpy.data.objects if o.type == "LIGHT"] + kind["curtain"]:
            bpy.data.objects.remove(o)
        for o in kind["riser"] + kind["riserr"]:
            o.location.y, o.scale = MARK.y, (3.7 / 3.2, 3.7 / 3.2, 1)
        floor = MATS["sg_wood"].node_tree.nodes["Principled BSDF"]
        floor.inputs["Roughness"].default_value, floor.inputs["Coat Weight"].default_value = .3, .6
        floor.inputs["Coat Roughness"].default_value = .12
        for n in ("sg_ch", "sg_ch2"):
            MATS[n].node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .32

        with incoll("STAGE"):
            by_object(MATS["sg_bulb"])
            by_object(MATS["sg_neon"])
            solid(*kind["bulb"], *kind["sb"], *kind["neon"])
            s.bulbs = sorted(kind["bulb"], key=lambda o: o.location.x)
            s.signbulbs = kind["sb"]
            for some, r in ((s.bulbs, .13), (s.signbulbs, .085)):  # rounder than in the game: here the camera comes close
                smooth_ball = ball("x", (0, 0, 0), r, MATS["sg_bulb"], seg=40)
                for o in some:
                    o.data = solid(smooth_ball).data
                bpy.data.objects.remove(smooth_ball)
            strokes = sorted(kind["neon"], key=lambda o: middle(o).x)
            s.letters = [[] for _ in range(6)]
            wide, gap = 1.15 * .72, 1.15 * .34
            for o in strokes:
                s.letters[int(clamp((middle(o).x + (6 * wide + 5 * gap) / 2 + gap / 2) / (wide + gap), 0, 5.99))].append(o)
            s._lamps([o for o in kind["sp"] if o.type == "EMPTY"])
            s._curtain()
            moving = set(s.bulbs + s.signbulbs + strokes + [o for r in s.lamps for o in all_objs(r["rig"])] + s.curtain)
            rest = [o for o in body.all_objects if o.type == "MESH" and o not in moving]
            fuse(rest, "SM_EncoreStage")
            dark = M("set_dark", "#08070A", .8)
            box("skirt", (0, -.6, PIT / 2), (20.6, 9.4, -PIT - .02), dark, bev=0)
            box("pit", (0, -14, PIT - .1), (120, 90, .2), dark, bev=0)
        s.bulb_rest, s.sign_keys = .42, []
        MATS["sg_bulb"].node_tree.nodes["Emission"].inputs[0].default_value = (*hexrgb("#FFCB7A"), 1)
        for o in s.bulbs + s.signbulbs:
            o.color = (s.bulb_rest, 0, 0, 1)
        for o in strokes:
            o.color = (.02, 0, 0, 1)
        s.strips = (MATS["sg_l1"], MATS["sg_l2"])
        for m in s.strips:
            glow(m, (0, .25))
        with incoll("LIGHTS"):
            s.key = lamp("LGT_Key", "SPOT", (-3.5, -14, 13.5), "#FFF0DC", 0, MARK + V((0, 0, 2.2)), 1.7, 24, True, haze=.25)
            s.front = lamp("LGT_Front", "AREA", (4, -15, 6), "#FFE9D6", 0, MARK + V((0, 0, 2.4)), 6, haze=0)
            s.left = lamp("LGT_Left", "SPOT", (-7.6, 1.7, 7.4), AMBER, 0, MARK + V((0, -.3, 2.6)), 1.6, 58, haze=.5)
            s.right = lamp("LGT_Right", "SPOT", (7.6, 1.7, 7.4), WINE, 0, MARK + V((0, -.3, 2.6)), 1.6, 58, haze=.5)
            s.wash = [lamp(f"LGT_Wash{i}", "AREA", (x, .9, 8.6), c, 0, (x * .55, 3.4, 3.5), 3.4, haze=.2) for i, (x, c) in enumerate(((-7, AMBER), (7, WINE)))]
            s.top = lamp("LGT_Top", "SPOT", (0, -1.0, 15.5), "#FFF3E0", 0, MARK, 1.2, 34, True, haze=2.2)
            s.front.data.specular_factor = .35
            for lt in (s.key, s.top):
                lt.data.specular_factor = .12
            s.back = [lamp(f"LGT_Back{i}", "SPOT", (x, 9.5, 5.5), "#FFFFFF", 0, (x * .3, -8, 5), 2.4, 70, haze=1.6) for i, x in enumerate((-6, 0, 6))]
            s.halo = orb((0, 7.5, 6.0), 7.5, light("set_halo", "#FFFFFF", 1., 3.2), "halo")
            s.halo.color = (0, 0, 0, 1)
        s.fans = s._crowd() if crowd else []

    # -------------------------------------------------- the five lamps on the truss
    def _lamps(s, rigs):
        s.lamps = []
        for i, g in enumerate(sorted(rigs, key=lambda o: o.location.x)):
            solid(*g.children)
            aim = group(f"AIM_{i + 1}", (g.location.x * .8, -1.2, 1.1))
            c = g.constraints.new("TRACK_TO")
            c.target, c.track_axis, c.up_axis = aim, "TRACK_Z", "UP_Y"
            g.name = f"LAMP_{i + 1}"
            lt = lamp(f"LGT_Spot{i + 1}", "SPOT", (0, 0, .35), "#FFF0D8", 0, None, .25, 30, parent=g)
            lt.rotation_euler = (math.pi, 0, 0)
            with under(g):
                b = lathe("beam", [(.021, 0), (.15, 1)], light(f"set_beam{i + 1}", "#FFE9C8", 1., 2.4, "cone"), (0, 0, .3), seg=48, smooth=80)
            b.scale, b.color = (13,) * 3, (0, 0, 0, 1)
            lens = next(o for o in g.children if base(o) == "len")
            lens.color = (.02, 0, 0, 1)
            s.lamps.append({"lens": lens, "rig": g, "aim": aim, "light": lt, "beam": b, "color": b.active_material.node_tree.nodes["Emission"].inputs[0], "mat": b.active_material})

    def spots(s, which, *seq, watts=2600, beam=.34):
        """How bright the lamps are, 0 to 1 and beyond."""
        for i in which:
            r = s.lamps[i]
            power(r["light"], *[(k[0], k[1] * watts, *k[2:]) for k in seq])
            level(r["beam"], *[(k[0], k[1] * beam, *k[2:]) for k in seq])
            level(r["lens"], *[(k[0], .02 + k[1] * 2.2, *k[2:]) for k in seq])

    def aim(s, i, *seq):
        move(s.lamps[i]["aim"], *seq)

    def colours(s, f, *colors, over=1):
        """All lamps change to these colours (one, or one each), within `over` frames."""
        for i, r in enumerate(s.lamps):
            c = (*hexrgb(colors[i % len(colors)]), 1)
            path = r["color"].path_from_id("default_value")
            for idb, p, n in ((r["light"].data, "color", 3), (r["mat"].node_tree, path, 4)):
                now = [value(idb, p, j, f - over) for j in range(n)]
                keys(idb, p, ([(f - over, now, "lin")] if now[0] is not None else []) + [(f, c[:n], "const")])

    # -------------------------------------------------- the curtain
    def _curtain(s):
        s.curtain = []
        n, high = 76, (1.05, 1.9, 3.2, 4.8, 6.4, 8.0, 9.6)
        for side in (-1, 1):
            bm = bmesh.new()
            rows = []
            for z in high:
                amp = .3 - .14 * (z - 1.05) / 8.55
                rows.append([bm.verts.new((side * i / (n - 1) * 9.3, 3.0 - 1.26 * (i / (n - 1)) ** 2 + amp * math.sin(i * 1.05), z)) for i in range(n)])
            for a, b in zip(rows, rows[1:]):
                for i in range(n - 1):
                    bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
            o = from_bm(bm, "curtain", MATS["sg_vel"], smooth=80)
            o.shape_key_add(name="closed")
            wide, lag = o.shape_key_add(name="open"), o.shape_key_add(name="lag")
            for i, v in enumerate(o.data.vertices):
                x, y, z = v.co
                t = abs(x) / 9.3
                wide.data[i].co = (side * (9.35 - (1 - t) * 1.75), 3.0 - 1.26 * (.81 + .19 * t) ** 2 + (y - (3.0 - 1.26 * t * t)) * 1.5, z)
                lag.data[i].co = (x - side * 1.5 * (1 - (z - 1.05) / 8.55) ** 1.5 * (1 - t), y + .25 * (1 - t), z)
            s.curtain.append(o)

    def part(s, f, over=22):
        """The curtain opens."""
        for o in s.curtain:
            k = o.data.shape_keys
            keys(k, 'key_blocks["open"].value', [(f, 0, "cubic.io"), (f + over, 1)])
            keys(k, 'key_blocks["lag"].value', [(f, 0, "sine.o"), (f + over * .5, .85, "back.o"), (f + over + 16, 0)])

    # -------------------------------------------------- bulbs and sign
    def wave(s, f, top=5., speed=1.5, fall=14):
        """The footlights flare up from the middle to both ends."""
        for o in s.bulbs:
            d = abs(o.location.x) / speed
            level(o, *pulse(f + d, top, fall, rest=s.bulb_rest))

    def run(s, f0, f1, top=2.6, every=4, gap=3):
        """The footlights run while something is going on."""
        for i, o in enumerate(s.bulbs + s.signbulbs):
            seq = []
            for f in range(f0, f1, every):
                on = (i + (f - f0) // every) % gap == 0
                seq.append((f, top if on else s.bulb_rest, "const"))
            level(o, *seq, (f1, 1.2, "lin"))

    def sign(s, f, step=2, top=3.2):
        """ENCORE, letter by letter."""
        for i, letter in enumerate(s.letters):
            level(letter, (f + i * step - .01, .02, "const"), (f + i * step, top * 1.8, "expo.o"), (f + i * step + 10, top))
        for i, o in enumerate(s.signbulbs):
            level(o, (f - .01, s.bulb_rest, "const"), (f + 2 + (i % 6), 2.6, "sine.io"))

    def bulbs_to(s, f, v, over=3):
        for o in s.bulbs + s.signbulbs:
            keys(o, "color", [(f, v, "lin")], 0)

    # -------------------------------------------------- the people
    def _crowd(s):
        cloth = M("set_fan", "#0B090D", .55)
        poses = (((1, 1), 0), ((1, 0), 1), ((0, 1), 1), ((1, 1), 2))
        kinds = []
        with incoll("CROWD"):
            for up, k in poses:
                g = group("fan")
                with under(g):
                    for q, high in zip((-1, 1), up):
                        box("l", (q * .5, 0, 1.0), (.94, .95, 2.0), cloth, bev=.06)
                        a = 158 - 14 * k if high else 14
                        lean = (-(180 - a) * .35, q * (180 - a) * .5, 0) if high else (0, 0, 0)
                        box("a", (q * (1.48 + (.12 if high else 0)), -.12 if high else 0, 4.35 if high else 3.05), (.8, .8, 2.0), cloth, lean, bev=.08)
                        if high:
                            m = Euler([rad(v) for v in lean]).to_matrix() @ V((0, 0, 1.5))
                            box("h", V((q * 1.6, -.12, 4.35)) + m, (.7, .62, .74), cloth, lean, bev=.2, seg=7)
                    box("t", (0, 0, 3.02), (2, 1, 2), cloth, bev=.08)
                    box("hd", (0, 0, 4.6), (1.2, 1.15, 1.15), cloth, bev=.24, seg=8)
                    if k != 1:
                        box("hr", (0, .05, 5.05), (1.34, 1.26, .5), cloth, bev=.18, seg=8)
                one = fuse([o for o in all_objs(g) if o.type == "MESH"], "one", None)
                kinds.append(one.data)
                bpy.data.objects.remove(one)
                bpy.data.objects.remove(g)
            rnd, fans = random.Random(4), []
            for row, y in enumerate((-7.3, -8.9)):
                for i in range(12):
                    x = (i - 5.5) * 2.5 + (row % 2) * 1.25 + rnd.uniform(-.4, .4)
                    o = bpy.data.objects.new("FAN", kinds[rnd.randrange(4)])
                    coll("CROWD").objects.link(o)
                    o.location, o.rotation_euler = (x, y + rnd.uniform(-.4, .4), PIT), (0, 0, math.pi + rnd.uniform(-.3, .3))
                    fans.append(o)
        return fans

    def cheer(s, f0, f1, high=.75):
        """They jump to the beat. Nobody stands in front of the camera before that."""
        show(s.fans, f0, None)
        rnd = random.Random(9)
        for o in s.fans:
            late, tall, fr = rnd.uniform(-1.5, 2.5), rnd.uniform(.5, 1) * high, list(range(f0, f1 + 1))
            z = [PIT + tall * abs(math.sin(math.pi * (f - f0 - late) / 15)) ** .8 * smooth((f - f0) / 6) for f in fr]
            samples(o, "location", fr, z, 2)
