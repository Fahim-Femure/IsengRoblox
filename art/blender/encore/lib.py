import bpy, bmesh, math, random, os, sys
from mathutils import Vector, Matrix, Euler, Quaternion

rad = math.radians
MATS = {}
STATE = {"parent": None, "coll": None}


def hexrgb(h):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4) for x in c)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()
    STATE["parent"] = None
    STATE["coll"] = bpy.context.scene.collection


def coll(name):
    c = bpy.data.collections.get(name)
    if not c:
        c = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(c)
    return c


def M(name, color="#888888", r=.5, m=0., e=0., ec=None, boost=6., alpha=1., noise=0., nscale=6., coat=0., fade=None):
    """Principled material. e>0 = Neon: camera sees the true colour, the scene receives boost x light."""
    if name in MATS:
        return MATS[name]
    mt = bpy.data.materials.new(name)
    mt.use_nodes = True
    nt = mt.node_tree
    N, L = nt.nodes, nt.links
    out = N.get("Material Output")
    bs = N.get("Principled BSDF")
    if e > 0:
        N.remove(bs)
        em = N.new("ShaderNodeEmission")
        em.inputs[0].default_value = (*hexrgb(ec or color), 1)
        lp = N.new("ShaderNodeLightPath")
        mx = N.new("ShaderNodeMix")
        mx.inputs[2].default_value = boost
        mx.inputs[3].default_value = e
        L.new(lp.outputs["Is Camera Ray"], mx.inputs[0])
        L.new(mx.outputs[0], em.inputs[1])
        last = em.outputs[0]
        if alpha < 1:
            tr = N.new("ShaderNodeBsdfTransparent")
            ms = N.new("ShaderNodeMixShader")
            ms.inputs[0].default_value = alpha
            if fade:
                tc = N.new("ShaderNodeTexCoord")
                vl = N.new("ShaderNodeVectorMath")
                vl.operation = "LENGTH"
                mr = N.new("ShaderNodeMapRange")
                mr.inputs[1].default_value, mr.inputs[2].default_value = fade
                mr.inputs[3].default_value, mr.inputs[4].default_value = alpha, 0
                L.new(tc.outputs["Object"], vl.inputs[0])
                L.new(vl.outputs["Value"], mr.inputs[0])
                L.new(mr.outputs[0], ms.inputs[0])
            L.new(tr.outputs[0], ms.inputs[1])
            L.new(last, ms.inputs[2])
            last = ms.outputs[0]
        L.new(last, out.inputs[0])
        mt["glow"] = 1
    else:
        bs.inputs["Base Color"].default_value = (*hexrgb(color), 1)
        bs.inputs["Roughness"].default_value = r
        bs.inputs["Metallic"].default_value = m
        bs.inputs["Coat Weight"].default_value = coat
        if alpha < 1:
            bs.inputs["Alpha"].default_value = alpha
        if noise > 0:
            tc = N.new("ShaderNodeTexCoord")
            nz = N.new("ShaderNodeTexNoise")
            nz.inputs["Scale"].default_value = nscale
            nz.inputs["Detail"].default_value = 3
            L.new(tc.outputs["Object"], nz.inputs["Vector"])
            hs = N.new("ShaderNodeHueSaturation")
            hs.inputs["Color"].default_value = (*hexrgb(color), 1)
            mr = N.new("ShaderNodeMapRange")
            mr.inputs[1].default_value = .3
            mr.inputs[2].default_value = .7
            mr.inputs[3].default_value = 1 - noise
            mr.inputs[4].default_value = 1 + noise
            L.new(nz.outputs[0], mr.inputs[0])
            L.new(mr.outputs[0], hs.inputs["Value"])
            L.new(hs.outputs[0], bs.inputs["Base Color"])
            bp = N.new("ShaderNodeBump")
            bp.inputs["Strength"].default_value = min(1, noise * 1.2)
            bp.inputs["Distance"].default_value = .03
            L.new(nz.outputs[0], bp.inputs["Height"])
            L.new(bp.outputs[0], bs.inputs["Normal"])
    MATS[name] = mt
    return mt


