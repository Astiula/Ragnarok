"""Reimport and compare the exported geometry, bind hierarchy and sampled deformation."""
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils.kdtree import KDTree

candidate = Path(sys.argv[sys.argv.index("--") + 1])
scene = bpy.context.scene
original = bpy.data.objects["WalkirieBody"]
original_rig = original.parent
bpy.ops.import_scene.gltf(filepath=str(candidate / "walkirie.glb"))
mesh = next(obj for obj in bpy.context.selected_objects if obj.type == "MESH" and obj.name.startswith("WalkirieBody"))
rig = next(mod.object for mod in mesh.modifiers if mod.type == "ARMATURE")
assert len(rig.data.bones) == len(original_rig.data.bones) == 24
for bone in original_rig.data.bones:
    imported = rig.data.bones[bone.name]
    assert (bone.parent.name if bone.parent else None) == (imported.parent.name if imported.parent else None)
    a = original_rig.matrix_world @ bone.head_local
    b = rig.matrix_world @ imported.head_local
    assert (a-b).length < .0001, bone.name
assert len(mesh.data.polygons) == len(original.data.polygons) <= 40000
assert mesh.data.uv_layers.active and all(face.area > 1e-12 for face in mesh.data.polygons)
assert all(math.isfinite(value) for loop in mesh.data.uv_layers.active.uv for value in loop.vector)
source_slots = {original.data.materials[face.material_index].name for face in original.data.polygons}
assert {material.name.split(".")[0] for material in mesh.data.materials} == source_slots
for material in mesh.data.materials:
    images = [node.image for node in material.node_tree.nodes if node.type == "TEX_IMAGE"]
    assert len(images) >= 3 and all(tuple(img.size) == (1024, 1024) for img in images), material.name
blended = 0
for vertex in mesh.data.vertices:
    weights = [group.weight for group in vertex.groups]
    assert 0 < len(weights) <= 4 and abs(sum(weights)-1.) < .002
    blended += len(weights) > 1
assert blended > 100

def action_slot(armature, clip):
    for track in armature.animation_data.nla_tracks:
        for strip in track.strips:
            if strip.action.name.split(".")[0] == clip:
                armature.animation_data.action = strip.action
                armature.animation_data.action_slot = strip.action_slot
                armature.animation_data.use_nla = False
                return
    assert armature.animation_data.action.name.split(".")[0] == clip

def points(obj):
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    return [evaluated.matrix_world @ vertex.co for vertex in evaluated.data.vertices]

action_slot(original_rig, "RigCalibration")
action_slot(rig, "RigCalibration")
rest = None
for frame in (0, 12, 24, 36, 48):
    scene.frame_set(frame)
    source = points(original)
    imported = points(mesh)
    tree = KDTree(len(source))
    for index, value in enumerate(source):
        tree.insert(value, index)
    tree.balance()
    worst = max(tree.find(value)[2] for value in imported)
    assert worst < .001, (frame, worst)
    if rest is None:
        rest = source
    movement = max((a-b).length for a, b in zip(rest, source))
    if frame == 24:
        assert movement > .1
    print(f"WALKIRIE_REIMPORT frame={frame} point_error={worst:.7f} max_motion={movement:.4f}")
print(f"WALKIRIE_REIMPORT bones=24 triangles={len(mesh.data.polygons)} mixed_vertices={blended} errors=0")
