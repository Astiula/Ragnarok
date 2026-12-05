import json
import sys
from pathlib import Path

import bpy
from mathutils import Vector

source, textures, target = map(Path, sys.argv[sys.argv.index("--") + 1:])
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
assert bpy.ops.wm.stl_import(filepath=str(source), forward_axis="Y", up_axis="Z") == {"FINISHED"}
meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
assert meshes and sum(len(obj.data.polygons) for obj in meshes) > 0
for obj in meshes:
    obj.data.transform(obj.matrix_world)
    obj.matrix_world.identity()
vertices = [v for obj in meshes for v in obj.data.vertices]
minimum = Vector(tuple(min(v.co[i] for v in vertices) for i in range(3)))
maximum = Vector(tuple(max(v.co[i] for v in vertices) for i in range(3)))
dimensions = maximum - minimum
physical_mm = Vector(json.loads(source.with_suffix(".summary.json").read_text())["geometry"]["bounding_box"]["size"])
scale = physical_mm.x / dimensions.x / 1000
assert (dimensions * scale - physical_mm / 1000).length < 0.001, dimensions
origin = Vector(((minimum.x + maximum.x) / 2, (minimum.y + maximum.y) / 2, minimum.z))
stone = bpy.data.materials.new("Weathered glacial stone")
stone.use_nodes = True
nodes = stone.node_tree.nodes
links = stone.node_tree.links
shader = nodes.get("Principled BSDF")
shader.inputs["Metallic"].default_value = 0.0
for name, socket in (("basecolor", "Base Color"), ("roughness", "Roughness"), ("normal", "Normal")):
    image = bpy.data.images.load(str(textures / (name + ".png")))
    assert tuple(image.size) == (1024, 1024)
    if name != "basecolor":
        image.colorspace_settings.name = "Non-Color"
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = image
    if name == "normal":
        normal = nodes.new("ShaderNodeNormalMap")
        links.new(tex.outputs["Color"], normal.inputs["Color"])
        links.new(normal.outputs["Normal"], shader.inputs[socket])
    else:
        links.new(tex.outputs["Color"], shader.inputs[socket])
for obj in meshes:
    mesh = obj.data
    for v in mesh.vertices:
        v.co = (v.co - origin) * scale
    mesh.update()
    uv = mesh.uv_layers.new(name="Stone UV")
    for face in mesh.polygons:
        dominant = max(range(3), key=lambda i: abs(face.normal[i]))
        u, v = ((1, 2), (0, 2), (0, 1))[dominant]
        sign = 1 if face.normal[dominant] > 0 else -1
        for loop_index in face.loop_indices:
            vertex = mesh.vertices[mesh.loops[loop_index].vertex_index]
            uv.uv[loop_index].vector = (sign * vertex.co[u] / 0.8, vertex.co[v] / 0.8)
    mesh.uv_layers.active = uv
    mesh.materials.clear()
    mesh.materials.append(stone)
    for face in mesh.polygons:
        face.material_index = 0
        face.use_smooth = False
    mesh.calc_loop_triangles()
assert len(meshes) == 1
high = meshes[0]
high.name = "RockNear"
counts = [len(high.data.loop_triangles)]
for name, ratio in (("RockMid", 0.6), ("RockFar", 0.27)):
    lod = high.copy()
    lod.data = high.data.copy()
    lod.name = name
    bpy.context.collection.objects.link(lod)
    bpy.context.view_layer.objects.active = lod
    modifier = lod.modifiers.new("Distance simplification", "DECIMATE")
    modifier.ratio = ratio
    assert bpy.ops.object.modifier_apply(modifier=modifier.name) == {"FINISHED"}
    lod.data.calc_loop_triangles()
    counts.append(len(lod.data.loop_triangles))
    meshes.append(lod)
assert counts[0] > counts[1] > counts[2] > 4
expected_triangles = sum(len(obj.data.loop_triangles) for obj in meshes)
assert 0 < expected_triangles <= 1500
assert bpy.ops.export_scene.gltf(filepath=str(target), export_format="GLB", export_tangents=True) == {"FINISHED"}
assert target.is_file()
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
assert bpy.ops.import_scene.gltf(filepath=str(target)) == {"FINISHED"}
reimported = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
for obj in reimported:
    obj.data.calc_loop_triangles()
    assert obj.data.uv_layers
    material = obj.data.materials[0]
    assert sum(node.type == "TEX_IMAGE" and tuple(node.image.size) == (1024, 1024) for node in material.node_tree.nodes) == 3
assert sum(len(obj.data.loop_triangles) for obj in reimported) == expected_triangles
print("ROCKS_VALIDATED", counts, tuple(dimensions * scale))
