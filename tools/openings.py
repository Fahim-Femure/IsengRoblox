"""Draws what tools/openings.luau wrote down, to look at the openings of the Encore cases without Roblox Studio. Runs
inside Blender 4.2, with Roblox Studio installed (two of its own pictures of light are used):

    blender -b --factory-startup -P tools/openings.py -- forgefire.json folder [width height] [frame ..]

The parts, their colours, the lamps, the glows and the camera are those of the game. How Roblox lights them is not known
here, only guessed: a lamp gets weaker in a straight line up to its range (D61).
"""
import glob
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
data = json.load(open(args[0], encoding="utf-8"))
folder = args[1]
wide, high = (int(args[2]), int(args[3])) if len(args) > 3 else (640, 360)
only = [int(a) for a in args[4:]]
os.makedirs(folder, exist_ok=True)

TURN = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def linear(c):
    return [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c]


def hexed(h):
    h = h.lstrip("#")
    return linear([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


# ---------------------------------------------------------------- shapes
def mesh(name, v, f, smooth=False):
    me = bpy.data.meshes.new(name)
    me.from_pydata(v, [], f)
    for p in me.polygons:
        p.use_smooth = smooth and len(p.vertices) == 4
    me.materials.append(None)
    return me


def cylinder(n=24):  # along x, as in Roblox
    v, f = [], []
    for i in range(n):
        a = 2 * math.pi * i / n
        v += [(-.5, .5 * math.cos(a), .5 * math.sin(a)), (.5, .5 * math.cos(a), .5 * math.sin(a))]
    for i in range(n):
        j = (i + 1) % n
        f.append((2 * i, 2 * j, 2 * j + 1, 2 * i + 1))
    return v, f + [tuple(2 * i for i in reversed(range(n))), tuple(2 * i + 1 for i in range(n))]


def ball(n=20, m=12):
    v, f = [(0, .5, 0)], []
    for k in range(1, m):
        b = math.pi * k / m
        v += [(.5 * math.sin(b) * math.cos(2 * math.pi * i / n), .5 * math.cos(b), .5 * math.sin(b) * math.sin(2 * math.pi * i / n)) for i in range(n)]
    v.append((0, -.5, 0))
    for i in range(n):
        j = (i + 1) % n
        f.append((0, 1 + j, 1 + i))
        for k in range(m - 2):
            a, b = 1 + k * n, 1 + (k + 1) * n
            f.append((a + i, a + j, b + j, b + i))
        f.append((1 + (m - 2) * n + i, 1 + (m - 2) * n + j, len(v) - 1))
    return v, f


h = .5
SHAPES = {
    "Block": mesh("Block", [(x, y, z) for x in (-h, h) for y in (-h, h) for z in (-h, h)], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]),
    "WedgePart": mesh("WedgePart", [(-h, -h, -h), (h, -h, -h), (-h, -h, h), (h, -h, h), (-h, h, h), (h, h, h)], [(0, 1, 3, 2), (2, 3, 5, 4), (0, 4, 5, 1), (0, 2, 4), (1, 5, 3)]),
    "Cylinder": mesh("Cylinder", *cylinder(), True),
    "Ball": mesh("Ball", *ball(), True),
}
SHAPES["Sphere"] = SHAPES["Ball"]


# ---------------------------------------------------------------- surfaces: the colour comes from the object
def surface(kind, clear):
    m = bpy.data.materials.new(kind)
    m.use_nodes = True
    N, L = m.node_tree.nodes, m.node_tree.links
    b, info = N["Principled BSDF"], N.new("ShaderNodeObjectInfo")
    if kind == "Neon":
        b.inputs["Base Color"].default_value = (0, 0, 0, 1)
        b.inputs["Specular IOR Level"].default_value = 0
        b.inputs["Emission Strength"].default_value = 1.15
        L.new(info.outputs["Color"], b.inputs["Emission Color"])
    else:
        L.new(info.outputs["Color"], b.inputs["Base Color"])
        b.inputs["Roughness"].default_value = {"Metal": .34, "Glass": .12}.get(kind, .5)
        b.inputs["Metallic"].default_value = .55 if kind == "Metal" else 0
        b.inputs["Specular IOR Level"].default_value = .3
    if clear:
        L.new(info.outputs["Alpha"], b.inputs["Alpha"])
        m.surface_render_method = "BLENDED"
    return m


SURFACES = {(k, c): surface(k, c) for k in ("Neon", "Metal", "Glass", "SmoothPlastic") for c in (False, True)}


def picture(name):
    """One of the pictures that come with Roblox Studio."""
    found = sorted(glob.glob(os.path.join(os.environ.get("LOCALAPPDATA", ""), "Roblox", "Versions", "*", "content", "textures", "particles", name)))
    assert found, "Roblox Studio is not installed here: " + name
    image = bpy.data.images.load(found[-1])
    image.alpha_mode = "CHANNEL_PACKED"
    return image


PICTURE = {"glow": picture("explosion01_implosion_main.dds"), "smoke": picture("smoke_main.dds")}


def sheet(kind):
    """Light that only adds, on a plane from -1 to 1 (smoke covers). The colour is that of the object, its alpha how
    strong it is, divided by 4. A ray gets the widths of its two ends."""
    m = bpy.data.materials.new(kind)
    m.use_nodes = True
    m.surface_render_method = "BLENDED"
    N, L = m.node_tree.nodes, m.node_tree.links
    N.remove(N["Principled BSDF"])
    tc, sep, info = N.new("ShaderNodeTexCoord"), N.new("ShaderNodeSeparateXYZ"), N.new("ShaderNodeObjectInfo")
    L.new(tc.outputs["Object"], sep.inputs[0])

    def op(kind_, a, b=None):
        n = N.new("ShaderNodeMath")
        n.operation = kind_
        for i, x in enumerate((a, b)):
            if x is not None:
                if hasattr(x, "links"):
                    L.new(x, n.inputs[i])
                else:
                    n.inputs[i].default_value = x
        return n.outputs[0]
    x, y, ends = sep.outputs[0], sep.outputs[1], None
    if kind == "cone":
        ends = N.new("ShaderNodeMapRange")
        L.new(y, ends.inputs[0])
        x = op("DIVIDE", x, ends.outputs[0])
    if kind == "ring":  # the lines of CaseSet, on a sheet that reaches out to 1.25
        r = op("MULTIPLY", op("SQRT", op("ADD", op("MULTIPLY", x, x), op("MULTIPLY", y, y))), 1.25)
        f = op("MULTIPLY", r, 0.)
        for thick, clear in ((8, 0), (18, .6), (34, .8), (58, .91)):
            band = op("MULTIPLY", op("GREATER_THAN", r, .88), op("LESS_THAN", r, .88 + thick * .0061))
            f = op("ADD", f, op("MULTIPLY", band, 1 - clear))
    else:  # the picture Roblox has; for a ray half of it (y from the lamp, 0, to its end, 1)
        tex, com = N.new("ShaderNodeTexImage"), N.new("ShaderNodeCombineXYZ")
        tex.image, tex.extension = PICTURE["smoke" if kind == "smoke" else "glow"], "CLIP"
        L.new(op("ADD", op("MULTIPLY", x, .5), .5), com.inputs[0])
        L.new(op("ADD", op("MULTIPLY", y, .5), .5), com.inputs[1])
        L.new(com.outputs[0], tex.inputs[0])
        f = tex.outputs[1]
    f = op("MULTIPLY", f, op("MULTIPLY", info.outputs["Alpha"], 4.))
    tr, em = N.new("ShaderNodeBsdfTransparent"), N.new("ShaderNodeEmission")
    L.new(info.outputs["Color"], em.inputs[0])
    if kind == "smoke":
        last = N.new("ShaderNodeMixShader")
        em.inputs[1].default_value = .35
        L.new(f, last.inputs[0])
        L.new(tr.outputs[0], last.inputs[1])
        L.new(em.outputs[0], last.inputs[2])
    else:
        last = N.new("ShaderNodeAddShader")
        L.new(f, em.inputs[1])
        L.new(em.outputs[0], last.inputs[0])
        L.new(tr.outputs[0], last.inputs[1])
    L.new(last.outputs[0], N["Material Output"].inputs[0])
    return m, ends


# ---------------------------------------------------------------- the picture
scene.render.engine = "BLENDER_EEVEE_NEXT"
e = scene.eevee
e.taa_render_samples = 12 if wide > 200 else 4
e.use_shadows = wide > 200
scene.render.resolution_x, scene.render.resolution_y = wide, high
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("w")
world.use_nodes = True
scene.world = world
world.node_tree.nodes["Background"].inputs[0].default_value = (*hexed(data["ambient"]), 1)
scene.use_nodes = True
N, L = scene.node_tree.nodes, scene.node_tree.links
ex, gl = N.new("CompositorNodeExposure"), N.new("CompositorNodeGlare")
gl.glare_type, gl.quality, gl.threshold, gl.size, gl.mix = "BLOOM", "MEDIUM", .9, 6, -.55
L.new(N["Render Layers"].outputs[0], ex.inputs[0])
L.new(ex.outputs[0], gl.inputs[0])
L.new(gl.outputs[0], N["Composite"].inputs[0])
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
cam.data.sensor_fit = "VERTICAL"
cam.data.clip_end, cam.data.clip_start = 300, .05
scene.collection.objects.link(cam)
scene.camera = cam
strength = data["strength"]


def cframe(c):
    return Matrix(((c[3], c[4], c[5], c[0]), (c[6], c[7], c[8], c[1]), (c[9], c[10], c[11], c[2]), (0, 0, 0, 1)))


class Pool:
    """Objects that are used again in every picture."""

    def __init__(s, make):
        s.make, s.all, s.used = make, [], 0

    def take(s):
        if s.used == len(s.all):
            o = s.make()
            scene.collection.objects.link(o)
            s.all.append(o)
        o = s.all[s.used]
        o.hide_render = False
        s.used += 1
        return o

    def rest(s):
        for o in s.all[s.used:]:
            o.hide_render = True
        s.used = 0


def new_part():
    o = bpy.data.objects.new("p", SHAPES["Block"])
    o.material_slots[0].link = "OBJECT"
    return o


SHEETS, RAYS = {}, {}


def new_sheet(kind):
    me = bpy.data.meshes.new(kind)
    low = 0 if kind == "cone" else -1
    me.from_pydata([(-1, low, 0), (1, low, 0), (1, 1, 0), (-1, 1, 0)], [], [(0, 1, 2, 3)])
    if kind == "cone" or kind not in SHEETS:
        SHEETS[kind] = sheet(kind)
    m, ends = SHEETS[kind]
    me.materials.append(m)
    o = bpy.data.objects.new(kind, me)
    o.visible_shadow = False
    if ends:
        RAYS[o.name] = ends
    return o


parts = Pool(new_part)
lamps = {k: Pool(lambda k=k: bpy.data.objects.new("l", bpy.data.lights.new("l", k))) for k in ("POINT", "SPOT")}
glows = {k: Pool(lambda k=k: new_sheet(k)) for k in ("ball", "smoke", "cone", "ring")}

for pic in data["pictures"]:
    if only and pic["frame"] not in only:
        continue
    for p in pic["parts"]:
        o = parts.take()
        me = SHAPES.get(p["shape"], SHAPES["Block"])
        if o.data != me:
            o.data = me
            o.material_slots[0].link = "OBJECT"
        size = p["size"]
        if p["shape"] == "Ball":
            size = [min(size)] * 3
        elif p["shape"] == "Cylinder":
            size = [size[0], min(size[1:]), min(size[1:])]
        o.matrix_world = TURN @ cframe(p["at"]) @ Matrix.Diagonal((*size, 1))
        o.material_slots[0].material = SURFACES.get((p["material"], p["clear"] > 0), SURFACES["SmoothPlastic", False])
        o.color = (*linear(p["color"]), 1 - p["clear"])
    eye = cframe(pic["camera"])
    cam.matrix_world = TURN @ eye
    cam.data.angle_y = math.radians(pic["view"])
    cam.data.dof.use_dof = pic["focus"] > 0 and wide > 200
    cam.data.dof.focus_distance, cam.data.dof.aperture_fstop = max(pic["focus"], .1), 2.4
    for l in pic["lamps"]:
        o = lamps["POINT" if l["kind"] == "PointLight" else "SPOT"].take()
        d, far = o.data, l["range"] / 2.4
        d.energy = l["power"] * (1 - 1 / 2.4) * 4 * math.pi ** 2 * far ** 2
        d.color, d.shadow_soft_size, d.use_shadow, d.specular_factor = linear(l["color"]), .3, l["shadow"], .4
        if d.type == "SPOT":
            d.spot_size, d.spot_blend = math.radians(min(l["angle"], 178)), .5
        o.matrix_world = TURN @ cframe(l["at"])
    at = TURN @ eye.translation
    for g in pic["glows"]:
        kind = g["kind"]
        o = glows[kind].take()
        k = {"smoke": "smoke", "cone": "ray", "ring": "ring"}.get(kind, "glow")
        o.color = (*linear(g["color"]), min(g["power"] * strength[k], 4) / 4)
        p, q = TURN @ Vector(g["from"]), TURN @ Vector(g["to"])
        if kind == "cone":
            y = q - p
            x = y.cross(at - (p + q) / 2).normalized()
            a, b = max(g["a"] * 1.8, .01), max(g["b"] * 1.8, .01)  # as in CaseSet
            for v, w in zip(o.data.vertices, (-a, a, b, -b)):
                v.co.x = w
            o.data.update()
            ends = RAYS[o.name]
            ends.inputs[3].default_value, ends.inputs[4].default_value = a, b
            o.matrix_world = Matrix.LocRotScale(p, Matrix((x, y.normalized(), x.cross(y.normalized()))).transposed(), (1, y.length, 1))
        elif kind == "ring":
            n = (TURN.to_3x3() @ Vector(g["to"])).normalized()
            o.matrix_world = Matrix.LocRotScale(p, n.to_track_quat("Z", "Y"), (g["a"] * 1.25, g["a"] * 1.25, 1))
        else:
            w = 1.25 if kind == "smoke" else 1.5
            o.matrix_world = Matrix.LocRotScale(p, cam.matrix_world.to_quaternion(), (g["a"] * w, g["b"] * w, 1))
    for pool in (parts, *lamps.values(), *glows.values()):
        pool.rest()
    ex.inputs[1].default_value = pic["flash"]
    scene.render.filepath = os.path.join(os.path.abspath(folder), f"{data['item']}_{pic['frame']:03d}.png")
    bpy.ops.render.render(write_still=True)
    print("DREW", data["item"], pic["frame"], len(pic["parts"]), "parts", len(pic["lamps"]), "lamps", len(pic["glows"]), "glows", flush=True)
