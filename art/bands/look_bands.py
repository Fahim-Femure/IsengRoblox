"""Draws the special bands in a small studio with real light and shadow. Runs inside Blender 4.2:

    blender -b --factory-startup -P art/bands/look_bands.py -- scene.json picture.png  x y z  x y z  lens width height [dark] [samples]

Camera position and target in studs, as in Roblox (y is up, the figures look along -Z). `dark`: only the outlines.
The parts come from build.py (--picture), or from the game's own code (tools/bands.luau).
"""
import json
import math
import sys

import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
source, out = args[0], args[1]
n = [float(a) for a in args[2:11]]
dark = "dark" in args[11:]
samples = next((int(a) for a in args[11:] if a.isdigit()), 48)
data = json.load(open(source, encoding="utf-8"))
parts = data["parts"] if isinstance(data, dict) else data
ground = data.get("ground", "#CFC4B4") if isinstance(data, dict) else "#CFC4B4"
sky = data.get("sky", "#DCD6CE") if isinstance(data, dict) else "#DCD6CE"

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
TURN = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox (y up) to Blender (z up)


def cylinder(k=28):
    v, f = [], []
    for i in range(k):
        a = 2 * math.pi * i / k
        v += [(-0.5, 0.5 * math.cos(a), 0.5 * math.sin(a)), (0.5, 0.5 * math.cos(a), 0.5 * math.sin(a))]
    for i in range(k):
        j = (i + 1) % k
        f.append((2 * i, 2 * j, 2 * j + 1, 2 * i + 1))
    return v, f + [tuple(2 * i for i in reversed(range(k))), tuple(2 * i + 1 for i in range(k))]


def sphere(k=24, m=14):
    v, f = [(0, 0.5, 0)], []
    for q in range(1, m):
        b = math.pi * q / m
        v += [(0.5 * math.sin(b) * math.cos(2 * math.pi * i / k), 0.5 * math.cos(b), 0.5 * math.sin(b) * math.sin(2 * math.pi * i / k)) for i in range(k)]
    v.append((0, -0.5, 0))
    for i in range(k):
        j = (i + 1) % k
        f.append((0, 1 + j, 1 + i))
        for q in range(m - 2):
            a, b = 1 + q * k, 1 + (q + 1) * k
            f.append((a + i, a + j, b + j, b + i))
        last = 1 + (m - 2) * k
        f.append((last + i, last + j, len(v) - 1))
    return v, f


h = 0.5
SHAPES = {
    "Block": ([(x, y, z) for x in (-h, h) for y in (-h, h) for z in (-h, h)],
              [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]),
    "WedgePart": ([(-h, -h, -h), (h, -h, -h), (-h, -h, h), (h, -h, h), (-h, h, h), (h, h, h)],
                  [(0, 1, 3, 2), (2, 3, 5, 4), (0, 4, 5, 1), (0, 2, 4), (1, 5, 3)]),
    "CornerWedgePart": ([(-h, -h, -h), (h, -h, -h), (-h, -h, h), (h, -h, h), (h, h, -h)],
                        [(0, 1, 3, 2), (0, 4, 1), (1, 4, 3), (3, 4, 2), (2, 4, 0)]),
    "Cylinder": cylinder(), "Ball": sphere(),
}
SHAPES["Sphere"], SHAPES["Wedge"] = SHAPES["Ball"], SHAPES["WedgePart"]
ROUND = {"Cylinder", "Ball", "Sphere"}


def linear(c): return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
def rgb(hex_): return linear([int(hex_.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4)])


known = {}


def material(color, kind, clear):
    key = (tuple(round(c, 3) for c in color), kind, round(clear, 2))
    if key in known:
        return known[key]
    m = bpy.data.materials.new(kind)
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    node = nodes["Principled BSDF"]
    c = linear(color)
    node.inputs["Base Color"].default_value = (*c, 1)
    node.inputs["Roughness"].default_value = {"Metal": 0.32, "Glass": 0.08, "Fabric": 0.95}.get(kind, 0.5)
    node.inputs["Metallic"].default_value = 0.75 if kind == "Metal" else 0
    node.inputs["Specular IOR Level"].default_value = 0.35
    if kind == "Neon":
        node.inputs["Emission Color"].default_value = (*c, 1)
        node.inputs["Emission Strength"].default_value = 2.2 * (1 - clear)
    if clear > 0:
        node.inputs["Alpha"].default_value = 1 - clear
    if dark:
        for l in list(links):
            links.remove(l)
        e = nodes.new("ShaderNodeEmission")
        e.inputs[0].default_value = (0.02, 0.02, 0.025, 1)
        links.new(e.outputs[0], nodes["Material Output"].inputs[0])
    known[key] = m
    return m


