"""Export Mjolnir's distant mesh from the validated close-up GLB with Blender."""
import sys

import bpy

source, output = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=source)

hammer = next(
    obj for obj in bpy.context.scene.objects
    if obj.type == "MESH" and len(obj.data.materials) == 8
)
modifier = hammer.modifiers.new("Distant Mjolnir", "DECIMATE")
modifier.ratio = 1490 / len(hammer.data.polygons)
modifier.use_collapse_triangulate = True

evaluated = hammer.evaluated_get(bpy.context.evaluated_depsgraph_get())
mesh = evaluated.to_mesh()
assert 0 < len(mesh.polygons) <= 1500
assert {face.material_index for face in mesh.polygons} == set(range(8))
evaluated.to_mesh_clear()

# Preserve the slot names for Godot's material overrides without embedding maps.
for slot in hammer.material_slots:
    slot.material.node_tree.nodes.clear()
bpy.ops.object.select_all(action="DESELECT")
hammer.select_set(True)
bpy.context.view_layer.objects.active = hammer
bpy.ops.export_scene.gltf(
    filepath=output,
    export_format="GLB",
    use_selection=True,
    export_apply=True,
    export_animations=False,
)
