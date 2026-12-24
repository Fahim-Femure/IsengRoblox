"""Builds the 3D assets from build/geometry.json (see export_geometry.mjs), headless.

Per file entry: one .blend, one .fbx per asset (not for scenes), preview renders, and a fragment in
build/report/ that write_report.mjs merges into REPORT.md and art/export/ports.json.

Run (Blender 3.6):
  blender --background --factory-startup --python-exit-code 1 --python art/blender/_tools/build_assets.py -- [name filter]

Axes: concept X right, Y up, Z front -> Blender X, -Y front, Z up. 1 unit = 1 stud (ART.md section 1).
"""
import json
import math
import os
import re
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
BLEND_DIR = os.path.dirname(HERE)
ART = os.path.dirname(BLEND_DIR)
EXPORT = os.path.join(ART, "export")
PREVIEW = os.path.join(BLEND_DIR, "preview")
FILTER = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

with open(os.path.join(HERE, "build", "geometry.json"), encoding="utf-8") as handle:
    DATA = json.load(handle)

CELLS = 8  # the palette texture is an 8 x 8 grid
PALETTE = {c["hex"].upper(): i for i, c in enumerate(DATA["palette"])}
# Skin and face colours live only in the character texture, after the shared palette.
EXTRA = {c["hex"].upper(): 16 + i for i, c in enumerate(DATA["extra"])}
GLOW = {c["hex"].upper(): c["id"] for c in DATA["glow"]}
TINTED = re.compile(r"\((_Band|_Accent|_Grade)\)$")  # meshes the game recolours: kept separate
CHAMFER = 0.02  # studs


def srgb(hex_color):
    return [int(hex_color[i:i + 2], 16) / 255 for i in (1, 3, 5)]


def linear(hex_color):
    return [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in srgb(hex_color)]


def to_blender(p):
    return Vector((p[0], -p[2], p[1]))


# ------------------------------------------------------------------ textures and materials
def write_texture(name, colours):
    """512 x 512 PNG, one flat cell per colour, neutral grey where unused."""
    path = os.path.join(BLEND_DIR, "textures", name + ".png")
    if os.path.exists(path):  # several builds may run side by side
        return
    size, cell = 512, 512 // CELLS
    by_index = {i: srgb(h) for h, i in colours.items()}
    rows = []
    for row in range(CELLS):
        line = []
        for col in range(CELLS):
            line += (by_index.get(row * CELLS + col, [0.6, 0.58, 0.55]) + [1]) * cell
        rows.append(line * cell)
    pixels = []
    for line in reversed(rows):  # Blender images start at the bottom row
        pixels += line
    image = bpy.data.images.new(name, size, size)
    image.pixels = pixels
    os.makedirs(os.path.dirname(path), exist_ok=True)
    image.filepath_raw = path
    image.file_format = "PNG"
    image.save()
    bpy.data.images.remove(image)


def texture_material(name, texture):
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.75
    shader.inputs["Specular"].default_value = 0.2
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(BLEND_DIR, "textures", texture + ".png"), check_existing=True)
    tex.interpolation = "Closest"
    mat.node_tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
    return mat


def flat_material(name, hex_color, emission=0.0):
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes["Principled BSDF"]
    colour = linear(hex_color) + [1]
    shader.inputs["Base Color"].default_value = [0, 0, 0, 1] if emission else colour
    shader.inputs["Roughness"].default_value = 0.75
    if emission:
        shader.inputs["Specular"].default_value = 0
        shader.inputs["Emission"].default_value = colour
        shader.inputs["Emission Strength"].default_value = emission
    return mat


# ------------------------------------------------------------------ geometry
def prim_bmesh(prim, chamfer):
    """One closed low-poly shell, optionally with chamfered hard edges."""
    bm = bmesh.new()
    seen = {}
    for face in prim["faces"]:
        verts = []
        for p in face:
            key = tuple(round(v, 4) for v in p)
            if key not in seen:
                seen[key] = bm.verts.new(to_blender(p))
            if seen[key] not in verts:
                verts.append(seen[key])
        if len(verts) >= 3 and not bm.faces.get(verts):
            bm.faces.new(verts)
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if chamfer:
        size = [max(v.co[a] for v in bm.verts) - min(v.co[a] for v in bm.verts) for a in range(3)]
        width = min(CHAMFER, 0.18 * min(size))
        edges = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(50)]
        if width > 0.003 and edges:
            bmesh.ops.bevel(bm, geom=edges, offset=width, segments=1, affect="EDGES", clamp_overlap=True)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    # Roblox wants no n-gons (ART.md section 1): split them, keep the quads.
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    return bm


