"""Tools for the opening films: keyframes, materials that glow, particles, lights, cameras, the look of the picture.

Everything ends up as plain keyframes, so a saved .blend plays and renders without these scripts. Frames, not seconds.
"""
import math
import os
import random
import re
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Quaternion, Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
ENCORE = os.path.dirname(HERE)
sys.path[:0] = [HERE, ENCORE]
import lib  # noqa: E402
from lib import (M, MATS, STATE, all_objs, ball, box, coll, crystal, cyl, from_bm, group, hexrgb, ico, incoll, lathe, link,  # noqa: E402,F401
                 prism, rad, ring, star, tube, under)

FPS = 30
V = Vector
TAU = 2 * math.pi


def clamp(x, a=0., b=1.):
    return max(a, min(b, x))


def smooth(x):
    x = clamp(x)
    return x * x * (3 - 2 * x)


def mix(a, b, u):
    return a + (b - a) * u


def base(ob):
    """The name something was given in the script it was made with."""
    return re.sub(r"\.\d+$", "", ob.name)


# ---------------------------------------------------------------- keyframes
WAYS = {"lin": "LINEAR", "const": "CONSTANT", "bez": "BEZIER"}
SIDES = {"o": "EASE_OUT", "i": "EASE_IN", "io": "EASE_IN_OUT"}


def fcurve(idb, path, index=0):
    ad = idb.animation_data or idb.animation_data_create()
    if not ad.action:
        ad.action = bpy.data.actions.new("AN_" + idb.name)
    return ad.action.fcurves.find(path, index=index) or ad.action.fcurves.new(path, index=index)


def as_it_was(idb, path, index):
    """What a property is without any keys. A curve that starts in the middle of the film also counts backwards from its
    first key, so it gets a key with this value before that."""
    v = idb.path_resolve(path)
    return float(v[index] if hasattr(v, "__len__") else v)


def pin(f):
    """What is there now stays as it is up to this frame, whatever is added later."""
    for act in bpy.data.actions:
        for fc in act.fcurves:
            v, before = fc.evaluate(f), [k for k in fc.keyframe_points if k.co[0] <= f]
            later = any(k.co[0] > f for k in fc.keyframe_points)
            how = (before[-1].interpolation, before[-1].easing) if before and later else ("CONSTANT", "AUTO")  # a switch stays a switch
            k = fc.keyframe_points.insert(f, v)
            k.interpolation, k.easing = how
            fc.update()


def keys(idb, path, seq, index=None):
    """seq: (frame, value, way to the next key). A way is lin, const, bez, or a curve and a side: back.o, expo.io .."""
    for i in range(len(seq[0][1]) if hasattr(seq[0][1], "__len__") else 1):
        fc = fcurve(idb, path, i if index is None else index)
        if not len(fc.keyframe_points) and seq[0][0] > 0:
            fc.keyframe_points.insert(0, as_it_was(idb, path, i if index is None else index)).interpolation = "CONSTANT"
        for k in seq:
            v = k[1][i] if hasattr(k[1], "__len__") else k[1]
            kp = fc.keyframe_points.insert(k[0], float(v))
            curve, _, side = (k[2] if len(k) > 2 else "sine.io").partition(".")
            kp.interpolation = WAYS.get(curve) or curve.upper()
            if side:
                kp.easing = SIDES[side]
        fc.update()


def samples(idb, path, frames, values, index=0):
    """Many keys at once, straight lines between them. What does not change becomes one key."""
    values = np.asarray(values, float)
    if np.ptp(values) < 1e-6:
        frames, values = frames[:1], values[:1]
    fc = fcurve(idb, path, index)
    pts = fc.keyframe_points
    old = [(k.co[0], k.co[1], k.interpolation, k.easing) for k in pts]
    if any(frames[0] <= k[0] <= frames[-1] for k in old):  # what was said before about these frames does not count any more
        pts.clear()
        for x, y, how, side in old:
            if not frames[0] <= x <= frames[-1]:
                k = pts.insert(x, y)
                k.interpolation, k.easing = how, side
    if not old and frames[0] > 1:
        pts.insert(frames[0] - 1, as_it_was(idb, path, index)).interpolation = "CONSTANT"
    n0 = len(pts)
    pts.add(len(frames))
    co = np.empty(2 * len(pts))
    pts.foreach_get("co", co)
    co[2 * n0::2], co[2 * n0 + 1::2] = frames, values
    pts.foreach_set("co", co)
    how = np.empty(len(pts), int)
    pts.foreach_get("interpolation", how)
    how[n0:] = 1
    pts.foreach_set("interpolation", how)
    fc.update()


def move(ob, *seq):
    keys(ob, "location", seq)