def finish(me, name, mat, loc=(0, 0, 0), rot=(0, 0, 0), bev=0., seg=1, smooth=38):
    ob = bpy.data.objects.new(name, me)
    (STATE["coll"] or bpy.context.scene.collection).objects.link(ob)
    if mat:
        me.materials.append(mat)
    ob.location = loc
    ob.rotation_euler = [rad(a) for a in rot]
    if STATE["parent"]:
        ob.parent = STATE["parent"]
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
        me.set_sharp_from_angle(angle=rad(smooth))
    if bev > 0:
        b = ob.modifiers.new("bev", "BEVEL")
        b.width = bev
        b.segments = seg
        b.limit_method = "ANGLE"
        b.angle_limit = rad(38)
        b.harden_normals = False
    return ob


def from_bm(bm, name, *a, **k):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    return finish(me, name, *a, **k)


def group(name, loc=(0, 0, 0), rot=(0, 0, 0), scale=1.):
    e = bpy.data.objects.new(name, None)
    (STATE["coll"] or bpy.context.scene.collection).objects.link(e)
    e.location = loc
    e.rotation_euler = [rad(a) for a in rot]
    e.scale = (scale,) * 3 if not hasattr(scale, "__len__") else scale
    if STATE["parent"]:
        e.parent = STATE["parent"]
    return e


class under:
    def __init__(s, g): s.g = g
    def __enter__(s): s.o = STATE["parent"]; STATE["parent"] = s.g; return s.g
    def __exit__(s, *a): STATE["parent"] = s.o


class incoll:
    def __init__(s, n): s.n = n
    def __enter__(s): s.o = STATE["coll"]; STATE["coll"] = coll(s.n)
    def __exit__(s, *a): STATE["coll"] = s.o


def box(n, loc, size, mat, rot=(0, 0, 0), bev=.03, seg=2, taper=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        if taper and v.co.z > 0:
            v.co.x *= taper[0]
            v.co.y *= taper[1]
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    return from_bm(bm, n, mat, loc, rot, min(bev, min(size) * .45), seg)


def cyl(n, loc, r, h, mat, rot=(0, 0, 0), seg=20, r2=None, bev=.02, axis="z"):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=h)
    if axis == "y":
        bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(rad(90), 3, "X"))
    if axis == "x":
        bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(rad(90), 3, "Y"))
    return from_bm(bm, n, mat, loc, rot, min(bev, h * .4, r * .4), 2)


def ico(n, loc, r, mat, scale=(1, 1, 1), sub=2, rot=(0, 0, 0), smooth=0, jitter=0., seed=0):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
    rnd = random.Random(seed)
    for v in bm.verts:
        if jitter:
            v.co *= 1 + rnd.uniform(-jitter, jitter)
        v.co = Vector((v.co.x * scale[0], v.co.y * scale[1], v.co.z * scale[2]))
    return from_bm(bm, n, mat, loc, rot, 0, 1, smooth)


def ball(n, loc, r, mat, scale=(1, 1, 1), rot=(0, 0, 0), seg=24):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=r)
    for v in bm.verts:
        v.co = Vector((v.co.x * scale[0], v.co.y * scale[1], v.co.z * scale[2]))
    return from_bm(bm, n, mat, loc, rot, 0, 1, 60)


def prism(n, pts, depth, mat, loc=(0, 0, 0), rot=(0, 0, 0), bev=.03, seg=2):
    """Outline in local XZ, extruded along Y, centred."""
    bm = bmesh.new()
    f = [bm.verts.new((x, -depth / 2, z)) for x, z in pts]
    b = [bm.verts.new((x, depth / 2, z)) for x, z in pts]
    ff = bm.faces.new(f)
    bf = bm.faces.new(list(reversed(b)))
    k = len(pts)
    for i in range(k):
        bm.faces.new((f[(i + 1) % k], f[i], b[i], b[(i + 1) % k]))
    bm.normal_update()
    if len(pts) > 4:
        bmesh.ops.triangulate(bm, faces=[ff, bf], quad_method="BEAUTY", ngon_method="EAR_CLIP")
    return from_bm(bm, n, mat, loc, rot, bev, seg)


def cr(pts, sub=6, closed=False):
    """Catmull-Rom through points (2D or 3D)."""
    P = [Vector(p) for p in pts]
    n = len(P)
    out = []
    rng = range(n if closed else n - 1)
    for i in rng:
        if closed:
            a, b, c, d = P[(i - 1) % n], P[i], P[(i + 1) % n], P[(i + 2) % n]
        else:
            a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, n - 1)]
        for j in range(sub):
            t = j / sub
            out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed:
        out.append(P[-1])
    return out


