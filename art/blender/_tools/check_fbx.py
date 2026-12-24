"""Reads every exported FBX back and checks what Roblox will receive: size in studs, up = +Y,
front = -Z, one material and one UV set per mesh inside 0-1, triangles per mesh, embedded texture.

Run: blender --background --factory-startup --python-exit-code 1 --python art/blender/_tools/check_fbx.py
"""
import glob
import json
import os

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
EXPORT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "export")
with open(os.path.join(HERE, "build", "geometry.json"), encoding="utf-8") as handle:
    DATA = json.load(handle)

problems, count = [], 0
for entry in DATA["files"]:
    if entry["group"] == "scenes":
        continue
    for asset in entry["assets"]:
        path = os.path.join(EXPORT, entry["group"], asset["name"] + ".fbx")
        bpy.ops.wm.read_factory_settings(use_empty=True)
        # Identity axes: the coordinates below are the ones stored in the file.
        bpy.ops.import_scene.fbx(filepath=path, use_manual_orientation=True, axis_forward="Y", axis_up="Z")
        count += 1
        meshes = [o for o in bpy.data.objects if o.type == "MESH"]
        points = [o.matrix_world @ v.co for o in meshes for v in o.data.vertices]
        # Concept (x, y, z) with front +Z becomes Roblox (-x, y, -z) with front -Z.
        want = [(-p[0], p[1], -p[2]) for prim in asset["prims"] for f in prim["faces"] for p in f]
        for axis in range(3):
            for pick in (min, max):
                got, expected = pick(p[axis] for p in points), pick(p[axis] for p in want)
                if abs(got - expected) > 0.021:  # up to one chamfer width
                    problems.append(f"{asset['name']}: axis {'XYZ'[axis]} {pick.__name__} is {got:.3f}, expected {expected:.3f}")
        for o in meshes:
            if len(o.data.materials) != 1 or len(o.data.uv_layers) != 1:
                problems.append(f"{o.name}: {len(o.data.materials)} materials, {len(o.data.uv_layers)} UV sets")
            elif any(not (0 <= c <= 1) for loop in o.data.uv_layers[0].data for c in loop.uv):
                problems.append(f"{o.name}: UV outside 0-1")
            if sum(len(p.vertices) - 2 for p in o.data.polygons) > 20000:
                problems.append(f"{o.name}: more than 20000 triangles")
            if any(len(p.vertices) > 4 for p in o.data.polygons):
                problems.append(f"{o.name}: n-gon")
        with open(path, "rb") as handle:
            if b"PNG" not in handle.read():
                problems.append(f"{asset['name']}: texture is not embedded")

for entry in DATA["files"]:
    bpy.ops.wm.open_mainfile(filepath=os.path.join(os.path.dirname(HERE), entry["group"], entry["file"] + ".blend"))
    for image in bpy.data.images:
        if image.source == "FILE" and not (image.filepath.startswith("//") and os.path.exists(bpy.path.abspath(image.filepath))):
            problems.append(f"{entry['file']}.blend: texture path {image.filepath}")

print(f"[check] {count} FBX, {len(DATA['files'])} blend, {len(problems)} problems")
for line in problems[:40]:
    print("[check]  ", line)
if problems:
    raise SystemExit(1)
