"""Reimport the GLB and compare its rest and flexed skin against the editable rig."""
import math
import sys
from pathlib import Path

import bpy
from mathutils.kdtree import KDTree

candidate = Path(sys.argv[sys.argv.index("--") + 1])
bpy.ops.wm.open_mainfile(filepath=str(candidate / "humanoid_rig.blend"))

def snapshot(frame):
    scene = bpy.context.scene
    scene.frame_set(frame)
    rigs = [obj for obj in scene.objects if obj.type == "ARMATURE"]
    bodies = [obj for obj in scene.objects if obj.type == "MESH"
              and any(mod.type == "ARMATURE" for mod in obj.modifiers)]
    assert len(rigs) == len(bodies) == 1, [(obj.name, obj.type) for obj in scene.objects]
    rig, body = rigs[0], bodies[0]
    assert len(rig.data.bones) == 24 and body.data.uv_layers.active
    assert any(mod.type == "ARMATURE" and mod.object == rig for mod in body.modifiers)
    for vertex in body.data.vertices:
        assert 1 <= len(vertex.groups) <= 4
        assert abs(sum(group.weight for group in vertex.groups) - 1) < 1e-5
    parents = {bone.name: bone.parent.name if bone.parent else None for bone in rig.data.bones}
    heads = {bone.name: rig.matrix_world @ bone.head_local for bone in rig.data.bones}
    body.data.calc_loop_triangles()
    assert len(body.data.loop_triangles) == 2180
    assert all(triangle.area > 1e-8 for triangle in body.data.loop_triangles)
    evaluated = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
    positions = [evaluated.matrix_world @ vertex.co for vertex in evaluated.data.vertices]
    assert all(math.isfinite(value) for point in positions for value in point)
    return parents, heads, positions

frames = (0, 24, 48)
editable = {frame: snapshot(frame) for frame in frames}
assert max((a-b).length for a, b in zip(editable[0][2], editable[24][2])) > .3

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = 30
bpy.ops.import_scene.gltf(filepath=str(candidate / "humanoid_rig.glb"))
sizes = [tuple(image.size) for image in bpy.data.images if image.packed_file]
assert sizes == [(1024, 1024)] * 3, sizes
for frame in frames:
    expected_parents, expected_heads, expected_points = editable[frame]
    parents, heads, points = snapshot(frame)
    assert parents == expected_parents
    assert max((head - expected_heads[name]).length for name, head in heads.items()) < .0001
    tree = KDTree(len(expected_points))
    for index, point in enumerate(expected_points):
        tree.insert(point, index)
    tree.balance()
    error = max(tree.find(point)[2] for point in points)
    assert error < .005, (frame, error)
    print(f"BLENDER_SKIN frame={frame} maximum_vertex_difference_m={error:.6f}")
print("BLENDER_REIMPORT bones=24 triangles=2180 embedded_maps=3 errors=0")