def lerpl(vals, n):
    if not hasattr(vals, "__len__"):
        return [vals] * n
    out = []
    for i in range(n):
        t = i / max(1, n - 1) * (len(vals) - 1)
        k = min(int(t), len(vals) - 2)
        out.append(vals[k] + (vals[k + 1] - vals[k]) * (t - k))
    return out


def tube(n, pts, rads, mat, seg=10, sub=6, closed=False, flat=1., cap=True, smooth=50, loc=(0, 0, 0), rot=(0, 0, 0), curve=True):
    P = cr([tuple(p) for p in pts], sub, closed) if curve else [Vector(p) for p in pts]
    R = lerpl(rads, len(P))
    bm = bmesh.new()
    rings = []
    up = None
    cnt = len(P)
    for i, p in enumerate(P):
        if closed:
            t = P[(i + 1) % cnt] - P[i - 1]
        else:
            t = P[min(i + 1, cnt - 1)] - P[max(i - 1, 0)]
        t.normalize()
        if up is None:
            up = Vector((0, 0, 1)) if abs(t.z) < .9 else Vector((0, 1, 0))
        up = (up - t * up.dot(t))
        up = up.normalized() if up.length > 1e-6 else t.orthogonal().normalized()
        s = t.cross(up)
        r = max(R[i], .0004)
        rings.append([bm.verts.new(p + up * math.cos(a) * r * flat + s * math.sin(a) * r)
                      for a in [2 * math.pi * k / seg for k in range(seg)]])
    for i in range(cnt if closed else cnt - 1):
        A, B = rings[i], rings[(i + 1) % cnt]
        for k in range(seg):
            bm.faces.new((A[k], A[(k + 1) % seg], B[(k + 1) % seg], B[k]))
    if cap and not closed:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    return from_bm(bm, n, mat, loc, rot, 0, 1, smooth)


def ring(n, loc, R, r, mat, rot=(0, 0, 0), seg=48, rseg=8, flat=1., arc=None):
    if arc:
        pts = [(R * math.cos(rad(a)), R * math.sin(rad(a)), 0) for a in
               [arc[0] + (arc[1] - arc[0]) * i / seg for i in range(seg + 1)]]
        rr = [0, r, r, r, 0]
        return tube(n, pts, rr, mat, rseg, curve=False, flat=flat, loc=loc, rot=rot)
    pts = [(R * math.cos(2 * math.pi * i / seg), R * math.sin(2 * math.pi * i / seg), 0) for i in range(seg)]
    return tube(n, pts, r, mat, rseg, closed=True, curve=False, flat=flat, loc=loc, rot=rot)


def lathe(n, prof, mat, loc=(0, 0, 0), rot=(0, 0, 0), seg=28, smooth=40, bev=0.):
    bm = bmesh.new()
    rings = []
    for r, z in prof:
        if r < 1e-5:
            rings.append([bm.verts.new((0, 0, z))])
        else:
            rings.append([bm.verts.new((r * math.cos(2 * math.pi * k / seg), r * math.sin(2 * math.pi * k / seg), z)) for k in range(seg)])
    for A, B in zip(rings, rings[1:]):
        for k in range(seg):
            j = (k + 1) % seg
            if len(A) == 1 and len(B) == 1:
                continue
            if len(A) == 1:
                bm.faces.new((A[0], B[j], B[k]))
            elif len(B) == 1:
                bm.faces.new((A[k], A[j], B[0]))
            else:
                bm.faces.new((A[k], A[j], B[j], B[k]))
    return from_bm(bm, n, mat, loc, rot, bev, 1, smooth)


def crystal(n, loc, r, h, mat, rot=(0, 0, 0), seg=6, tip=.3):
    return lathe(n, [(0, 0), (r * .75, 0), (r, h * .25), (r * .85, h * (1 - tip)), (0, h)], mat, loc, rot, seg, 0)


def link(n, a, b, r, mat, seg=8):
    return tube(n, [a, b], r, mat, seg, curve=False)