def turn(ob, *seq):
    keys(ob, "rotation_euler", [(k[0], [rad(a) for a in k[1]], *k[2:]) for k in seq])


def size(ob, *seq):
    keys(ob, "scale", [(k[0], k[1] if hasattr(k[1], "__len__") else (k[1],) * 3, *k[2:]) for k in seq])


def bake(ob, f0, f1, fn, step=1, scale=True):
    """fn(frame): the matrix of the object in the space of its parent. One key for every `step` frames."""
    fr = list(range(int(f0), int(f1) + 1, step))
    loc, rot, scl, last = [], [], [], None
    for f in fr:
        l, q, s = fn(f).decompose()
        if last:
            q.make_compatible(last)
        last = q
        loc.append(l)
        rot.append(q)
        scl.append(s)
    ob.rotation_mode = "QUATERNION"
    for path, val, n in (("location", loc, 3), ("rotation_quaternion", rot, 4), ("scale", scl, 3))[:3 if scale else 2]:
        a = np.array([tuple(x) for x in val])
        for i in range(n):
            samples(ob, path, fr, a[:, i], i)


def value(idb, path, index, f):
    """What a curve says at a frame, None if there is no curve."""
    ad = idb.animation_data
    fc = ad and ad.action and ad.action.fcurves.find(path, index=index)
    return fc.evaluate(f) if fc else None


def show(obs, f0=None, f1=None, anew=False):
    """There from f0 up to, not including, f1. anew: forget what was said before."""
    for o in obs if isinstance(obs, (list, tuple)) else all_objs(obs):
        for path in ("hide_render", "hide_viewport"):
            if anew and value(o, path, 0, 0) is not None:
                o.animation_data.action.fcurves.remove(fcurve(o, path))
            seq = [(-10, 0, "const")] if value(o, path, 0, 0) is None else []
            if f0 is not None:
                seq = [(-10, 1, "const"), (f0, 0, "const")]
            keys(o, path, seq + ([] if f1 is None else [(f1, 1, "const")]))


def around(p, m):
    """The movement m with p as its middle."""
    return Matrix.Translation(p) @ m @ Matrix.Translation(-V(p))


def rot(x=0, y=0, z=0):
    return Euler((rad(x), rad(y), rad(z))).to_matrix().to_4x4()


def scl(x, y=None, z=None):
    return Matrix.Diagonal((x, x if y is None else y, x if z is None else z, 1))


# ---------------------------------------------------------------- meshes
def solid(*obs):
    """Their modifiers applied, so that no frame has to work them out again."""
    todo = [o for o in obs if o.type == "MESH" and o.modifiers]
    if todo:
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        made = [bpy.data.meshes.new_from_object(o.evaluated_get(dg)) for o in todo]
        for o, me in zip(todo, made):
            o.modifiers.clear()
            o.data = me
    return obs[0] if len(obs) == 1 else list(obs)


def solid_all(root):
    solid(*all_objs(root))


class finer:
    """The models have as few corners as the game needs, but the films look at them from close by. Inside a `with` the
    outlines and round parts of ../boxes.py get three times as many. The files of the game stay as they are."""
    def __init__(s, *names):
        s.names = names or ("cr", "cyl", "ball", "lathe")

    def __enter__(s):
        import boxes
        s.old = {n: getattr(boxes, n) for n in s.names}
        for n, make in s.old.items():
            if n == "cr":
                setattr(boxes, n, lambda pts, sub=6, closed=False, make=make: make(pts, sub * 3, closed))
            else:
                setattr(boxes, n, lambda *a, seg=20, make=make, **k: make(*a, seg=seg * 3, **k))

    def __exit__(s, *a):
        import boxes
        for n, make in s.old.items():
            setattr(boxes, n, make)


FLAT = {"back", "lid", "lidlin", "lin", "lk0", "lkl", "lkr", "shield", "sil", "cavg"}


def flat_fronts(root):
    """The front and back of what lib.prism cut out of a sheet are flat, whatever the rounded edge around them does.
    Shaded smoothly they would mirror the lamps in zigzags."""
    for o in all_objs(root):
        if o.type == "MESH" and base(o) in FLAT:
            for p in o.data.polygons:
                if abs(p.normal.y) > .9995:
                    p.use_smooth = False


def rounder(o, times=2):
    """Smooths something bent that has few faces."""
    m = o.modifiers.new("ROUND", "SUBSURF")
    m.levels = m.render_levels = times
    return o


