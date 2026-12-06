"""Bevel steep exposed edges on a copy of the accepted glacial outcrop."""
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy

source, output = map(Path, sys.argv[sys.argv.index("--") + 1:])
names = ("RockNear", "RockMid", "RockFar")

def load(path):
    for obj in list(bpy.context.scene.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    assert bpy.ops.import_scene.gltf(filepath=str(path)) == {"FINISHED"}
    return [bpy.data.objects[name] for name in names]

def bounds(obj):
    points = [obj.matrix_world @ vertex.co for vertex in obj.data.vertices]
    return [min(p[i] for p in points) for i in range(3)] + [max(p[i] for p in points) for i in range(3)]

def refine(obj, segments, width):
    bpy.context.view_layer.objects.active = obj
    if obj.data.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    mesh = bmesh.new()
    mesh.from_mesh(obj.data)
    bmesh.ops.remove_doubles(mesh, verts=list(mesh.verts), dist=0.00005)
    mesh.normal_update()
    # Protect the contact band and let Blender clamp the bevel at short edges.
    weights = mesh.edges.layers.float.new("bevel_weight_edge")
    for edge in mesh.edges:
        if edge.is_manifold and min(v.co.z for v in edge.verts) > 0.045:
            angle = edge.calc_face_angle()
            edge[weights] = min(1.0, max(0.0, (angle - math.radians(24)) / math.radians(40)))
    mesh.to_mesh(obj.data)
    mesh.free()
    obj.data.validate(clean_customdata=False)
    modifier = obj.modifiers.new("Eroded ridge edges", "BEVEL")
    modifier.limit_method = "WEIGHT"
    modifier.width = width
    modifier.segments = segments
    modifier.loop_slide = False
    assert bpy.ops.object.modifier_apply(modifier=modifier.name) == {"FINISHED"}
    mesh = bmesh.new()
    mesh.from_mesh(obj.data)
    bmesh.ops.triangulate(mesh, faces=list(mesh.faces))
    bmesh.ops.dissolve_degenerate(mesh, edges=list(mesh.edges), dist=0.00005)
    bmesh.ops.triangulate(mesh, faces=list(mesh.faces))
    mesh.normal_update()
    slivers = {min(face.edges, key=lambda edge: edge.calc_length())
               for face in mesh.faces if face.calc_area() < 1e-9}
    if slivers:
        bmesh.ops.collapse(mesh, edges=list(slivers), uvs=True)
        bmesh.ops.triangulate(mesh, faces=list(mesh.faces))
        mesh.normal_update()
    uv_layer = mesh.loops.layers.uv.active
    for face in mesh.faces:
        loops = list(face.loops)
        a, b, c = (loop[uv_layer].uv for loop in loops)
        if abs((b - a).cross(c - a)) < 0.00000001:
            dominant = max(range(3), key=lambda axis: abs(face.normal[axis]))
            u, v = ((1, 2), (0, 2), (0, 1))[dominant]
            sign = 1 if face.normal[dominant] > 0 else -1
            for loop in loops:
                loop[uv_layer].uv = (sign * loop.vert.co[u] / 0.8, loop.vert.co[v] / 0.8)
    mesh.to_mesh(obj.data)
    mesh.free()
    obj.data.validate(clean_customdata=False)


objects = load(source)
baseline = [bounds(obj) for obj in objects]
refine(objects[0], 2, 0.027)
refine(objects[1], 1, 0.014)
material = objects[0].data.materials[0]
shader = material.node_tree.nodes.get("Principled BSDF")
for channel, socket in (("basecolor", "Base Color"), ("normal", "Normal"),
                        ("roughness", "Roughness")):
    node = shader.inputs[socket].links[0].from_node
    if channel == "normal":
        node = node.inputs["Color"].links[0].from_node
    if channel == "roughness":
        material.node_tree.nodes.remove(node)
        node = material.node_tree.nodes.new("ShaderNodeTexImage")
        material.node_tree.links.new(node.outputs["Color"], shader.inputs[socket])
    image = bpy.data.images.load(str(output / "maps" / (channel + ".png")))
    if channel != "basecolor":
        image.colorspace_settings.name = "Non-Color"
    node.image = image
for obj in objects:
    obj.data.materials[0] = material

bpy.ops.file.pack_all()
assert bpy.ops.wm.save_as_mainfile(filepath=str(output / "rocks_detail.blend")) == {"FINISHED"}
target = output / "rocks.glb"
assert bpy.ops.export_scene.gltf(filepath=str(target), export_format="GLB",
                                export_tangents=True) == {"FINISHED"}
assert target.is_file()
counts = []
for obj, reference, limit in zip(load(target), baseline, (12000, 3000, 500)):
    mesh = obj.data
    mesh.calc_loop_triangles()
    counts.append(len(mesh.loop_triangles))
    assert 0 < counts[-1] <= limit
    assert mesh.uv_layers.active
    assert all(math.isfinite(value) for uv in mesh.uv_layers.active.data for value in uv.uv)
    assert all(triangle.area > 1e-10 for triangle in mesh.loop_triangles), (obj.name, min(t.area for t in mesh.loop_triangles))
    measured = bounds(obj)
    assert abs(measured[2]) < 0.003
    assert max(abs(a - b) for a, b in zip(measured, reference)) < 0.025
    shader = mesh.materials[0].node_tree.nodes.get("Principled BSDF")
    assert shader.inputs["Metallic"].default_value == 0
    assert sum(node.type == "TEX_IMAGE" and tuple(node.image.size) == (2048, 2048)
               for node in mesh.materials[0].node_tree.nodes) == 3
assert counts[0] > counts[1] > counts[2] == 182
print("ROCKS_VALIDATED", json.dumps(counts), baseline)
