import sys
from pathlib import Path

import bpy

source, textures, output = map(Path, sys.argv[sys.argv.index("--") + 1:])
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.wm.obj_import(filepath=str(source), forward_axis='NEGATIVE_Y', up_axis='Z')
objects = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for obj in objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = objects[0]
if len(objects) > 1:
    bpy.ops.object.join()
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
mesh = bpy.context.object
mesh.name = "Mjolnir"
minimum = min(v.co.z for v in mesh.data.vertices)
maximum = max(v.co.z for v in mesh.data.vertices)
scale = (54 + 289.4) / (maximum - minimum)
# Undo OBJ normalization and translate the origin to the grip center.
for vertex in mesh.data.vertices:
    vertex.co.x *= scale / 1000
    vertex.co.y *= scale / 1000
    vertex.co.z = ((vertex.co.z - maximum) * scale + 54 + 147.5) / 1000

bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(island_margin=0.003)
bpy.ops.object.mode_set(mode="OBJECT")

material_families = {
    "forged_charcoal_steel": "steel",
    "oiled_ash_wood": "ash_wood",
    "aged_bronze": "bronze",
    "bronze_rivet_highlights": "bronze",
    "polished_edge_gold": "gold",
    "warm_gold_inlay": "gold",
    "dark_grip_leather": "leather",
    "brown_strap_leather": "leather",
}
for material in mesh.data.materials:
    tree = material.node_tree
    shader = next(node for node in tree.nodes if node.type == "BSDF_PRINCIPLED")
    family = material_families[material.name]
    for channel, socket in (("basecolor", "Base Color"), ("roughness", "Roughness"),
                            ("metallic", "Metallic"), ("normal", "Normal")):
        node = tree.nodes.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(str(textures / family / f"{channel}.png"), check_existing=True)
        assert tuple(node.image.size) == (1024, 1024), node.image.filepath
        if channel != "basecolor":
            node.image.colorspace_settings.name = "Non-Color"
        if channel == "normal":
            normal = tree.nodes.new("ShaderNodeNormalMap")
            tree.links.new(node.outputs["Color"], normal.inputs["Color"])
            tree.links.new(normal.outputs["Normal"], shader.inputs[socket])
        else:
            tree.links.new(node.outputs["Color"], shader.inputs[socket])

assert mesh.data.uv_layers.active is not None
mesh.data.calc_loop_triangles()
assert 0 < len(mesh.data.loop_triangles) <= 18000
print("Triangles:", len(mesh.data.loop_triangles), "Dimensions:", tuple(mesh.dimensions), flush=True)
root = bpy.data.objects.new("MjolnirGrip", None)
bpy.context.collection.objects.link(root)
mesh.parent = root
for name, center, size in (
    ("Head-convcolonly", (0, 0, 0.1475), (0.210, 0.103, 0.106)),
    ("Haft-convcolonly", (0, 0, 0.0105), (0.034, 0.027, 0.193)),
):
    bpy.ops.mesh.primitive_cube_add(size=1, location=center)
    collider = bpy.context.object
    collider.name = name
    collider.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    collider.parent = root
bpy.ops.export_scene.gltf(filepath=str(output), export_format="GLB", export_tangents=True)