def calm_top(mat, k=.4):
    """What faces the lamps above gets a darker tone: a pale drum head would burn out."""
    N, L = mat.node_tree.nodes, mat.node_tree.links
    s = N["Principled BSDF"].inputs["Base Color"]
    geo, sep, how, mul = N.new("ShaderNodeNewGeometry"), N.new("ShaderNodeSeparateXYZ"), N.new("ShaderNodeMapRange"), N.new("ShaderNodeVectorMath")
    for i, v in enumerate((.2, .9, 1, k)):
        how.inputs[i + 1].default_value = v
    mul.operation = "SCALE"
    if s.is_linked:
        L.new(s.links[0].from_socket, mul.inputs[0])
    else:
        mul.inputs[0].default_value = s.default_value[:3]
    L.new(geo.outputs["Normal"], sep.inputs[0])
    L.new(sep.outputs[2], how.inputs[0])
    L.new(how.outputs[0], mul.inputs["Scale"])
    L.new(mul.outputs[0], s)


def fuse(obs, name, parent=None):
    """One object out of many that never move against each other. Its origin is that of `parent`."""
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    back = parent.matrix_world.inverted() if parent else Matrix()
    where = STATE["coll"] or bpy.context.scene.collection
    new = []
    for o in obs:
        if o.type != "MESH":
            continue
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
        m = back @ o.matrix_world
        me.transform(m)
        if m.determinant() < 0:
            me.flip_normals()
        q = bpy.data.objects.new(name, me)
        where.objects.link(q)
        new.append(q)
    for o in obs:
        bpy.data.objects.remove(o)
    with bpy.context.temp_override(object=new[0], active_object=new[0], selected_objects=new, selected_editable_objects=new):
        bpy.ops.object.join()
    new[0].name = name
    new[0].parent = parent
    return new[0]


def copies(ob, n, name=None):
    """n objects that share the mesh of `ob`."""
    out = []
    for _ in range(n):
        q = bpy.data.objects.new(name or base(ob), ob.data)
        (STATE["coll"] or bpy.context.scene.collection).objects.link(q)
        q.parent = STATE["parent"]
        out.append(q)
    return out


def named(root, *names):
    return [o for o in all_objs(root) if base(o) in names]


def middle(ob, foot=False):
    """The middle of a mesh (or of the middle of its foot) in the space of its parent."""
    if ob.type == "EMPTY":
        return V(ob.location)
    c = [ob.matrix_basis @ V(p) for p in ob.bound_box]
    lo, hi = V([min(p[i] for p in c) for i in range(3)]), V([max(p[i] for p in c) for i in range(3)])
    m = (lo + hi) / 2
    return V((m.x, m.y, lo.z)) if foot else m


# ---------------------------------------------------------------- materials
def sock(mat, node, name):
    return mat.node_tree.nodes[node].inputs[name]


def key_sock(mat, socket, seq):
    keys(mat.node_tree, socket.path_from_id("default_value"), seq)


def neon(mat):
    """The strength of a glowing material of lib.M as the camera sees it, and as it lights what is around it."""
    mx = next(n for n in mat.node_tree.nodes if n.type == "MIX")
    return mx.inputs[3], mx.inputs[2]


def paint(mat, *seq):
    """Keys for the colour of something that shines: (frame, "#RRGGBB", way)."""
    nt = mat.node_tree
    s = next(n for n in nt.nodes if n.type == "EMISSION").inputs[0] if mat.get("glow") else nt.nodes["Principled BSDF"].inputs["Emission Color"]
    key_sock(mat, s, [(k[0], (*hexrgb(k[1]), 1), *k[2:]) for k in seq])


def glow(mat, *seq, spill=1.):
    """Keys for how strongly something shines. Also for a material that does not shine by itself."""
    if mat.get("glow"):
        see, light = neon(mat)
        key_sock(mat, see, seq)
        key_sock(mat, light, [(k[0], k[1] * spill, *k[2:]) for k in seq])
    else:
        bs = mat.node_tree.nodes["Principled BSDF"]
        key_sock(mat, bs.inputs["Emission Strength"], seq)


def shine(mat, color):
    mat.node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = (*hexrgb(color), 1)
    return mat


def bright(mats, k):
    """Glowing materials brighter than in the shop pictures, so that they bloom."""
    for mt in mats:
        if mt.get("glow"):
            see, light = neon(mt)
            see.default_value *= k


def by_object(mat):
    """Lets every object with this material have a strength of its own: the red of its object colour."""
    nt = mat.node_tree
    em = next(n for n in nt.nodes if n.type == "EMISSION")
    info, sep, mul = nt.nodes.new("ShaderNodeObjectInfo"), nt.nodes.new("ShaderNodeSeparateColor"), nt.nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    src = em.inputs[1].links[0].from_socket if em.inputs[1].links else None
    nt.links.new(info.outputs["Color"], sep.inputs[0])
    nt.links.new(sep.outputs[0], mul.inputs[0])
    if src:
        nt.links.new(src, mul.inputs[1])
    else:
        mul.inputs[1].default_value = em.inputs[1].default_value
    nt.links.new(mul.outputs[0], em.inputs[1])
    return mat


