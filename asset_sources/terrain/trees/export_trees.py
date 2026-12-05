"""Convert the verified Procedura painted OBJ to the three game meshes."""
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

source, textures, target = map(Path, sys.argv[sys.argv.index("--") + 1:])
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
assert bpy.ops.wm.obj_import(
    filepath=str(source), forward_axis="Y", up_axis="Z", use_split_groups=True
) == {"FINISHED"}
parts = {obj.data.materials[0].name: obj for obj in bpy.context.scene.objects}
names = ("trunk", "root_collar", "lower_boughs", "middle_boughs", "upper_boughs", "crown_leader")
assert set(parts) == set(names)

bark = bpy.data.materials.new("Spruce bark")
bark.use_nodes = True
nodes = bark.node_tree.nodes
links = bark.node_tree.links
shader = nodes.get("Principled BSDF")
for channel, socket in (("basecolor", "Base Color"), ("roughness", "Roughness"), ("normal", "Normal")):
    image = bpy.data.images.load(str(textures / (channel + ".png")))
    assert tuple(image.size) == (1024, 1024)
    if channel != "basecolor":
        image.colorspace_settings.name = "Non-Color"
    texture = nodes.new("ShaderNodeTexImage")
    texture.image = image
    output = texture.outputs["Color"]
    if channel == "normal":
        normal = nodes.new("ShaderNodeNormalMap")
        links.new(output, normal.inputs["Color"])
        output = normal.outputs["Normal"]
    links.new(output, shader.inputs[socket])

# Invert the painted OBJ's combined-bounds normalization using the sealed bounds.
center = Vector((0.0640072, 0.0158929, 1.8))
for name, obj in parts.items():
    obj.data.transform(obj.matrix_world)
    obj.matrix_world.identity()
    for vertex in obj.data.vertices:
        vertex.co = vertex.co * 1.8 + center
    welded = bmesh.new()
    welded.from_mesh(obj.data)
    bmesh.ops.remove_doubles(welded, verts=list(welded.verts), dist=0.000002)
    bmesh.ops.dissolve_degenerate(welded, edges=list(welded.edges), dist=0.000002)
    welded.to_mesh(obj.data)
    welded.free()
    if name in names[:2]:
        obj.data.materials[0] = bark
    else:
        # Procedura writes display RGB in Kd and the OBJ importer treats it as linear.
        foliage = obj.data.materials[0].node_tree.nodes.get("Principled BSDF")
        color = foliage.inputs["Base Color"].default_value
        linear = tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
                       for c in color[:3])
        foliage.inputs["Base Color"].default_value = (*linear, 1)
        foliage.inputs["Specular IOR Level"].default_value = 0.18

def triangle_count(obj):
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)

counts = {}
for lod, budgets in (
    ("TreeNear", (450, 450, 1700, 2100, 1900, 1400)),
    ("TreeMid", (150, 100, 425, 550, 475, 300)),
    ("TreeFar", (36, 24, 58, 68, 64, 50)),
):
    bpy.ops.object.select_all(action="DESELECT")
    tier = []
    for name, budget in zip(names, budgets):
        source_part = parts[name]
        obj = source_part.copy()
        obj.data = source_part.data.copy()
        bpy.context.collection.objects.link(obj)
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        count = triangle_count(obj)
        if count > budget:
            modifier = obj.modifiers.new("Distance simplification", "DECIMATE")
            modifier.ratio = budget / count
            modifier.use_collapse_triangulate = True
            assert bpy.ops.object.modifier_apply(modifier=modifier.name) == {"FINISHED"}
        assert 0 < triangle_count(obj) <= budget
        uv = obj.data.uv_layers.new(name="Tree UV", do_init=False)
        obj.data.uv_layers.active = uv
        assert all(face.area > 1e-12 for face in obj.data.polygons)
        for face in obj.data.polygons:
            axis = max(range(3), key=lambda index: abs(face.normal[index]))
            u, v = ((1, 2), (0, 2), (0, 1))[axis]
            for index in face.loop_indices:
                co = obj.data.vertices[obj.data.loops[index].vertex_index].co
                uv.uv[index].vector = (co[u] / 0.45, co[v] / 0.9)
        obj.select_set(False)
        tier.append(obj)
    for obj in tier:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = tier[0]
    assert bpy.ops.object.join() == {"FINISHED"}
    mesh = tier[0]
    mesh.name = lod
    counts[lod] = triangle_count(mesh)

for obj in parts.values():
    bpy.data.objects.remove(obj, do_unlink=True)
assert bpy.ops.export_scene.gltf(
    filepath=str(target), export_format="GLB", export_tangents=True
) == {"FINISHED"}
assert target.is_file()
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
assert bpy.ops.import_scene.gltf(filepath=str(target)) == {"FINISHED"}
assert {obj.name for obj in bpy.context.scene.objects} == set(counts)
for obj in bpy.context.scene.objects:
    assert counts[obj.name] == triangle_count(obj)
    assert obj.data.uv_layers and len(obj.data.materials) == 5
    coords = [obj.matrix_world @ vertex.co for vertex in obj.data.vertices]
    assert all(math.isfinite(value) for co in coords for value in co)
    assert abs(min(co.z for co in coords)) < 0.025
    assert 3.4 <= max(co.z for co in coords) <= 3.61
material = bpy.data.materials["Spruce bark.001"]
assert sum(node.type == "TEX_IMAGE" and tuple(node.image.size) == (1024, 1024)
           for node in material.node_tree.nodes) == 3
print("TREES_VALIDATED", counts)
