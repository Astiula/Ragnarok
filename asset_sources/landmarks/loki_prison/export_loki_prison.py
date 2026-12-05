"""Export the sealed, part-segmented Procedura model in metric game units."""
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

source, textures, target = map(Path, sys.argv[sys.argv.index("--") + 1:-4])
center = Vector(tuple(map(float, sys.argv[-4:-1])))
radius = float(sys.argv[-1])
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
assert bpy.ops.wm.obj_import(
    filepath=str(source), forward_axis="Y", up_axis="Z", use_split_groups=True
) == {"FINISHED"}
parts = {obj.data.materials[0].name: obj for obj in bpy.context.scene.objects}
assert set(parts) == {
    "bedrock", "left_buttress", "right_buttress", "lintel",
    "approach", "stone_slab", "catch_bowl", "rear_rock_face",
}

def material(name, kind):
    result = bpy.data.materials.new(name)
    result.use_nodes = True
    nodes = result.node_tree.nodes
    links = result.node_tree.links
    shader = nodes.get("Principled BSDF")
    for field, socket in (("basecolor", "Base Color"), ("roughness", "Roughness"),
                          ("metallic", "Metallic"), ("normal", "Normal")):
        image = bpy.data.images.load(str(textures / kind / f"{field}.png"), check_existing=True)
        assert tuple(image.size) == (1024, 1024)
        if field != "basecolor":
            image.colorspace_settings.name = "Non-Color"
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = image
        output = tex.outputs["Color"]
        if field == "normal":
            normal = nodes.new("ShaderNodeNormalMap")
            normal.inputs["Strength"].default_value = 0.65
            links.new(output, normal.inputs["Color"])
            output = normal.outputs["Normal"]
        links.new(output, shader.inputs[socket])
    return result

stone = material("Weathered basalt", "stone")
bronze = material("Weathered bronze", "bronze")

def triangles(obj):
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)

for name, obj in parts.items():
    obj.data.transform(obj.matrix_world)
    obj.matrix_world.identity()
    for vertex in obj.data.vertices:
        vertex.co = radius * vertex.co + center
    welded = bmesh.new()
    welded.from_mesh(obj.data)
    bmesh.ops.remove_doubles(welded, verts=list(welded.verts), dist=0.000002)
    bmesh.ops.dissolve_degenerate(welded, edges=list(welded.edges), dist=0.000002)
    welded.to_mesh(obj.data)
    welded.free()
    obj.data.materials[0] = bronze if name == "catch_bowl" else stone

stone_tints = {
    "bedrock": (0.32, 0.35, 0.41, 1),
    "left_buttress": (0.54, 0.58, 0.63, 1),
    "right_buttress": (0.54, 0.58, 0.63, 1),
    "rear_rock_face": (0.54, 0.58, 0.63, 1),
    "lintel": (0.95, 0.98, 1.0, 1),
    "approach": (0.68, 0.70, 0.72, 1),
    "stone_slab": (0.81, 0.81, 0.80, 1),
}

counts = {}
for lod, stone_ratio, bowl_budget in (("PrisonNear", 1.0, 2048), ("PrisonFar", 0.55, 96)):
    bpy.ops.object.select_all(action="DESELECT")
    tier = []
    for name, part in parts.items():
        obj = part.copy()
        obj.data = part.data.copy()
        bpy.context.collection.objects.link(obj)
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        count = triangles(obj)
        budget = bowl_budget if name == "catch_bowl" else max(36, int(count * stone_ratio))
        if count > budget:
            modifier = obj.modifiers.new("Distance simplification", "DECIMATE")
            modifier.ratio = budget / count
            modifier.use_collapse_triangulate = True
            assert bpy.ops.object.modifier_apply(modifier=modifier.name) == {"FINISHED"}
        tint = obj.data.color_attributes.new(name="Stone tint", type="FLOAT_COLOR", domain="CORNER")
        for value in tint.data:
            value.color = stone_tints.get(name, (1, 1, 1, 1))
        obj.data.color_attributes.active_color = tint
        uv = obj.data.uv_layers.new(name="Stone and bronze UV")
        for face in obj.data.polygons:
            assert face.area > 1e-12
            axis = max(range(3), key=lambda index: abs(face.normal[index]))
            u, v = ((1, 2), (0, 2), (0, 1))[axis]
            repeat = 0.45 if name == "catch_bowl" else 1.6
            for index in face.loop_indices:
                co = obj.data.vertices[obj.data.loops[index].vertex_index].co
                uv.uv[index].vector = (co[u] / repeat, co[v] / repeat)
        obj.select_set(False)
        tier.append(obj)
    for obj in tier:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = tier[0]
    assert bpy.ops.object.join() == {"FINISHED"}
    mesh = tier[0]
    mesh.name = lod
    counts[lod] = triangles(mesh)

for part in parts.values():
    bpy.data.objects.remove(part, do_unlink=True)
assert 0 < counts["PrisonFar"] < counts["PrisonNear"] <= 8000
assert bpy.ops.export_scene.gltf(
    filepath=str(target), export_format="GLB", export_tangents=True, export_vertex_color="ACTIVE"
) == {"FINISHED"}
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
assert bpy.ops.import_scene.gltf(filepath=str(target)) == {"FINISHED"}
assert {obj.name for obj in bpy.context.scene.objects} == set(counts)
for obj in bpy.context.scene.objects:
    assert counts[obj.name] == triangles(obj)
    assert obj.data.uv_layers and len(obj.data.materials) == 2
    coords = [obj.matrix_world @ vertex.co for vertex in obj.data.vertices]
    assert all(math.isfinite(value) for co in coords for value in co)
    assert abs(min(co.z for co in coords)) < 0.025
    assert 4.2 <= max(co.z for co in coords) <= 4.7
    assert 8.7 <= max(co.x for co in coords) - min(co.x for co in coords) <= 9.3
    assert 6.6 <= max(co.y for co in coords) - min(co.y for co in coords) <= 7.3
    for mat in obj.data.materials:
        images = [node.image for node in mat.node_tree.nodes if node.type == "TEX_IMAGE"]
        assert len(images) >= 3 and all(tuple(image.size) == (1024, 1024) for image in images)
print("PRISON_VALIDATED", json.dumps(counts))