def level(obs, *seq):
    """The strength of single objects, see by_object and light."""
    for o in obs if isinstance(obs, (list, tuple)) else [obs]:
        keys(o, "color", seq, 0)


def light(name, color, strength=1., soft=2., shape="ball", noise_=0.):
    """Pure light without a surface: it only ever adds. Fades towards its outline, so a ball is a soft glow and a cone
    a beam. shape "ring": a flat disc that shines along its rim. The red of the object colour is its strength."""
    if name in MATS:
        return MATS[name]
    mt = bpy.data.materials.new(name)
    mt.use_nodes = True
    nt = mt.node_tree
    N, L = nt.nodes, nt.links
    N.remove(N["Principled BSDF"])
    em, tr, add = N.new("ShaderNodeEmission"), N.new("ShaderNodeBsdfTransparent"), N.new("ShaderNodeAddShader")
    info, sep = N.new("ShaderNodeObjectInfo"), N.new("ShaderNodeSeparateColor")
    em.inputs[0].default_value = (*hexrgb(color), 1)

    def math_(op, a, b=None):
        m = N.new("ShaderNodeMath")
        m.operation = op
        for i, x in enumerate((a, b)):
            if x is None:
                continue
            if hasattr(x, "links"):
                L.new(x, m.inputs[i])
            else:
                m.inputs[i].default_value = x
        return m.outputs[0]

    if shape in ("ring", "disc", "cone"):
        tc, sx = N.new("ShaderNodeTexCoord"), N.new("ShaderNodeSeparateXYZ")
        L.new(tc.outputs["Object"], sx.inputs[0])
    if shape in ("ring", "disc"):
        r = math_("POWER", math_("ADD", math_("MULTIPLY", sx.outputs[0], sx.outputs[0]), math_("MULTIPLY", sx.outputs[1], sx.outputs[1])), .5)
        if shape == "ring":
            edge = math_("SUBTRACT", 1., math_("MULTIPLY", math_("ABSOLUTE", math_("SUBTRACT", r, .88)), 9.))
            tail = math_("MULTIPLY", math_("POWER", math_("MINIMUM", r, 1.), 7.), .35)
            f = math_("ADD", math_("POWER", math_("MAXIMUM", edge, 0.), 2.), math_("MULTIPLY", tail, math_("LESS_THAN", r, .9)))
        else:
            f = math_("POWER", math_("MAXIMUM", math_("SUBTRACT", 1., r), 0.), soft)
    else:
        lw = N.new("ShaderNodeLayerWeight")
        lw.inputs[0].default_value = .5
        f = math_("POWER", math_("SUBTRACT", 1., lw.outputs["Facing"]), soft)
        if shape == "cone":  # strong at the lamp (z = 0), gone at z = 1
            f = math_("MULTIPLY", f, math_("POWER", math_("MAXIMUM", math_("SUBTRACT", 1., sx.outputs[2]), 0.), 1.4))
    if noise_:
        nz, tc2 = N.new("ShaderNodeTexNoise"), N.new("ShaderNodeTexCoord")
        nz.inputs["Scale"].default_value = noise_
        L.new(tc2.outputs["Object"], nz.inputs["Vector"])
        f = math_("MULTIPLY", f, math_("MULTIPLY", nz.outputs[0], 2.))
    L.new(info.outputs["Color"], sep.inputs[0])
    amount = N.new("ShaderNodeValue")
    amount.name = "Strength"
    amount.outputs[0].default_value = strength
    L.new(math_("MULTIPLY", math_("MULTIPLY", f, sep.outputs[0]), amount.outputs[0]), em.inputs[1])
    L.new(em.outputs[0], add.inputs[0])
    L.new(tr.outputs[0], add.inputs[1])
    L.new(add.outputs[0], N["Material Output"].inputs[0])
    mt.surface_render_method = "BLENDED"
    mt.use_transparency_overlap = True
    mt.use_transparent_shadow = True
    MATS[name] = mt
    return mt


