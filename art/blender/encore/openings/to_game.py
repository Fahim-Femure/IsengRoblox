"""Plays the scenes of the opening films in Blender and writes down where everything is in every frame. Runs inside
Blender 4.2; to_luau.py then turns it into the data of the game:

    blender -b --factory-startup --python-exit-code 1 --python to_game.py -- <folder> [instrument ..]

The scenes are built by the same scripts as the films (build.py). game.py says what is different.
"""
import os
import pickle
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import game  # noqa: E402  (first: it changes the others)
import bpy  # noqa: E402
import numpy as np  # noqa: E402

import cases  # noqa: E402
import kit  # noqa: E402
import prizes  # noqa: E402
import stage  # noqa: E402
from timeline import CASE_OF, DECIDE, FILMS, GRADE  # noqa: E402


def film(item):
    """As build.film, and to which part of the film everything belongs: the stage, the case, what both films of a case
    show before the lock decides, or this ending."""
    game.fresh()
    kit.look()
    part = {}

    def mark(letter):
        for o in bpy.data.objects:
            part.setdefault(o.name, letter)
        for e in game.EVENTS:
            e.setdefault("part", letter)
    S = stage.Stage()
    mark("S")
    C = cases.Case(CASE_OF[item])
    mark("C")
    game.parts.TOL[0], game.parts.SOFT[0] = .016, .4
    P = prizes.Prize(S, C, item)
    mark("P")
    cases.shared(S, C)
    mark("E")
    kit.pin(DECIDE)
    P.lock()
    prizes.ENDINGS[item](P)
    mark("P")
    kit.finish_picture(P.T.end)
    return P, part


def curve_of(idb, path, index, frames, rest):
    """What a property is in every frame."""
    ad = idb.animation_data
    fc = ad and ad.action and ad.action.fcurves.find(path, index=index)
    return np.array([fc.evaluate(f) for f in frames]) if fc else np.full(len(frames), float(rest))


def socket_of(mt, sock, n, frames):
    path = sock.path_from_id("default_value")
    v = sock.default_value
    if n == 1:
        return curve_of(mt.node_tree, path, 0, frames, v)
    return np.stack([curve_of(mt.node_tree, path, i, frames, v[i]) for i in range(n)], 1)


def looks(mt, frames):
    """The colour a material has, how strongly it shines and in which colour."""
    nt = mt.node_tree
    d = {k: mt.get(k) for k in ("hex", "metal", "shines", "alpha", "fx", "strength", "soft", "by_object")}
    if mt.get("fx"):
        em = next((n for n in nt.nodes if n.type == "EMISSION"), None)
        if em:
            d["light"] = socket_of(mt, em.inputs[0], 3, frames)
        return d
    if mt.get("glow"):
        em = next(n for n in nt.nodes if n.type == "EMISSION")
        d["glow"] = True
        d["light"], d["power"] = socket_of(mt, em.inputs[0], 3, frames), socket_of(mt, kit.neon(mt)[0], 1, frames)
        return d
    bs = nt.nodes["Principled BSDF"]
    hs = next((n for n in nt.nodes if n.type == "HUE_SAT"), None)
    d["glow"] = False
    d["base"] = socket_of(mt, hs.inputs["Color"] if hs else bs.inputs["Base Color"], 3, frames)
    d["light"], d["power"] = socket_of(mt, bs.inputs["Emission Color"], 3, frames), socket_of(mt, bs.inputs["Emission Strength"], 1, frames)
    return d