def triangles(bm):
    return sum(len(f.verts) - 2 for f in bm.faces)


def volume_of(prim):
    pts = [p for f in prim["faces"] for p in f]
    out = 1.0
    for a in range(3):
        out *= max(1e-4, max(p[a] for p in pts) - min(p[a] for p in pts))
    return out


def shells(prims, budget, chamfer):
    """Largest parts get their chamfer first, until the triangle budget is used."""
    plain = [prim_bmesh(p, False) for p in prims]
    total = sum(triangles(b) for b in plain)
    if chamfer:
        for i in sorted(range(len(prims)), key=lambda i: -volume_of(prims[i])):
            if prims[i]["glow"]:
                continue
            fancy = prim_bmesh(prims[i], True)
            cost = triangles(fancy) - triangles(plain[i])
            if total + cost <= budget:
                plain[i].free()
                plain[i] = fancy
                total += cost
            else:
                fancy.free()
    return plain


def make_object(name, pairs, material, cells, collection):
    """Joins shells into one mesh with one material and one UV set inside the palette cells."""
    joined = bmesh.new()
    uv = joined.loops.layers.uv.new("UVMap")
    open_edges = 0
    for prim, bm in pairs:
        open_edges += sum(1 for e in bm.edges if len(e.link_faces) != 2)
        index = cells.get(prim["color"], 0) if cells else 0
        centre = ((index % CELLS + 0.5) / CELLS, 1 - (index // CELLS + 0.5) / CELLS)
        lookup = {v: joined.verts.new(v.co) for v in bm.verts}
        for face in bm.faces:
            new = joined.faces.new([lookup[v] for v in face.verts])
            # One point per face: with no UV gradient the engine never picks a small mipmap, where
            # neighbouring palette cells blend into the colour (thin chamfers showed it first).
            for loop in new.loops:
                loop[uv].uv = centre
    mesh = bpy.data.meshes.new(name)
    joined.to_mesh(mesh)
    joined.free()
    mesh.materials.append(material)
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    return obj, open_edges


def body_part(prim):
    """Roblox R15 part a costume piece belongs to, from the figure's fixed proportions."""
    pts = [p for f in prim["faces"] for p in f]
    x, y = [(min(p[a] for p in pts) + max(p[a] for p in pts)) / 2 for a in (0, 1)]
    side = "Left" if x > 0 else "Right"  # the figure faces the viewer
    if y > 4.02:
        return "Head"
    if abs(x) > 1.02 and y > 1.6:
        return side + ("UpperArm" if y > 3.02 else "LowerArm" if y > 2.17 else "Hand")
    if y > 2.37:
        return "UpperTorso"
    if y > 1.98 or abs(x) < 0.02:
        return "LowerTorso"
    return side + ("UpperLeg" if y > 0.97 else "LowerLeg" if y > 0.25 else "Foot")


def build_asset(asset, budget, collection, stats, modular=False):
    name, prims = asset["name"], asset["prims"]
    character = asset.get("character", False)
    pairs = list(zip(prims, shells(prims, budget, bool(budget) and not asset.get("map") and not modular)))
    cells = {**PALETTE, **EXTRA} if character or asset.get("scene") else PALETTE
    root = bpy.data.objects.new(name, None)
    root.empty_display_size = 0.25
    collection.objects.link(root)

    groups = {}
    glow_order = []
    for prim, bm in pairs:
        tint = TINTED.search(prim["part"])
        if prim["glow"]:
            if prim["color"] not in glow_order:
                glow_order.append(prim["color"])
            n = glow_order.index(prim["color"])
            key = ("glow", f"_Glow{n + 1 if n else ''}", prim["color"])
        elif prim["color"] not in cells:
            key = ("tint", tint.group(1) if tint else "_Tint", prim["color"])
        elif tint:
            key = ("tint", tint.group(1), prim["color"])
        elif character:
            key = ("body", "_" + body_part(prim), None)
        else:
            key = ("body", "", None)
        groups.setdefault(key, []).append((prim, bm))

    objects, tris, open_edges = [], 0, 0
    for (kind, suffix, colour), members in groups.items():
        if kind == "glow":
            mat = flat_material("MAT_Glow_" + GLOW[colour], colour, 1.0)
        elif kind == "tint":
            mat = flat_material("MAT_Tint_" + colour[1:], colour)
        elif cells is PALETTE:
            mat = texture_material("MAT_Palette", "T_Palette_512")
        else:
            mat = texture_material("MAT_Palette_NPC", "T_Palette_NPC_512")
        obj, bad = make_object(name + (suffix or "_Body"), members, mat, cells if kind == "body" else None, collection)
        obj.parent = root
        objects.append(obj)
        open_edges += bad
        count = sum(triangles(bm) for _, bm in members)
        stats["max_mesh"] = max(stats.get("max_mesh", 0), count)
        tris += count
    for _, bm in pairs:
        bm.free()

    ports = []
    for port in asset.get("ports", []):
        empty = bpy.data.objects.new("PORT_" + port["id"], None)
        empty.empty_display_type = "SINGLE_ARROW"
        empty.empty_display_size = 0.2
        empty.matrix_world = Matrix.Translation(to_blender(port["p"])) @ to_blender(port["n"]).to_track_quat("Z", "Y").to_matrix().to_4x4()
        collection.objects.link(empty)
        empty.parent = root
        ports.append(empty)

    pts = [p for prim in prims for f in prim["faces"] for p in f]
    low = [min(p[a] for p in pts) for a in range(3)]
    high = [max(p[a] for p in pts) for a in range(3)]
    return {
        "name": name, "root": root, "objects": objects, "ports": ports, "tris": tris, "open": open_edges,
        "size": [high[a] - low[a] for a in range(3)], "low": low, "high": high, "budget": budget,
    }


# ------------------------------------------------------------------ export and preview
def export_fbx(built, group):
    folder = os.path.join(EXPORT, group)
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, built["name"] + ".fbx")
    bpy.ops.object.select_all(action="DESELECT")
    for obj in built["objects"]:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = built["objects"][0]
    bpy.ops.export_scene.fbx(
        filepath=path, use_selection=True, object_types={"MESH"}, path_mode="COPY", embed_textures=True,
        apply_scale_options="FBX_SCALE_UNITS", axis_forward="Z", axis_up="Y", bake_anim=False,
        mesh_smooth_type="FACE", use_mesh_modifiers=True,
    )
    if not os.path.exists(path) or os.path.getsize(path) < 1000:
        raise RuntimeError("FBX was not written: " + path)


def look(yaw, pitch):
    """Camera basis of the concept sheets: t = towards the camera, r = right, u = up."""
    y, p = math.radians(yaw), math.radians(pitch)
    t = Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p)))
    r = Vector((0, 0, 1)).cross(t).normalized()
    return r, t.cross(r).normalized(), t