def star(n, loc, R, mat, k=4, inner=.28, depth=.04, rot=(0, 0, 0)):
    pts = []
    for i in range(k * 2):
        q = R if i % 2 == 0 else R * inner
        a = math.pi * i / k + math.pi / 2
        pts.append((q * math.cos(a), q * math.sin(a)))
    return prism(n, pts, depth, mat, loc, rot, 0)


def all_objs(root):
    out = []
    st = [root]
    while st:
        o = st.pop()
        out.append(o)
        st.extend(o.children)
    return out


def bbox(objs):
    dg = bpy.context.evaluated_depsgraph_get()
    lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
    for o in objs:
        if o.type != "MESH":
            continue
        ev = o.evaluated_get(dg)
        for c in ev.bound_box:
            w = ev.matrix_world @ Vector(c)
            lo = Vector(map(min, lo, w))
            hi = Vector(map(max, hi, w))
    return lo, hi


# ---------------------------------------------------------------- render
def setup(res=1024, samples=64, world=.42, wcol="#D9D3CC"):
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    p = bpy.context.preferences.addons["cycles"].preferences
    try:
        p.compute_device_type = "OPTIX"
        p.get_devices()
        for d in p.devices:
            d.use = d.type != "CPU"
        s.cycles.device = "GPU"
    except Exception as ex:
        print("GPU off", ex)
    s.cycles.samples = samples
    s.cycles.use_denoising = True
    s.cycles.denoiser = "OPENIMAGEDENOISE"
    s.cycles.max_bounces = 6
    s.cycles.transparent_max_bounces = 24
    s.cycles.sample_clamp_indirect = 4
    s.render.film_transparent = True
    r = res if hasattr(res, "__len__") else (res, res)
    s.render.resolution_x, s.render.resolution_y = r
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    s.view_settings.view_transform = "Standard"
    s.render.use_persistent_data = True
    w = bpy.data.worlds.new("W")
    s.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (*hexrgb(wcol), 1)
    bg.inputs[1].default_value = world


def area(loc, target, size, power, color="#FFFFFF"):
    l = bpy.data.lights.new("L", "AREA")
    l.size = size
    l.energy = power
    l.color = hexrgb(color)
    o = bpy.data.objects.new("L", l)
    bpy.context.scene.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    o.visible_camera = False
    return o


def spot(loc, target, power, color="#FFFFFF", angle=40, blend=.5, size=.2):
    l = bpy.data.lights.new("S", "SPOT")
    l.energy = power
    l.color = hexrgb(color)
    l.spot_size = rad(angle)
    l.spot_blend = blend
    l.shadow_soft_size = size
    o = bpy.data.objects.new("S", l)
    bpy.context.scene.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    return o


def camera(loc, target, lens=70, shift=(0, 0)):
    c = bpy.data.cameras.new("CAM")
    c.lens = lens
    c.shift_x, c.shift_y = shift
    o = bpy.data.objects.new("CAM", c)
    bpy.context.scene.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = o
    return o


def render(path):
    s = bpy.context.scene
    s.render.filepath = path
    bpy.ops.render.render(write_still=True)
    assert os.path.getsize(path) > 500, path


def is_glow(o):
    return o.type == "MESH" and o.data.materials and o.data.materials[0] and o.data.materials[0].get("glow")


def passes(out, body_objs, aura_objs, base, which="bag"):
    """b = body, a = aura (body as holdout), g = glowing parts of the body."""
    s = bpy.context.scene
    X, Y = s.render.resolution_x, s.render.resolution_y
    if "b" in which:
        for o in aura_objs:
            o.visible_camera = False
        render(f"{out}/{base}_body.png")
        for o in aura_objs:
            o.visible_camera = True
    smp = s.cycles.samples
    s.cycles.samples = max(16, smp // 2)
    if "a" in which and aura_objs:
        for o in body_objs:
            o.is_holdout = True
        render(f"{out}/{base}_aura.png")
        for o in body_objs:
            o.is_holdout = False
    if "g" in which:
        s.render.resolution_x, s.render.resolution_y = X // 2, Y // 2
        for o in aura_objs:
            o.visible_camera = False
        for o in body_objs:
            o.is_holdout = not is_glow(o)
        render(f"{out}/{base}_glow.png")
        for o in body_objs:
            o.is_holdout = False
        for o in aura_objs:
            o.visible_camera = True
        s.render.resolution_x, s.render.resolution_y = X, Y
    s.cycles.samples = smp