def smoke(name, color, alpha=.35, soft=1.6):
    """A soft puff that takes light: a ball that fades towards its outline. The red of the object colour is how thick."""
    if name in MATS:
        return MATS[name]
    mt = bpy.data.materials.new(name)
    mt.use_nodes = True
    N, L = mt.node_tree.nodes, mt.node_tree.links
    N.remove(N["Principled BSDF"])
    df, tr, ms = N.new("ShaderNodeBsdfPrincipled"), N.new("ShaderNodeBsdfTransparent"), N.new("ShaderNodeMixShader")
    df.inputs["Base Color"].default_value = df.inputs["Emission Color"].default_value = (*hexrgb(color), 1)
    df.inputs["Roughness"].default_value, df.inputs["Specular IOR Level"].default_value = 1, 0
    df.inputs["Emission Strength"].default_value = .16
    lw, one, pw, mu, mu2 = N.new("ShaderNodeLayerWeight"), N.new("ShaderNodeMath"), N.new("ShaderNodeMath"), N.new("ShaderNodeMath"), N.new("ShaderNodeMath")
    info, sep = N.new("ShaderNodeObjectInfo"), N.new("ShaderNodeSeparateColor")
    lw.inputs[0].default_value = .5
    one.operation, pw.operation, mu.operation, mu2.operation = "SUBTRACT", "POWER", "MULTIPLY", "MULTIPLY"
    one.inputs[0].default_value = 1
    pw.inputs[1].default_value = soft
    mu.inputs[1].default_value = alpha
    L.new(lw.outputs["Facing"], one.inputs[1])
    L.new(one.outputs[0], pw.inputs[0])
    L.new(pw.outputs[0], mu.inputs[0])
    L.new(info.outputs["Color"], sep.inputs[0])
    L.new(mu.outputs[0], mu2.inputs[0])
    L.new(sep.outputs[0], mu2.inputs[1])
    L.new(mu2.outputs[0], ms.inputs[0])
    L.new(tr.outputs[0], ms.inputs[1])
    L.new(df.outputs[0], ms.inputs[2])
    L.new(ms.outputs[0], N["Material Output"].inputs[0])
    mt.surface_render_method = "BLENDED"
    mt.use_transparency_overlap = True
    MATS[name] = mt
    return mt


def ready(mats=None):
    """Settings Eevee needs for what the asset scripts made: smooth see-through surfaces instead of grain."""
    for mt in mats or bpy.data.materials:
        if mt.use_nodes and any(n.type in ("BSDF_TRANSPARENT",) for n in mt.node_tree.nodes):
            mt.surface_render_method = "BLENDED"
        bs = mt.node_tree.nodes.get("Principled BSDF") if mt.use_nodes else None
        if bs and bs.inputs["Alpha"].default_value < 1:
            mt.surface_render_method = "BLENDED"


# ---------------------------------------------------------------- lights
def lamp(name, kind, loc, color="#FFFFFF", energy=0., to=None, wide=1., angle=40, shadow=False, parent=None, haze=1.):
    d = bpy.data.lights.new(name, kind)
    d.energy, d.color, d.use_shadow = energy, hexrgb(color), shadow
    d.volume_factor, d.specular_factor = haze, .45
    if kind == "AREA":
        d.size = wide
    else:
        d.shadow_soft_size = wide
    if kind == "SPOT":
        d.spot_size, d.spot_blend = rad(angle), .6
    o = bpy.data.objects.new(name, d)
    (STATE["coll"] or bpy.context.scene.collection).objects.link(o)
    o.location, o.parent = loc, parent
    if to is not None:
        o.rotation_euler = (V(to) - V(loc)).to_track_quat("-Z", "Y").to_euler()
    return o


def power(lt, *seq):
    keys(lt.data, "energy", seq)


def tint(lt, *seq):
    keys(lt.data, "color", [(k[0], hexrgb(k[1]), *k[2:]) for k in seq])


def pulse(f, top, fall=10, rise=1, rest=0.):
    """Keys for something that flares up at f and dies away."""
    return [(f - rise - .01, rest, "lin"), (f, top, "expo.o"), (f + fall, rest, "lin")]


# ---------------------------------------------------------------- the picture: camera, shaking, exposure
SHAKES, FLASHES, SPLITS = [], [], []


def hit(f, amount, flash=0., split=0.):
    """Something lands: the camera shakes, and if asked the picture flares up and its colours come apart for a moment."""
    SHAKES.append((f, amount))
    if flash:
        FLASHES.append((f, flash, 9))
    if split:
        SPLITS.append((f, split))


def flash(f, amount, fall=9):
    FLASHES.append((f, amount, fall))


def shaken(f, seed):
    a = sum(k * math.exp(-(f - f0) / 5.5) * (1 if f >= f0 else 0) for f0, k in SHAKES)
    return V([a * noise.noise(V((f * .43 + 9.1 * i, seed * 3.7, i * 5.3))) for i in range(4)]) if a > 1e-4 else V((0, 0, 0, 0))


