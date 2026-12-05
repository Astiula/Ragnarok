"""Export the sealed Procedura torso as a textured, metre-scale game mesh."""
from collections import defaultdict
import json
import struct
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

source, textures, output = map(Path, sys.argv[sys.argv.index("--") + 1:])
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.wm.obj_import(filepath=str(source / "final_painted.obj"), forward_axis="NEGATIVE_Y", up_axis="Z")
painted, = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]


def material_kind(name):
    name = name.casefold()
    if "leather" in name:
        return "leather"
    if "bronze" in name or name.startswith(("neck_edge", "chest_emblem")):
        return "bronze"
    return "steel"


# Painted parts overlap in the source. Transfer their assignments to the
# exterior of the sealed Boolean union, avoiding duplicate internal surfaces.
kinds = ("leather", "steel", "bronze")
vertices = [vertex.co.copy() for vertex in painted.data.vertices]
triangles = {kind: [] for kind in kinds}
for face in painted.data.polygons:
    kind = material_kind(painted.data.materials[face.material_index].name)
    triangles[kind].append(tuple(face.vertices))
assert all(triangles.values())
trees = {kind: BVHTree.FromPolygons(vertices, faces, all_triangles=True)
         for kind, faces in triangles.items()}
bpy.data.objects.remove(painted, do_unlink=True)
# The sealed normalized STL retains more precision than the five-decimal
# OBJ. Omit opposite-facing duplicate triangle pairs before welding vertices.
stl = (source / "_final_build/output.stl").read_bytes()
count, = struct.unpack_from("<I", stl, 80)
assert len(stl) == 84 + 50 * count
oriented_faces = defaultdict(list)
for record in struct.iter_unpack("<12fH", stl[84:]):
    face = tuple(record[i:i + 3] for i in (3, 6, 9))
    oriented_faces[tuple(sorted(face))].append(face)
positions = {}
faces = []
duplicate_pairs = 0
for group in oriented_faces.values():
    if len(group) == 1:
        faces.append(tuple(positions.setdefault(vertex, len(positions)) for vertex in group[0]))
    else:
        first, second = group
        reversed_first = tuple(reversed(first))
        assert any(second == reversed_first[i:] + reversed_first[:i] for i in range(3))
        duplicate_pairs += 1
print("OPPOSITE DUPLICATE TRIANGLE PAIRS", duplicate_pairs)
data = bpy.data.meshes.new("TorsoArmor")
data.from_pydata(list(positions), [], faces)
data.update()
armor = bpy.data.objects.new("TorsoArmor", data)
bpy.context.collection.objects.link(armor)
geometry = json.loads((source / "_final_build/output.summary.json").read_text())["geometry"]
bounds = geometry["bounding_box"]
center = (Vector(bounds["min"]) + Vector(bounds["max"])) / 2
half_extent = max(bounds["size"]) / 2


def make_material(kind):
    material = bpy.data.materials.new(kind.capitalize())
    material.use_nodes = True
    nodes = material.node_tree.nodes
    connect = material.node_tree.links.new
    shader = nodes.get("Principled BSDF")
    for filename, destination in (
        ("basecolor", "Base Color"), ("roughness", "Roughness"),
        ("metallic", "Metallic"), ("normal", "Normal"),
    ):
        node = nodes.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(str(textures / kind / f"{filename}.png"))
        assert tuple(node.image.size) == (1024, 1024)
        if filename != "basecolor":
            node.image.colorspace_settings.name = "Non-Color"
        node.image.pack()
        if filename == "normal":
            normal = nodes.new("ShaderNodeNormalMap")
            normal.inputs["Strength"].default_value = 0.35
            connect(node.outputs["Color"], normal.inputs["Color"])
            connect(normal.outputs["Normal"], shader.inputs[destination])
        else:
            connect(node.outputs["Color"], shader.inputs[destination])
            if kind == "steel" and filename == "basecolor":
                color = nodes.new("ShaderNodeVertexColor")
                color.layer_name = "Finish"
                multiply = nodes.new("ShaderNodeMixRGB")
                multiply.blend_type = "MULTIPLY"
                multiply.inputs[0].default_value = 1.0
                connect(node.outputs["Color"], multiply.inputs[1])
                connect(color.outputs["Color"], multiply.inputs[2])
                connect(multiply.outputs["Color"], shader.inputs[destination])
    return material