def setup_scene():
    scene = bpy.context.scene
    scene.unit_settings.system = "NONE"
    scene.unit_settings.system_rotation = "DEGREES"
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = 32
    scene.eevee.use_gtao = True
    scene.eevee.gtao_distance = 0.4
    scene.eevee.use_soft_shadows = True
    scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 88
    world = bpy.data.worlds.new("WLD_Preview")
    scene.world = world
    world.use_nodes = True
    # Camera rays see the paper colour; the lighting itself is neutral, so palette colours stay true.
    nodes, links = world.node_tree.nodes, world.node_tree.links
    ambient = nodes["Background"]
    ambient.inputs[0].default_value = (1, 1, 1, 1)
    ambient.inputs[1].default_value = 0.55
    paper = nodes.new("ShaderNodeBackground")
    paper.name = "Paper"
    paper.inputs[0].default_value = linear("#F6F2EC") + [1]
    mix, ray = nodes.new("ShaderNodeMixShader"), nodes.new("ShaderNodeLightPath")
    links.new(ray.outputs["Is Camera Ray"], mix.inputs[0])
    links.new(ambient.outputs[0], mix.inputs[1])
    links.new(paper.outputs[0], mix.inputs[2])
    links.new(mix.outputs[0], nodes["World Output"].inputs[0])
    sun = bpy.data.objects.new("LGT_Sun", bpy.data.lights.new("LGT_Sun", "SUN"))
    sun.data.energy = 1.7
    sun.data.angle = 0.1
    sun.rotation_mode = "QUATERNION"
    sun.rotation_quaternion = to_blender((-0.45, 0.85, 0.6)).to_track_quat("Z", "Y")
    scene.collection.objects.link(sun)
    return scene