def shot(name, f0, f1, path, lens=40, stop=None, focus=None, still=.012):
    """A camera from f0 up to, not including, f1. path(u, f) gives where it is, what it looks at and, if wanted, its lens
    and how far it leans. u goes from 0 to 1. stop: aperture; focus(f): the point that is sharp, else what it looks at."""
    c = bpy.data.cameras.new(name)
    c.clip_start, c.clip_end = .05, 300
    o = bpy.data.objects.new(name, c)
    coll("CAMERAS").objects.link(o)
    o.rotation_mode = "QUATERNION"
    fr = list(range(f0, f1 + 1))
    loc, quat, lenses, far, last = [], [], [], [], None
    seed = len(bpy.data.cameras)
    for f in fr:
        p, to, *more = path(min(1., (f - f0) / max(1, f1 - 1 - f0)), f)
        ln, lean = (list(more) + [lens, 0][len(more):])[:2]
        p, to = V(p), V(to)
        k = shaken(f, seed)
        drift = V([still * noise.noise(V((f * .021 + 7 * i, seed, 0))) for i in range(3)])
        q = (to - p).to_track_quat("-Z", "Y") @ Quaternion((0, 0, 1), rad(lean) + k[3] * .05)
        p = p + q @ V((k[0], k[1], 0)) + drift
        if last:
            q.make_compatible(last)
        last = q
        loc.append(p)
        quat.append(q)
        lenses.append(ln)
        far.append(((focus(f) if focus else to) - p).length)
    for i in range(3):
        samples(o, "location", fr, [x[i] for x in loc], i)
    for i in range(4):
        samples(o, "rotation_quaternion", fr, [x[i] for x in quat], i)
    samples(c, "lens", fr, lenses)
    if stop:
        c.dof.use_dof, c.dof.aperture_fstop = True, stop
        samples(c, "dof.focus_distance", fr, far)
    bpy.context.scene.timeline_markers.new(name, frame=f0).camera = o
    return o


def look(world="#05050A", haze=.010):
    """Engine, colours and what happens to the picture after it is drawn."""
    s = bpy.context.scene
    s.render.engine = "BLENDER_EEVEE_NEXT"
    s.render.resolution_x, s.render.resolution_y, s.render.fps = 1920, 1080, FPS
    s.render.image_settings.file_format, s.render.image_settings.color_mode = "PNG", "RGB"
    s.render.image_settings.compression = 15
    s.view_settings.view_transform = "Standard"  # the colours of the game; what is brighter than white is bent in soft_top
    e = s.eevee
    e.taa_render_samples, e.taa_samples = 20, 8
    e.use_raytracing = True
    e.ray_tracing_options.resolution_scale = "2"
    e.volumetric_tile_size, e.volumetric_samples, e.volumetric_end = "8", 64, 60
    e.use_volumetric_shadows = False
    e.shadow_resolution_scale = .7
    e.clamp_surface_direct, e.clamp_surface_indirect = 5, 5  # a glint on lacquer must not white out the picture
    s.render.use_motion_blur = True
    s.render.motion_blur_shutter, s.render.motion_blur_position = .45, "START"
    e.motion_blur_steps = 1
    w = bpy.data.worlds.new("WORLD")
    s.world = w
    w.use_nodes = True
    N, L = w.node_tree.nodes, w.node_tree.links
    N["Background"].inputs[0].default_value = (*hexrgb(world), 1)
    vol = N.new("ShaderNodeVolumeScatter")
    vol.name = "Haze"
    vol.inputs["Density"].default_value, vol.inputs["Anisotropy"].default_value = haze, .3
    L.new(vol.outputs[0], N["World Output"].inputs["Volume"])
    s.use_nodes = True
    N, L = s.node_tree.nodes, s.node_tree.links
    ex, gl, ld = N.new("CompositorNodeExposure"), N.new("CompositorNodeGlare"), N.new("CompositorNodeLensdist")
    ex.name, gl.name, ld.name = "Flash", "Bloom", "Split"
    gl.glare_type, gl.quality, gl.threshold, gl.size, gl.mix = "BLOOM", "HIGH", .82, 7, -.35
    ld.use_fit = True
    L.new(N["Render Layers"].outputs[0], ex.inputs[0])
    L.new(ex.outputs[0], gl.inputs[0])
    L.new(gl.outputs[0], ld.inputs[0])
    L.new(soft_top(s.node_tree, ld.outputs[0]), N["Composite"].inputs[0])
    s.render.compositor_device = "GPU"


