import sys
from pathlib import Path

import bpy


source, texture_dir, runtime, archive = map(Path, sys.argv[sys.argv.index("--") + 1:])
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.wm.obj_import(filepath=str(source), forward_axis="NEGATIVE_Y", up_axis="Z")
tunic, = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
tunic.name = "WoolTunic"
min_z = min(vertex.co.z for vertex in tunic.data.vertices)
# Procedura normalizes the longest axis to two units. Restore the 1254.6 mm span.
# Rotate around Z so the authored front maps to negative Z in glTF.
for vertex in tunic.data.vertices:
    x, y, z = vertex.co
    vertex.co = (-0.6273 * x, -0.6273 * y, 0.6273 * (z - min_z) + 0.758)
tunic.data.update()
bpy.context.view_layer.update()
assert abs(tunic.dimensions.z - 0.997) < 0.003

images = {}
for key in ("basecolor", "roughness", "metallic", "normal"):
    image = bpy.data.images.load(str(texture_dir / f"{key}.png"))
    assert tuple(image.size) == (1024, 1024)
    if key != "basecolor":
        image.colorspace_settings.name = "Non-Color"
    image.pack()
    images[key] = image

tunic.data.materials.clear()
for name, tint in (("Indigo wool", (0.32, 0.56, 1, 1)),
                   ("Woven binding", (0.57, 0.76, 1, 1))):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    link = material.node_tree.links.new
    shader = nodes.get("Principled BSDF")
    for key, image in images.items():
        node = nodes.new("ShaderNodeTexImage")
        node.image = image
        if key == "normal":
            normal = nodes.new("ShaderNodeNormalMap")
            normal.inputs["Strength"].default_value = 0.34
            link(node.outputs["Color"], normal.inputs["Color"])
            link(normal.outputs["Normal"], shader.inputs["Normal"])
        elif key == "basecolor":
            multiply = nodes.new("ShaderNodeMix")
            multiply.data_type = "RGBA"
            multiply.blend_type = "MULTIPLY"
            multiply.inputs[0].default_value = 1
            multiply.inputs[7].default_value = tint
            link(node.outputs["Color"], multiply.inputs[6])
            link(multiply.outputs[2], shader.inputs["Base Color"])
        else:
            link(node.outputs["Color"], shader.inputs[key.capitalize()])
    tunic.data.materials.append(material)

for face in tunic.data.polygons:
    x, _, z = face.center
    face.material_index = int(z < 0.788 or z > 1.736 or
                              (abs(x) > 0.43 and 0.981 < z < 1.017))
    face.use_smooth = True

bpy.context.view_layer.objects.active = tunic
tunic.data.calc_loop_triangles()
lod0_limit = 18000
if len(tunic.data.loop_triangles) > lod0_limit:
    decimate = tunic.modifiers.new("Runtime mesh budget", "DECIMATE")
    decimate.ratio = (lod0_limit - 200) / len(tunic.data.loop_triangles)
    bpy.ops.object.modifier_apply(modifier=decimate.name)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(island_margin=0.005)
bpy.ops.object.mode_set(mode="OBJECT")
tunic.data.calc_loop_triangles()
print("LOD0 triangles", len(tunic.data.loop_triangles))
assert 0 < len(tunic.data.loop_triangles) <= lod0_limit
bpy.ops.wm.save_as_mainfile(filepath=str(archive))
bpy.ops.export_scene.gltf(filepath=str(runtime), export_format="GLB", export_tangents=True)

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(runtime))
loaded, = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
assert loaded.data.polygons and loaded.data.uv_layers
assert abs(loaded.dimensions.z - 0.997) < 0.003
for material in loaded.data.materials:
    shader = material.node_tree.nodes.get("Principled BSDF")
    for field in ("Base Color", "Roughness", "Metallic", "Normal"):
        assert shader.inputs[field].is_linked, field
print("Blender reimport passed")