def preview(scene, built_list, file_name, per_row, yaw=35, pitch=24, fit=False):
    """Contact sheet: every asset at the concept's 3/4 angle with its name. Same scale, unless `fit`
    enlarges small assets (an instrument next to its display)."""
    r, u, t = look(yaw, pitch)
    boxes = []
    zooms = [1.0] * len(built_list)
    for b in built_list:
        corners = [to_blender((x, y, z)) for x in (b["low"][0], b["high"][0]) for y in (b["low"][1], b["high"][1]) for z in (b["low"][2], b["high"][2])]
        xs, ys = [c.dot(r) for c in corners], [c.dot(u) for c in corners]
        boxes.append((min(xs), max(xs), min(ys), max(ys)))
    big = max(max(b[1] - b[0], b[3] - b[2]) for b in boxes)
    if fit:
        zooms = [big / max(b[1] - b[0], b[3] - b[2]) for b in boxes]
        boxes = [tuple(v * z for v in b) for b, z in zip(boxes, zooms)]
    gap = big * 0.14
    rows = [list(range(i, min(i + per_row, len(boxes)))) for i in range(0, len(boxes), per_row)]
    label_size = big * (0.05 if len(boxes) > 1 else 0.02)
    y_cursor, width, homes, labels = 0.0, 0.0, [], []
    for row in rows:
        height = max(boxes[i][3] - boxes[i][2] for i in row)
        x_cursor = 0.0
        for i in row:
            b = boxes[i]
            cell = max(b[1] - b[0], label_size * 0.62 * len(built_list[i]["name"]))
            offset = r * (x_cursor + (cell - (b[1] - b[0])) / 2 - b[0]) + u * (y_cursor - height - b[2])
            homes.append((built_list[i]["root"], built_list[i]["root"].location.copy()))
            built_list[i]["root"].location = offset
            built_list[i]["root"].scale = (zooms[i],) * 3
            text = bpy.data.curves.new("LBL", "FONT")
            text.body = built_list[i]["name"]
            text.size = label_size
            text.align_x = "CENTER"
            text.materials.append(flat_material("MAT_Label", "#45434A", 1.0))
            label = bpy.data.objects.new("LBL", text)
            label.matrix_world = Matrix.Translation(r * (x_cursor + cell / 2) + u * (y_cursor - height - label_size * 1.6)) @ Matrix((r, u, t)).transposed().to_4x4()
            scene.collection.objects.link(label)
            labels.append(label)
            x_cursor += cell + gap
        width = max(width, x_cursor - gap)
        y_cursor -= height + gap + label_size * 2.4
    height = -y_cursor
    margin = big * 0.1
    cam_data = bpy.data.cameras.new("CAM_Preview")
    cam_data.type = "ORTHO"
    full_w, full_h = width + 2 * margin, height + margin
    cam_data.ortho_scale = max(full_w, full_h)
    reach = 60 + big * 4
    cam_data.clip_end = reach * 3
    cam = bpy.data.objects.new("CAM_Preview", cam_data)
    cam.matrix_world = Matrix.Translation(r * (width / 2) + u * (-height / 2 + margin / 2) + t * reach) @ Matrix((r, u, t)).transposed().to_4x4()
    scene.collection.objects.link(cam)
    scene.camera = cam
    longest = 2200
    k = longest / max(full_w, full_h)
    scene.render.resolution_x = max(400, int(full_w * k))
    scene.render.resolution_y = max(300, int(full_h * k))
    path = os.path.join(PREVIEW, file_name + ".jpg")
    os.makedirs(PREVIEW, exist_ok=True)
    scene.render.filepath = path
    hidden = [e for b in built_list for e in b["ports"] + [b["root"]]]
    for e in hidden:
        e.hide_render = True
    bpy.context.view_layer.update()
    bpy.ops.render.render(write_still=True)
    if not os.path.exists(path):
        raise RuntimeError("no render: " + path)
    for obj, home in homes:
        obj.location = home
        obj.scale = (1, 1, 1)
    for label in labels:
        bpy.data.objects.remove(label)