def soft_top(nt, src, knee=.68):
    """Bends each channel towards white above the knee instead of cutting it off. Other than AgX or Neutral it does not
    make strong colours paler: fire stays orange."""
    N, L = nt.nodes, nt.links
    sep, com = N.new("CompositorNodeSeparateColor"), N.new("CompositorNodeCombineColor")
    L.new(src, sep.inputs[0])

    def op(kind, a, b=0.):
        m = N.new("CompositorNodeMath")
        m.operation = kind
        for sock_, x in zip(m.inputs, (a, b)):
            if hasattr(x, "links"):
                L.new(x, sock_)
            else:
                sock_.default_value = x
        return m.outputs[0]
    for i in range(3):
        x, room = sep.outputs[i], 1 - knee
        over = op("DIVIDE", op("MAXIMUM", op("SUBTRACT", x, knee), 0.), -room)
        L.new(op("ADD", op("MINIMUM", x, knee), op("MULTIPLY", op("SUBTRACT", 1., op("EXPONENT", over)), room)), com.inputs[i])
    return com.outputs[0]


def haze(*seq):
    w = bpy.context.scene.world
    keys(w.node_tree, 'nodes["Haze"].inputs[1].default_value', seq)


def finish_picture(end):
    """The flashes and splits that were asked for, added up into one curve each."""
    s = bpy.context.scene
    s.frame_start, s.frame_end = 0, end - 1
    fr = list(range(0, end))
    ex = [sum(a * math.exp(-3.2 * (f - f0) / fall) for f0, a, fall in FLASHES if f >= f0) for f in fr]
    ch = [sum(a * math.exp(-(f - f0) / 4) for f0, a in SPLITS if f >= f0) for f in fr]
    samples(s.node_tree, s.node_tree.nodes["Flash"].inputs[1].path_from_id("default_value"), fr, [min(x, 3.2) for x in ex])
    samples(s.node_tree, s.node_tree.nodes["Split"].inputs[2].path_from_id("default_value"), fr, [min(x, .06) for x in ch])


# ---------------------------------------------------------------- effects
def _mesh(name, make):
    """A mesh that is made once and shared."""
    me = bpy.data.meshes.get(name)
    if me:
        return me
    keep, STATE["parent"] = STATE["parent"], None
    o = make()
    STATE["parent"] = keep
    me = solid(o).data
    me.name = name
    me.use_fake_user = True
    bpy.data.objects.remove(o)
    return me


def spawn(name, me, mat, n):
    out = []
    key = f"{me.name}/{mat.name}"
    m2 = bpy.data.meshes.get(key)
    if not m2:
        m2 = me.copy()
        m2.name = key
        m2.materials.clear()
        m2.materials.append(mat)
    for _ in range(n):
        o = bpy.data.objects.new(name, m2)
        (STATE["coll"] or bpy.context.scene.collection).objects.link(o)
        o.parent = STATE["parent"]
        out.append(o)
    return out


def splinter():
    return _mesh("splinter", lambda: crystal("x", (0, 0, 0), .5, 1., None, tip=.6, seg=4))


def puff_mesh():
    return _mesh("puff", lambda: ball("x", (0, 0, 0), 1., None, seg=24))


def ray_dir(rnd, axis, spread):
    """A direction within `spread` degrees of an axis."""
    axis = V(axis).normalized()
    a, b = rnd.uniform(0, TAU), math.radians(spread) * math.sqrt(rnd.random())
    s = axis.orthogonal().normalized()
    t = axis.cross(s)
    return axis * math.cos(b) + (s * math.cos(a) + t * math.sin(a)) * math.sin(b)


def sparks(f, at, mats, n=40, axis=(0, 0, 1), spread=70, speed=(4, 12), life=(12, 28), thick=(.02, .05), long=.09, g=-13., drag=1.4, floor=None, seed=0, me=None, tumble=False, eye=None):
    """Bits that fly off, drawn out along their way. With `me` whole pieces instead, which tumble. eye: where the camera
    is; what comes close to it gets smaller, so that it never hides the picture."""
    rnd = random.Random(seed * 101 + int(f))
    out = []
    for i in range(n):
        mat = mats[i % len(mats)] if isinstance(mats, (list, tuple)) else mats
        o = spawn("spark", me or splinter(), mat, 1)[0]
        v, p = ray_dir(rnd, axis, spread) * rnd.uniform(*speed), V(at[i % len(at)] if hasattr(at[0], "__len__") else at)
        L, w = rnd.randint(*life), rnd.uniform(*thick)
        spin, ang = V([rnd.uniform(-9, 9) for _ in range(3)]), V([rnd.uniform(0, 6) for _ in range(3)])
        start = f + (rnd.randint(0, 2) if n > 6 else 0)
        fr, loc, qs, sc, last = [], [], [], [], None
        for k in range(L + 1):
            u = k / L
            fr.append(start + k)
            loc.append(p.copy())
            q = Euler(ang + spin * (k / FPS)).to_quaternion() if tumble else v.to_track_quat("Z", "Y")
            if last:
                q.make_compatible(last)
            last = q
            qs.append(q)
            s = (1 - u) ** .6 if not tumble else 1 - smooth((u - .7) / .3)
            if eye is not None:
                s = min(s, .042 * (p - V(eye)).length / w)
            sc.append((w * s, w * s, (w + long * v.length * .12) * s) if not tumble else (w * s,) * 3)
            v = v + V((0, 0, g / FPS)) - v * (drag / FPS)
            p = p + v / FPS
            if floor is not None and p.z < floor and v.z < 0:
                p.z, v.z = floor, -v.z * .35
                v.x, v.y = v.x * .7, v.y * .7
        o.rotation_mode = "QUATERNION"
        for path, val, m in (("location", loc, 3), ("rotation_quaternion", qs, 4), ("scale", sc, 3)):
            a = np.array([tuple(x) for x in val])
            for j in range(m):
                samples(o, path, fr, a[:, j], j)
        show([o], start, start + L)
        out.append(o)
    return out