armor.data.materials.clear()
for kind in kinds:
    armor.data.materials.append(make_material(kind))
face_counts = dict.fromkeys(kinds, 0)
for face in armor.data.polygons:
    # Search all three materials. Prefer the lining at a shared interior seam.
    distances = [trees[kind].find_nearest(face.center)[3] for kind in kinds]
    closest = min(distances)
    assert closest < 0.006, (face.index, closest)
    index = next(i for i, dist in enumerate(distances) if dist < closest + 0.00006)
    face_counts[kinds[index]] += 1
    face.material_index = index
assert all(face_counts.values()), face_counts
print("MATERIAL FACE COUNTS", face_counts)

for vertex in armor.data.vertices:
    x, y, z = (vertex.co * half_extent + center) / 1000
    # GLTF converts Blender +Y to Godot -Z. Rotate the source front accordingly.
    vertex.co = (-x, -y, z)
armor.data.update()
mesh = bmesh.new()
mesh.from_mesh(armor.data)
bmesh.ops.recalc_face_normals(mesh, faces=list(mesh.faces))
assert mesh.calc_volume(signed=True) > 0
assert all(edge.is_manifold for edge in mesh.edges), "nonmanifold union edges"
seen = set()
pending = [next(iter(mesh.verts))]
while pending:
    vertex = pending.pop()
    if vertex not in seen:
        seen.add(vertex)
        pending.extend(edge.other_vert(vertex) for edge in vertex.link_edges)
assert len(seen) == len(mesh.verts), "disconnected vertices"
surface = BVHTree.FromBMesh(mesh)
for start, direction, length in (
    ((0, 0, -0.02), (0, 0, 1), 0.62),
    ((-0.32, 0, 0.40), (1, 0, 0), 0.64),
):
    assert surface.ray_cast(start, direction, length)[0] is None, start
for edge in mesh.edges:
    edge.smooth = edge.calc_face_angle(3.14) < 0.56
for face in mesh.faces:
    face.smooth = True
mesh.to_mesh(armor.data)
mesh.free()
finish = armor.data.color_attributes.new(name="Finish", type="FLOAT_COLOR", domain="CORNER")
for face in armor.data.polygons:
    tint = (0.36, 0.38, 0.41, 1.0) if face.material_index == kinds.index("steel") else (1.0, 1.0, 1.0, 1.0)
    for index in face.loop_indices:
        finish.data[index].color = tint
bpy.context.view_layer.update()
for actual, expected in zip(armor.dimensions, bounds["size"]):
    assert abs(actual - expected / 1000) < 0.00003
assert abs(min(vertex.co.z for vertex in armor.data.vertices)) < 0.00003

bpy.context.view_layer.objects.active = armor
armor.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(island_margin=0.01)
bpy.ops.object.mode_set(mode="OBJECT")
armor.data.calc_loop_triangles()
assert 0 < len(armor.data.loop_triangles) <= 40000
print("ARMOR GEOMETRY", len(armor.data.loop_triangles), tuple(armor.dimensions))
bpy.ops.wm.save_as_mainfile(filepath=str(output / "torso_armor.blend"))
glb = output / "torso_armor.glb"
bpy.ops.export_scene.gltf(filepath=str(glb), export_format="GLB", export_tangents=True, export_vertex_color="ACTIVE")

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.data.orphans_purge(do_recursive=True)
bpy.ops.import_scene.gltf(filepath=str(glb))
loaded, = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
assert loaded.data.polygons and loaded.data.uv_layers
for actual, expected in zip(loaded.dimensions, bounds["size"]):
    assert abs(actual - expected / 1000) < 0.00003
assert {material.name for material in loaded.data.materials} == {kind.capitalize() for kind in kinds}
for material in loaded.data.materials:
    shader = material.node_tree.nodes.get("Principled BSDF")
    for field in ("Base Color", "Roughness", "Metallic", "Normal"):
        assert shader.inputs[field].is_linked, (material.name, field)
print("ARMOR BLENDER REIMPORT PASS")