def silhouette(scene, built_list, file_name, per_row, fit):
    """The same sheet in solid black, glow hidden (ART.md section 6)."""
    black = flat_material("MAT_Silhouette", "#000000")
    black.node_tree.nodes["Principled BSDF"].inputs["Specular"].default_value = 0
    swaps = []
    for b in built_list:
        for obj in b["objects"]:
            if "_Glow" in obj.name:
                obj.hide_render = True
            swaps.append((obj, obj.data.materials[0]))
            obj.data.materials[0] = black
    preview(scene, built_list, file_name + "_silhouette", per_row, fit=fit)
    for obj, mat in swaps:
        obj.data.materials[0] = mat
        obj.hide_render = False


def main():
    write_texture("T_Palette_512", PALETTE)
    write_texture("T_Palette_NPC_512", {**PALETTE, **EXTRA})
    report_dir = os.path.join(HERE, "build", "report")
    os.makedirs(report_dir, exist_ok=True)
    for entry in DATA["files"]:
        if FILTER and not any(f in entry["file"] or f == entry["group"].split("/")[0] for f in FILTER):
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        scene = setup_scene()
        col = bpy.data.collections.new({"devices": "COL_Devices", "plugs": "COL_Plugs", "rooms": "COL_Room"}.get(entry["group"], "COL_" + entry["group"].split("/")[0].title()))
        scene.collection.children.link(col)
        stats, built_list, ports_out = {}, [], {}
        for asset in entry["assets"]:
            built = build_asset(asset, entry["budget"], col, stats, modular=entry["group"] == "rooms")
            built_list.append(built)
            for p in asset.get("ports", []):
                # Roblox space after import (front = -Z): offset from the pivot (bottom centre).
                spot = {"position": [round(-p["p"][0], 4), round(p["p"][1], 4), round(-p["p"][2], 4)], "normal": [-p["n"][0], p["n"][1], -p["n"][2]], "connector": p["connector"]}
                ports_out.setdefault(built["name"], {})[p["id"]] = spot
        bpy.context.view_layer.update()
        is_scene = entry["group"] == "scenes"
        if not is_scene:
            for built in built_list:
                export_fbx(built, entry["group"])
        per_row = 5 if len(built_list) > 4 else max(1, len(built_list))
        big_map = entry["file"].startswith("SCN_Plot") or entry["group"] == "map"
        fit = entry["group"] in ("legendary", "epic", "rare", "mythic")
        angle = {"yaw": 16, "pitch": 38} if big_map else {}
        preview(scene, built_list, entry["file"], 3 if big_map else per_row, fit=fit, **angle)
        if entry["group"] in ("devices", "legendary", "epic", "rare", "mythic"):
            silhouette(scene, built_list, entry["file"], per_row, fit)
        # Save with the assets side by side, so the file is easy to browse.
        cursor = 0.0
        for built in built_list:
            built["root"].location.x = cursor - built["low"][0]
            cursor += built["size"][0] + 1
        folder = os.path.join(BLEND_DIR, entry["group"])
        os.makedirs(folder, exist_ok=True)
        blend = os.path.join(folder, entry["file"] + ".blend")
        bpy.ops.file.make_paths_relative() if bpy.data.filepath else None
        bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True, relative_remap=True)
        report = {
            "file": entry["file"], "ports": ports_out,
            "group": entry["group"],
            "assets": [{"name": b["name"], "tris": b["tris"], "budget": b["budget"], "open": b["open"], "size": [round(v, 2) for v in b["size"]], "meshes": len(b["objects"])} for b in built_list],
            "max_mesh": stats.get("max_mesh", 0),
        }
        with open(os.path.join(report_dir, entry["file"] + ".json"), "w", encoding="utf-8") as handle:
            json.dump(report, handle)
        for b in report["assets"]:
            flag = (" OVER BUDGET" if b["budget"] and b["tris"] > b["budget"] else "") + (" OPEN EDGES" if b["open"] else "")
            print(f"[asset] {b['name']} tris={b['tris']} meshes={b['meshes']} size={b['size']} open={b['open']}{flag}")
    print("[done]")


main()
