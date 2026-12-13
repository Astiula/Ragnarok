"""Compare editable topology, rig, weights, images and landmarks to the baseline."""
from collections import Counter
import hashlib
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector

baseline = Path(sys.argv[sys.argv.index("--") + 1])
body = bpy.data.objects["EinheriarBody"]
with bpy.data.libraries.load(str(baseline), link=True) as (_, source):
    source.objects = ["EinheriarBody"]
original = source.objects[0]
mesh, old = body.data, original.data
assert [tuple(p.vertices) for p in mesh.polygons] == [tuple(p.vertices) for p in old.polygons]
assert Counter(key for p in mesh.polygons for key in p.edge_keys) == Counter(key for p in old.polygons for key in p.edge_keys)
assert all(p.area > 1e-12 for p in mesh.polygons)
assert all(math.isfinite(x) for normal in mesh.corner_normals for x in normal.vector)
assert all(math.isfinite(x) for uv in mesh.uv_layers.active.uv for x in uv.vector)
for current, previous in zip(mesh.vertices, old.vertices):
    assert [(g.group, g.weight) for g in current.groups] == [(g.group, g.weight) for g in previous.groups]
    if previous.co.z < 1.439:
        assert current.co == previous.co
    if previous.co.z > 1.610:
        assert (current.co - previous.co - Vector((0, 0, -.005))).length < 1e-6

for bone in body.parent.data.bones:
    old_bone = original.parent.data.bones[bone.name]
    assert [b.name for b in bone.parent_recursive] == [b.name for b in old_bone.parent_recursive]
    if bone.name not in {"Neck", "Head"}:
        assert bone.matrix_local == old_bone.matrix_local, bone.name


def image_signature(material):
    return sorted(
        (node.image.colorspace_settings.name, tuple(node.image.size),
         hashlib.sha256(node.image.packed_file.data).hexdigest())
        for node in material.node_tree.nodes if node.type == "TEX_IMAGE"
    )


assert len(mesh.materials) == len(old.materials) == 14
for material, previous in zip(mesh.materials, old.materials):
    assert image_signature(material) == image_signature(previous)

skin = {index for face in old.polygons if face.material_index == 4 for index in face.vertices}
for label, location, indices in (
    ("lateral_neck_base", (.069, -.007, 1.483), skin),
    ("throat", (0, .048, 1.520), skin),
    ("nape", (0, -.052, 1.551), skin),
    ("jaw", (0, .075, 1.551), skin),
    ("shoulder", (.191, 0, 1.445), range(len(old.vertices))),
    ("skull_top", (0, 0, 1.799), range(len(old.vertices))),
):
    target = Vector(location)
    index = min(indices, key=lambda i: (old.vertices[i].co - target).length_squared)
    before, after = old.vertices[index].co, mesh.vertices[index].co
    print(label, index, "before_mm", [round(v * 1000, 2) for v in before],
          "after_mm", [round(v * 1000, 2) for v in after])
print("EINHERIAR_SOURCE_CHECK errors=0")