def play(P, part):
    end = P.T.end
    frames = list(range(end))
    sc = bpy.context.scene
    for o in bpy.data.objects:  # Blender does not work out where something is that cannot be seen
        ad = o.animation_data
        if ad and ad.action:
            for i in (0,):
                fc = ad.action.fcurves.find("hide_viewport", index=i)
                if fc:
                    ad.action.fcurves.remove(fc)
        o.hide_viewport = False
        for m in o.modifiers:
            m.show_viewport = False
    for c in bpy.data.collections:
        c.hide_viewport = False
    objs = [o for o in sc.objects if o.type in ("MESH", "EMPTY", "CURVE")]
    lamps = [o for o in sc.objects if o.type == "LIGHT"]
    cams = [o for o in sc.objects if o.type == "CAMERA"]
    index = {o.name: i for i, o in enumerate(objs)}
    everything = objs + lamps + cams
    W = np.zeros((end, len(everything), 4, 4), np.float64)
    which = []
    for f in frames:
        sc.frame_set(f)
        for i, o in enumerate(everything):
            W[f, i] = o.matrix_world
        which.append(cams.index(sc.camera))
    seen = lambda o: curve_of(o, "hide_render", 0, frames, o.hide_render) < .5
    mats = {}

    def mat(mt):
        if mt is None:
            return None
        if mt.name not in mats:
            mats[mt.name] = looks(mt, frames)
        return mt.name

    def shape_list(solids, own):
        return [(s, tuple(size), np.array(m, np.float64), mat(mt or own)) for s, size, m, mt in solids]
    out = {"item": P.item, "case": P.C.key, "grade": GRADE[P.item], "end": end, "marks": {k: getattr(P.T, k) for k in ("turn", "open", "hero", "dark", "drop", "wide", "end")},
           "colours": (P.c1, P.c2), "half": tuple(P.half), "objects": [], "W": W[:, :len(objs)]}
    missing = set()
    for o in objs:
        d = {"name": o.name, "base": game.name_of(o), "part": part[o.name], "parent": index.get(o.parent.name, -1) if o.parent else -1, "seen": seen(o)}
        ad = o.animation_data
        if ad and ad.action and ad.action.fcurves.find("color", index=0):
            d["level"] = curve_of(o, "color", 0, frames, o.color[0])
        elif o.type != "EMPTY":
            d["level"] = np.full(end, float(o.color[0]))
        if o.type == "MESH":
            own = game.material_of(o)
            solids = game.rec_of(o)
            d["mat"] = mat(own)
            if own is not None and own.get("fx"):
                d["fx"] = own["fx"]
                d["cone"] = tuple(o.data["cone"]) if o.data.get("cone") is not None else None
            elif solids is None:
                missing.add(d["base"])
            else:
                d["solids"] = shape_list(solids, own)
        out["objects"].append(d)
    print("NO PARTS FOR", sorted(missing), flush=True)
    out["vines"] = []
    for o, pts, radii, flat in game.VINES:
        if o.name not in index:
            continue
        c = o.data
        out["vines"].append({"o": index[o.name], "pts": np.array([tuple(p) for p in pts]), "radii": np.array(radii), "flat": flat, "mat": mat(o.data.materials[0]), "taper": bool(c.taper_object),
                             "from": curve_of(c, "bevel_factor_start", 0, frames, c.bevel_factor_start), "to": curve_of(c, "bevel_factor_end", 0, frames, c.bevel_factor_end)})
    out["cloths"] = []
    for c in game.CLOTHS:
        o = c["o"]
        d = {"o": index[o.name], "grid": game.GRID, "mat": mat(game.material_of(o)), "hem": mat(kit.MATS["b_br"])}
        if c["frames"] is None:
            d["rest"] = np.array([tuple(p) for p in c["rest"]])
            d["modes"] = {n: np.array([tuple(p) for p in q]) for n, q in c["modes"].items()}
            d["amount"] = {n: curve_of(o.data.shape_keys, f'key_blocks["{n}"].value', 0, frames, 0) for n in c["modes"]}
        else:
            d["f"], d["frames"] = c["f"], np.array([[tuple(p) for p in q] for q in c["frames"]])
        out["cloths"].append(d)
    out["lamps"] = []
    for i, o in enumerate(lamps):
        k = len(objs) + i
        out["lamps"].append({"name": o.name, "part": part[o.name], "type": o.data.type, "angle": getattr(o.data, "spot_size", 0), "size": getattr(o.data, "size", 0), "shadow": o.data.use_shadow,
                             "W": W[:, k], "seen": seen(o), "energy": curve_of(o.data, "energy", 0, frames, o.data.energy),
                             "color": np.stack([curve_of(o.data, "color", j, frames, o.data.color[j]) for j in range(3)], 1)})
    out["camera"] = {"which": np.array(which), "W": np.stack([W[f, len(objs) + len(lamps) + which[f]] for f in frames]),
                     "lens": np.array([curve_of(cams[which[f]].data, "lens", 0, [f], cams[which[f]].data.lens)[0] for f in frames]),
                     "focus": np.array([curve_of(cams[which[f]].data, "dof.focus_distance", 0, [f], 0)[0] if cams[which[f]].data.dof.use_dof else 0 for f in frames]),
                     "stop": np.array([cams[which[f]].data.dof.aperture_fstop if cams[which[f]].data.dof.use_dof else 0 for f in frames])}
    out["flash"] = curve_of(sc.node_tree, sc.node_tree.nodes["Flash"].inputs[1].path_from_id("default_value"), 0, frames, 0)
    out["hits"] = sorted(kit.SHAKES)
    out["events"] = []
    for e in game.EVENTS:
        d = {k: v for k, v in e.items() if k not in ("root", "mats", "me", "mesh", "fans", "pieces")}
        if "pieces" in e:
            d["pieces"] = [(kind, [(s, tuple(size), np.array(m, np.float64), mat(mt)) for s, size, m, mt in solids]) for kind, solids in e["pieces"]]
        if "root" in e:
            if e["root"].name not in index:
                continue
            d["root"] = index[e["root"].name]
        if "mats" in e:
            d["mats"] = [mat(m) for m in e["mats"]]
        if e.get("me") is not None:
            d["me"] = [(s, tuple(size), np.array(m, np.float64)) for s, size, m, _ in game.REC[e["me"]["rec"]]]
        if "mesh" in e:
            d["mesh"] = [[(s, tuple(size), np.array(m, np.float64)) for s, size, m, _ in game.REC[me["rec"]]] for me in e["mesh"]]
        if "fans" in e:
            d["fans"] = [(index[o.name], late, tall) for o, late, tall in e["fans"]]
        out["events"].append(d)
    out["mats"] = mats
    return out


def main():
    folder, *names = sys.argv[sys.argv.index("--") + 1:]
    os.makedirs(folder, exist_ok=True)
    for item in names or [i for _, i in FILMS]:
        t = time.time()
        P, part = film(item)
        t1 = time.time()
        data = play(P, part)
        with open(os.path.join(folder, item + ".pickle"), "wb") as f:
            pickle.dump(data, f, 4)
        n = sum(len(o.get("solids") or ()) for o in data["objects"])
        print(f"PLAYED {item}: {data['end']} frames, {len(data['objects'])} objects, {n} parts, {len(data['vines'])} vines, {len(data['events'])} events, "
              f"{t1 - t:.0f} + {time.time() - t1:.0f} s", flush=True)


main()
