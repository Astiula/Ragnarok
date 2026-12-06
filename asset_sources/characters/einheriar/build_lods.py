"""Generate skinned distance meshes from the verified near mesh."""
import sys
from pathlib import Path

import bpy

candidate = Path(sys.argv[sys.argv.index("--") + 1])
sys.path.insert(0, str(candidate))
from far_mesh import silhouette

scene = bpy.context.scene
body = bpy.data.objects["EinheriarBody"]
for tier, budget in enumerate((19500, 5850, 1450, 480), start=1):
    existing = bpy.data.objects.get(f"EinheriarLOD{tier}")
    if existing is not None and tier != 4:
        continue
    if existing is not None:
        bpy.data.objects.remove(existing, do_unlink=True)
    lod = body.copy()
    lod.data = body.data.copy()
    lod.name = lod.data.name = f"EinheriarLOD{tier}"
    scene.collection.objects.link(lod)
    skin = lod.modifiers[0]
    lod.modifiers.remove(skin)
    bpy.context.view_layer.objects.active = lod
    bpy.ops.object.select_all(action="DESELECT")
    lod.select_set(True)
    if tier == 4:
        silhouette(lod, bpy.data.objects["EinheriarLOD3"])
    else:
        reducer = lod.modifiers.new("Distance simplification", "DECIMATE")
        reducer.ratio = budget / len(lod.data.polygons)
        reducer.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=reducer.name)
        lod.data.validate(clean_customdata=False)
        lod.data.update()
    assert len(lod.data.polygons) <= (500 if tier == 4 else budget + 10), (tier, len(lod.data.polygons))

    # Collapse interpolation can add influences and alter their total.
    for vertex in lod.data.vertices:
        weights = sorted(((g.group, g.weight) for g in vertex.groups), key=lambda g: (-g[1], g[0]))
        largest = [(group, weight) for group, weight in weights[:4] if weight > .0001]
        total = sum(weight for _, weight in largest)
        assert total > 0, (tier, vertex.index)
        for group, _ in weights:
            lod.vertex_groups[group].remove([vertex.index])
        for group, weight in largest:
            lod.vertex_groups[group].add([vertex.index], weight/total, "REPLACE")

    skin = lod.modifiers.new("Humanoid Skin", "ARMATURE")
    skin.object = body.parent
    print(f"EINHERIAR_LOD_BUILD tier={tier} triangles={len(lod.data.polygons)}")

bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(candidate / "einheriar.blend"))
bpy.ops.export_scene.gltf(filepath=str(candidate / "einheriar.glb"), export_format="GLB",
                          export_animations=True, export_tangents=True,
                          export_all_influences=False, export_animation_mode="ACTIONS")