groups = {}
for p in parts:
    if p["clear"] >= 0.98 or dark and p["clear"] > 0.6:
        continue
    v0, f0 = SHAPES.get(p["shape"], SHAPES["Block"])
    c, size = p["at"], p["size"]
    if p["shape"] == "Ball":
        size = [min(size)] * 3
    elif p["shape"] == "Cylinder":
        size = [size[0], min(size[1:]), min(size[1:])]
    full = TURN @ Matrix(((c[3], c[4], c[5], c[0]), (c[6], c[7], c[8], c[1]), (c[9], c[10], c[11], c[2]), (0, 0, 0, 1))) @ Matrix.Diagonal((*size, 1))
    key = (tuple(p["color"]), p["material"], p["clear"], p["shape"] in ROUND)
    v, f = groups.setdefault(key, ([], []))
    start = len(v)
    v.extend(tuple(full @ Vector(x)) for x in v0)
    f.extend(tuple(start + i for i in face) for face in f0)
for (color, kind, clear, is_round), (v, f) in groups.items():
    mesh = bpy.data.meshes.new(kind)
    mesh.from_pydata(v, [], f)
    mesh.materials.append(material(color, kind, clear))
    if is_round:
        mesh.shade_smooth()
        mesh.set_sharp_from_angle(angle=math.radians(40))
    scene.collection.objects.link(bpy.data.objects.new(kind, mesh))

world = bpy.data.worlds.new("sky")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (*(rgb(sky) if not dark else (1, 1, 1)), 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.62 if not dark else 1
scene.world = world


def thing(name, data_):
    o = bpy.data.objects.new(name, data_)
    scene.collection.objects.link(o)
    return o


eye, target = TURN @ Vector(n[0:3]), TURN @ Vector(n[3:6])
if not dark:
    # a floor that bends up into the wall behind them
    r, back, wide = 6.0, 9.0, 120.0
    prof = [(-60, 0)] + [(back + r * math.sin(a), r - r * math.cos(a)) for a in (math.pi / 2 * k / 10 for k in range(11))] + [(back + r, 70)]
    vs = [(x, y, z) for y, z in prof for x in (-wide, wide)]
    floor = bpy.data.meshes.new("floor")
    floor.from_pydata(vs, [], [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(len(prof) - 1)])
    floor.shade_smooth()
    fm = bpy.data.materials.new("floor")
    fm.use_nodes = True
    fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*rgb(ground), 1)
    fm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
    floor.materials.append(fm)
    thing("floor", floor)
    # Roblox: the figures look along -Z, which is towards +Y... here the front is at -Y after TURN turns -Z to +Y
    if (eye - target).y > 0:
        bpy.data.objects["floor"].rotation_euler = (0, 0, math.pi)
    front = 1 if (eye - target).y > 0 else -1

    def area(at, size, power, color, aim=(0, 0, 2.6)):
        l = bpy.data.lights.new("a", "AREA")
        l.size, l.energy, l.color = size, power, color
        o = thing("a", l)
        o.location = (at[0] * front, at[1] * front, at[2])
        o.rotation_euler = (Vector(aim) - o.location).to_track_quat("-Z", "Y").to_euler()

    area((11, 13, 15), 7, 3300, (1, 0.93, 0.82))  # the key, from the front
    area((-15, 8, 7), 9, 700, (0.78, 0.86, 1))  # its shadow side
    area((-6, -7, 13), 6, 1900, (1, 0.86, 0.7))  # an edge of light from behind

camera = thing("camera", bpy.data.cameras.new("camera"))
scene.camera = camera
camera.location = eye
camera.rotation_euler = (target - eye).to_track_quat("-Z", "Y").to_euler()
camera.data.lens = n[6]
camera.data.clip_end = 2000
scene.render.resolution_x, scene.render.resolution_y = int(n[7]), int(n[8])
scene.render.engine = "CYCLES"
prefs = bpy.context.preferences.addons["cycles"].preferences
for kind in ("OPTIX", "CUDA"):
    try:
        prefs.compute_device_type = kind
        prefs.get_devices()
        for d in prefs.devices:
            d.use = d.type != "CPU"
        scene.cycles.device = "GPU"
        break
    except Exception as problem:
        print("no", kind, problem)
scene.cycles.samples = 4 if dark else samples
scene.cycles.use_denoising = not dark
scene.cycles.max_bounces = 5
scene.cycles.transparent_max_bounces = 16
scene.view_settings.view_transform = "Standard"
scene.render.image_settings.file_format = "PNG" if out.endswith(".png") else "JPEG"
scene.render.image_settings.quality = 92
scene.render.filepath = out
bpy.ops.render.render(write_still=True)
print("drew", len(parts), "parts to", out)
