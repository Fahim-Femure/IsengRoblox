"""Draws the parts from tools/look.luau. Runs inside Blender:

    blender -b -P tools/look.py -- town.json picture.png  x y z  x y z  [lens] [width height]

Camera position and target are in studs, as in Roblox (y is up). Plain colours, no textures: for shapes and places.
Several pictures from one file: separate them with "+": picture2.png x y z x y z ...
"""
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1 :]
source, shots, shot = args[0], [], []
for a in args[1:]:
    if a == "+":
        shots.append(shot)
        shot = []
    else:
        shot.append(a)
shots.append(shot)

parts = json.load(open(source, encoding="utf-8"))
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# Roblox: x right, y up, z towards the viewer. Blender: z up.
TURN = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def solid(name, vertices, faces, smooth=False):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    for face in mesh.polygons:
        face.use_smooth = smooth
    return mesh.vertices, mesh.polygons, mesh


def cylinder(n=20):  # along x, as in Roblox
    v, f = [], []
    for i in range(n):
        a = 2 * math.pi * i / n
        v += [(-0.5, 0.5 * math.cos(a), 0.5 * math.sin(a)), (0.5, 0.5 * math.cos(a), 0.5 * math.sin(a))]
    for i in range(n):
        j = (i + 1) % n
        f.append((2 * i, 2 * j, 2 * j + 1, 2 * i + 1))
    f.append(tuple(2 * i for i in reversed(range(n))))
    f.append(tuple(2 * i + 1 for i in range(n)))
    return v, f


def ball(n=14, m=9):
    v, f = [(0, 0.5, 0)], []
    for k in range(1, m):
        b = math.pi * k / m
        for i in range(n):
            a = 2 * math.pi * i / n
            v.append((0.5 * math.sin(b) * math.cos(a), 0.5 * math.cos(b), 0.5 * math.sin(b) * math.sin(a)))
    v.append((0, -0.5, 0))
    for i in range(n):
        j = (i + 1) % n
        f.append((0, 1 + j, 1 + i))
        for k in range(m - 2):
            a, b = 1 + k * n, 1 + (k + 1) * n
            f.append((a + i, a + j, b + j, b + i))
        last = 1 + (m - 2) * n
        f.append((last + i, last + j, len(v) - 1))
    return v, f


h = 0.5
SHAPES = {
    "Block": (
        [(x, y, z) for x in (-h, h) for y in (-h, h) for z in (-h, h)],
        [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)],
    ),
    # Sloping face up and to the front (-z), the back (+z) is upright.
    "WedgePart": (
        [(-h, -h, -h), (h, -h, -h), (-h, -h, h), (h, -h, h), (-h, h, h), (h, h, h)],
        [(0, 1, 3, 2), (2, 3, 5, 4), (0, 4, 5, 1), (0, 2, 4), (1, 5, 3)],
    ),
    # The corner stands at +x, -z.
    "CornerWedgePart": (
        [(-h, -h, -h), (h, -h, -h), (-h, -h, h), (h, -h, h), (h, h, -h)],
        [(0, 1, 3, 2), (0, 4, 1), (1, 4, 3), (3, 4, 2), (2, 4, 0)],
    ),
    "Cylinder": cylinder(),
    "Ball": ball(),
}
SHAPES["Sphere"] = SHAPES["Ball"]
SHAPES["Wedge"] = SHAPES["WedgePart"]

GLOW = {"Neon"}
SHINE = {"Glass": 0.15, "Metal": 0.35, "Foil": 0.3, "DiamondPlate": 0.4}
materials = {}


def material(color, kind, clear):
    key = (round(color[0], 3), round(color[1], 3), round(color[2], 3), kind, round(clear, 2))
    if key in materials:
        return materials[key]
    m = bpy.data.materials.new(kind)
    m.use_nodes = True
    node = m.node_tree.nodes["Principled BSDF"]
    linear = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in color]
    node.inputs["Base Color"].default_value = (*linear, 1)
    node.inputs["Roughness"].default_value = SHINE.get(kind, 0.85)
    if kind in GLOW:
        node.inputs["Emission"].default_value = (*linear, 1)
        node.inputs["Emission Strength"].default_value = 1.6
    if clear > 0:
        node.inputs["Alpha"].default_value = 1 - clear
        m.blend_method = "BLEND"
        m.shadow_method = "NONE"
    materials[key] = m
    return m


# One mesh per material keeps thousands of parts quick.
groups = {}
for p in parts:
    if p["clear"] >= 0.98:
        continue
    shape = SHAPES.get(p["shape"], SHAPES["Block"])
    c = p["at"]
    place = Matrix(
        ((c[3], c[4], c[5], c[0]), (c[6], c[7], c[8], c[1]), (c[9], c[10], c[11], c[2]), (0, 0, 0, 1))
    )
    size = p["size"]
    if p["shape"] == "Ball":
        size = [min(size)] * 3
    elif p["shape"] == "Cylinder":
        size = [size[0], min(size[1], size[2]), min(size[1], size[2])]
    full = TURN @ place @ Matrix.Diagonal((*size, 1))
    key = (tuple(p["color"]), p["material"], p["clear"])
    v, f = groups.setdefault(key, ([], []))
    start = len(v)
    v.extend(tuple(full @ Vector(x)) for x in shape[0])
    f.extend(tuple(start + i for i in face) for face in shape[1])
for (color, kind, clear), (v, f) in groups.items():
    mesh = bpy.data.meshes.new(kind)
    mesh.from_pydata(v, [], f)
    mesh.materials.append(material(color, kind, clear))
    scene.collection.objects.link(bpy.data.objects.new(kind, mesh))

# Nothing lies under the parts: a hole in the ground shows the sky.
sky = os.environ.get("LOOK_SKY")  # how bright a grey sky is, instead of the blue one
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy = 3.2
sun.data.angle = 0.03
sun.rotation_euler = (math.radians(48), math.radians(12), math.radians(35))
if sky:  # a light from the front, as in a studio
    sun.rotation_euler = (math.radians(52), 0, math.radians(205))
scene.collection.objects.link(sun)
world = bpy.data.worlds.new("sky")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (*(3 * [float(sky)]), 1) if sky else (0.5, 0.68, 0.9, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
scene.world = world

camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
camera.data.clip_end = 4000
scene.collection.objects.link(camera)
scene.camera = camera
scene.render.engine = "BLENDER_EEVEE"
scene.eevee.taa_render_samples = 16
scene.eevee.use_gtao = True
scene.eevee.gtao_distance = 6
scene.eevee.shadow_cascade_size = "2048"
scene.view_settings.view_transform = "Standard"

scene.render.film_transparent = "LOOK_CUT" in os.environ  # nothing behind the parts
if scene.render.film_transparent:
    scene.render.image_settings.color_mode = "RGBA"
for shot in shots:
    n = [float(a) for a in shot[1:]]
    eye = TURN @ Vector((n[0], n[1], n[2]))
    target = TURN @ Vector((n[3], n[4], n[5]))
    camera.location = eye
    camera.rotation_euler = (target - eye).to_track_quat("-Z", "Y").to_euler()
    camera.data.lens = n[6] if len(n) > 6 else 24
    scene.render.resolution_x = int(n[7]) if len(n) > 7 else 1400
    scene.render.resolution_y = int(n[8]) if len(n) > 8 else 700
    scene.render.filepath = shot[0]
    bpy.ops.render.render(write_still=True)
print("drew", len(parts), "parts,", len(shots), "pictures")