def puffs(f, at, mat, n=14, out=2.4, up=.8, r=(.5, 1.1), life=(28, 46), thick=1., flat=False, seed=0, ring_=0.):
    """Dust or fog that spreads and thins out. flat: along the floor, as after something heavy landed."""
    rnd = random.Random(seed * 77 + int(f))
    obs = spawn("puff", puff_mesh(), mat, n)
    for i, o in enumerate(obs):
        a = TAU * (i + rnd.random()) / n
        L = rnd.randint(*life)
        d = V((math.cos(a), math.sin(a), 0))
        p0 = V(at) + d * ring_ + V((0, 0, rnd.uniform(0, .3)))
        far, high, r1 = out * rnd.uniform(.6, 1.2), up * rnd.uniform(.4, 1.3), rnd.uniform(*r)
        p1 = p0 + d * far + V((0, 0, high))
        move(o, (f, p0, "expo.o"), (f + L, p1))
        s = lambda k: (r1 * k, r1 * k, r1 * k * (.55 if flat else .9))
        size(o, (f, s(.25), "expo.o"), (f + L, s(1.35)))
        level(o, (f, 0, "lin"), (f + 3, thick * rnd.uniform(.7, 1), "sine.io"), (f + L, 0))
        show([o], f, f + L)
    return obs


def shock(f, at, mat, R=6., life=16, tilt=(0, 0, 0), top=1., start=.3):
    """A ring of light that runs outwards."""
    o = spawn("shock", _mesh("disc", lambda: cyl("x", (0, 0, 0), 1., .001, None, seg=96, bev=0)), mat, 1)[0]
    o.location, o.rotation_euler = at, [rad(a) for a in tilt]
    size(o, (f, start, "expo.o"), (f + life, R))
    level(o, (f, top, "quad.o"), (f + life, 0))
    show([o], f, f + life)
    return o


def orb(at, r, mat, name="orb"):
    """A soft glow: light() with shape ball."""
    o = spawn(name, puff_mesh(), mat, 1)[0]
    o.location, o.scale = at, (r,) * 3
    return o


def grow_curve(name, pts, radii, mat, seg=5, flat=None, res=2):
    """A tube that can grow: key bevel_factor_start and bevel_factor_end of its data. flat: a ribbon this wide."""
    c = bpy.data.curves.new(name, "CURVE")
    c.dimensions, c.resolution_u = "3D", res
    c.bevel_resolution = seg
    if flat:
        c.extrude, c.bevel_depth = flat, .012
        c.bevel_resolution = 1
    else:
        c.bevel_depth = 1.
    c.use_fill_caps = True
    c.bevel_factor_mapping_end = c.bevel_factor_mapping_start = "SPLINE"
    c.twist_mode = "Z_UP" if flat else "MINIMUM"
    sp = c.splines.new("POLY")
    sp.points.add(len(pts) - 1)
    rr = lib.lerpl(radii, len(pts))
    for p, co, r in zip(sp.points, pts, rr):
        p.co, p.radius = (*co, 1), r
    o = bpy.data.objects.new(name, c)
    (STATE["coll"] or bpy.context.scene.collection).objects.link(o)
    o.parent = STATE["parent"]
    c.materials.append(mat)
    return o


def grow(ob, *seq):
    keys(ob.data, "bevel_factor_end", seq)


def shrink(ob, *seq):
    keys(ob.data, "bevel_factor_start", seq)


def fresh():
    lib.reset()
    SHAKES.clear()
    FLASHES.clear()
    SPLITS.clear()
