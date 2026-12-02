"""Export the painted Procedura OBJ with the existing Viking Gods PBR textures."""

import json
import sys
from math import atan2, tau
from pathlib import Path

import bpy

source, textures, output, budget_path = map(Path, sys.argv[sys.argv.index("--") + 1:])
budget = json.loads(budget_path.read_text())
families = {
    "ash_shaft": "ash_wood",
    "steel_leaf": "steel",
    "crown_socket": "bronze",
    "leather_grip": "leather",
    "grip_binding": "bronze",
    "butt_cap": "bronze",
}
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.wm.obj_import(filepath=str(source), forward_axis="NEGATIVE_Y", up_axis="Z")
mesh = bpy.context.view_layer.objects.active
assert mesh.type == "MESH" and len(bpy.context.selected_objects) == 1
mesh.name = "Gungnir"
minimum = min(vertex.co.z for vertex in mesh.data.vertices)
maximum = max(vertex.co.z for vertex in mesh.data.vertices)
scale = 2.72 / (maximum - minimum)
# Procedura's OBJ normalizes the model. Restore meters and place the origin at the grip.
for vertex in mesh.data.vertices:
    vertex.co.x *= scale
    vertex.co.y *= scale
    vertex.co.z = (vertex.co.z - minimum) * scale - 1.08
mesh.data.update()

# Wrap the haft and fittings with continuous longitudinal UVs. Project caps and
# the leaf separately to keep their broad faces legible and avoid pinching.
uv = mesh.data.uv_layers.new(name="UVMap")
for face in mesh.data.polygons:
    family = families[mesh.data.materials[face.material_index].name]
    indices = list(face.loop_indices)
    points = [mesh.data.vertices[mesh.data.loops[index].vertex_index].co for index in indices]
    if family == "steel" and abs(face.normal.z) < 0.9:
        width_axis = 0 if abs(face.normal.y) >= abs(face.normal.x) else 1
        coords = [(0.5 + point[width_axis] / 0.16, point.z / 0.6) for point in points]
    elif abs(face.normal.z) >= 0.9 or family == "steel":
        coords = [(0.5 + point.x / 0.16, 0.5 + point.y / 0.16) for point in points]
    else:
        turns = [(atan2(point.y, point.x) / tau) % 1.0 for point in points]
        if max(turns) - min(turns) > 0.5:
            turns = [turn + 1 if turn < 0.5 else turn for turn in turns]
        period = {"ash_wood": 0.75, "leather": 0.18, "bronze": 0.22}[family]
        coords = [(turn, point.z / period) for turn, point in zip(turns, points)]
    for index, coord in zip(indices, coords):
        uv.data[index].uv = coord

materials = {}
for index, original in enumerate(list(mesh.data.materials)):
    family = families[original.name]
    if family in materials:
        mesh.data.materials[index] = materials[family]
        continue
    materials[family] = original
    original.name = family
    tree = original.node_tree
    shader = next(node for node in tree.nodes if node.type == "BSDF_PRINCIPLED")
    for channel, socket in (("basecolor", "Base Color"), ("roughness", "Roughness"),
                            ("metallic", "Metallic"), ("normal", "Normal")):
        node = tree.nodes.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(str(textures / family / f"{channel}.png"), check_existing=True)
        assert max(node.image.size) <= budget["texture_limits"]["weapon"]
        if channel != "basecolor":
            node.image.colorspace_settings.name = "Non-Color"
        if channel == "normal":
            normal = tree.nodes.new("ShaderNodeNormalMap")
            tree.links.new(node.outputs["Color"], normal.inputs["Color"])
            tree.links.new(normal.outputs["Normal"], shader.inputs[socket])
        else:
            tree.links.new(node.outputs["Color"], shader.inputs[socket])

mesh.data.calc_loop_triangles()
assert 0 < len(mesh.data.loop_triangles) <= budget["mesh_triangle_targets"]["weapon_lod0"]
print("Visual triangles:", len(mesh.data.loop_triangles), flush=True)
root = bpy.data.objects.new("GungnirGrip", None)
bpy.context.collection.objects.link(root)
mesh.parent = root
for name, center, size in (
    ("Haft-convcolonly", (0, 0, 1.16 - 1.08), (0.055, 0.055, 2.32)),
    ("Leaf-convcolonly", (0, 0, 1.385), (0.136, 0.046, 0.51)),
):
    bpy.ops.mesh.primitive_cube_add(size=1, location=center)
    collider = bpy.context.object
    collider.name = name
    collider.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    collider.parent = root

bpy.ops.export_scene.gltf(filepath=str(output), export_format="GLB", export_tangents=True)

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(output))
visual = bpy.data.objects["Gungnir"]
visual.data.calc_loop_triangles()
assert 0 < len(visual.data.loop_triangles) <= budget["mesh_triangle_targets"]["weapon_lod0"]
assert visual.data.uv_layers.active is not None
assert abs(visual.dimensions.z - 2.72) < 0.001
assert abs(min(vertex.co.z for vertex in visual.data.vertices) + 1.08) < 0.001
assert len(set(visual.data.materials)) == 4
for material in set(visual.data.materials):
    images = [node.image for node in material.node_tree.nodes if node.type == "TEX_IMAGE"]
    assert len(images) == 3 and all(image and image.packed_file for image in images)
print("Blender reimport passed:", tuple(visual.dimensions), flush=True)
