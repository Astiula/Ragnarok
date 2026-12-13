"""Measure the source edit and check local topology in rest and posed frames."""
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils.bvhtree import BVHTree

baseline = Path(sys.argv[sys.argv.index("--") + 1])
body = bpy.data.objects["DwalinBody"]
rig = body.parent
with bpy.data.libraries.load(str(baseline), link=False) as (available, loaded):
    loaded.objects = ["DwalinBody"]
prior = loaded.objects[0]
prior_rig = prior.parent
scene = bpy.context.scene
scene.collection.objects.link(prior)
scene.collection.objects.link(prior_rig)

old, new = prior.data, body.data
assert len(old.vertices) == len(new.vertices)
assert len(old.polygons) == len(new.polygons)
assert len(old.edges) == len(new.edges)
for a, b in zip(old.polygons, new.polygons):
    assert a.vertices[:] == b.vertices[:] and a.material_index == b.material_index
    assert b.area > 1e-12
for a, b in zip(old.vertices, new.vertices):
    assert [(g.group, g.weight) for g in a.groups] == [(g.group, g.weight) for g in b.groups]
    if a.co.z < 1.09:
        assert a.co == b.co
uv_changes = set()
for p in old.polygons:
    if any((old.uv_layers.active.uv[index].vector - new.uv_layers.active.uv[index].vector).length > .000001
           for index in p.loop_indices):
        assert new.materials[p.material_index].name == "warm_tan_skin"
        assert all(1.196 <= old.vertices[index].co.z <= 1.249 for index in p.vertices)
        uv_changes.add(p.index)
assert uv_changes
print(f"NECK_UV changed_faces={len(uv_changes)} other_UVs=identical")
for b in rig.data.bones:
    a = prior_rig.data.bones[b.name]
    assert (a.parent.name if a.parent else None) == (b.parent.name if b.parent else None)
    if b.name not in ("Neck", "Head"):
        assert (a.head_local - b.head_local).length < 1e-6
        assert (a.tail_local - b.tail_local).length < 1e-6
assert abs((prior_rig.data.bones["Head"].head_local - rig.data.bones["Head"].head_local).length - .0065) < 1e-6

skin = new.materials.find("warm_tan_skin")
band = [
    p.index for p in old.polygons if p.material_index == skin
    and all(old.vertices[i].co.z > 1.155 for i in p.vertices)
    and min(old.vertices[i].co.z for i in p.vertices) < 1.282
]
assert len(band) > 100
faces = [tuple(old.polygons[i].vertices) for i in band]
indices = [set(face) for face in faces]


def intersecting(obj):
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    vertices = [v.co for v in evaluated.data.vertices]
    tree = BVHTree.FromPolygons(vertices, faces, all_triangles=True)
    return {
        (a, b) for a, b in tree.overlap(tree)
        if a < b and not indices[a].intersection(indices[b])
    }


for frame in (0, 12, 24, 36, 48):
    scene.frame_set(frame)
    a = intersecting(prior)
    b = intersecting(body)
    assert not b.difference(a), (frame, len(a), len(b), len(b.difference(a)))
    print(f"NECK_SKIN frame={frame} baseline_self_intersections={len(a)} candidate_self_intersections={len(b)}")

for label, m in (("baseline", old), ("candidate", new)):
    midline = [v.co for v in m.vertices if abs(v.co.x) < .001 and v.co.y < 0.]
    collar = max(v.z for v in midline if 1.18 < v.z < 1.2 and v.y < -.071)
    crown = max(v.co.z for v in m.vertices)
    nape_outer = m.vertices[6519].co
    nape_inner = m.vertices[6879].co
    print(f"ANATOMY_METRICS {label} crown_m={crown:.6f} rear_collar_m={collar:.6f} "
          f"nape_shelf_depth_m={abs(nape_outer.y - nape_inner.y):.6f} "
          f"nape_shelf_rise_m={nape_inner.z - nape_outer.z:.6f} "
          f"collar_to_nape_outer_m={nape_outer.z - collar:.6f}")
print("NECK_TOPOLOGY weights=identical polygons=identical other_rest_bones=identical")
