"""Packs many assets into a few FBX files for the Roblox Importer.

Every imported file costs one permission request, and Roblox refuses more than about 15 a minute
(the refused models are skipped without an error in the queue). In a pack each asset is a null node
named after the asset with its meshes below it, all at the scene origin.

Run: blender --background --factory-startup --python-exit-code 1 --python art/blender/_tools/make_packs.py -- <out dir> [name filter]
"""
import json
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
BLEND_DIR = os.path.dirname(HERE)
ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT, FILTER = ARGS[0], ARGS[1:]
MAX_MESHES = 120

with open(os.path.join(HERE, "build", "geometry.json"), encoding="utf-8") as handle:
    DATA = json.load(handle)

packs = {}
for entry in DATA["files"]:
    if entry["group"] == "scenes" or (FILTER and not any(f in entry["file"] for f in FILTER)):
        continue
    kind = "characters" if any(a.get("character") for a in entry["assets"]) else "map" if entry["group"] == "map" else "props"
    packs.setdefault(kind, []).append(entry)

os.makedirs(OUT, exist_ok=True)


def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def write(kind, number, roots):
    bpy.ops.object.select_all(action="DESELECT")
    for root in roots:
        root.location = (0, 0, 0)
        root.select_set(True)
        for child in root.children:
            if child.type == "MESH":
                child.select_set(True)
    path = os.path.join(OUT, f"PACK_{kind}_{number:02d}.fbx")
    bpy.ops.export_scene.fbx(
        filepath=path, use_selection=True, object_types={"MESH", "EMPTY"}, path_mode="COPY", embed_textures=True,
        apply_scale_options="FBX_SCALE_UNITS", axis_forward="Z", axis_up="Y", bake_anim=False,
        mesh_smooth_type="FACE", use_mesh_modifiers=True,
    )
    meshes = sum(1 for r in roots for c in r.children if c.type == "MESH")
    print(f"[pack] {os.path.basename(path)} assets={len(roots)} meshes={meshes}")


for kind, entries in packs.items():
    number, roots, meshes = 1, [], 0
    start()
    for entry in entries:
        path = os.path.join(BLEND_DIR, entry["group"], entry["file"] + ".blend")
        names = [a["name"] for a in entry["assets"]]
        with bpy.data.libraries.load(path) as (source, target):
            target.objects = [n for n in source.objects if any(n == a or n.startswith(a + "_") for a in names)]
        for obj in target.objects:
            bpy.context.scene.collection.objects.link(obj)
        for name in names:
            root = bpy.data.objects[name]
            count = sum(1 for c in root.children if c.type == "MESH")
            if roots and meshes + count > MAX_MESHES:
                write(kind, number, roots)
                number, roots, meshes = number + 1, [], 0
            roots.append(root)
            meshes += count
    if roots:
        write(kind, number, roots)
print("[done]")
