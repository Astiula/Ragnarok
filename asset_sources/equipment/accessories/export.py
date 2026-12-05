import bpy
import sys
from pathlib import Path
from math import hypot

source, textures, runtime, archive = map(Path, sys.argv[sys.argv.index("--") + 1:])
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.wm.obj_import(filepath=str(source), forward_axis="NEGATIVE_Y", up_axis="Z")
mesh, = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
mesh.name = "CloakBrooch"
for vertex in mesh.data.vertices:
    vertex.co *= 0.033
    vertex.co.z += 0.004425
mesh.data.update()
bpy.context.view_layer.update()
assert abs(mesh.dimensions.x - 0.066) < 0.00001
assert abs(min(v.co.z for v in mesh.data.vertices)) < 0.000001

images = {}
for name in ("basecolor", "roughness", "metallic", "normal"):
    image = bpy.data.images.load(str(textures / (name + ".png")))
    assert tuple(image.size) == (1024, 1024)
    if name != "basecolor":
        image.colorspace_settings.name = "Non-Color"
    image.pack()
    images[name] = image

material = bpy.data.materials.new("Cast bronze")
material.use_nodes = True
nodes = material.node_tree.nodes
link = material.node_tree.links.new
shader = nodes.get("Principled BSDF")
for key, image in images.items():
    node = nodes.new("ShaderNodeTexImage")
    node.image = image
    if key == "normal":
        normal = nodes.new("ShaderNodeNormalMap")
        normal.inputs["Strength"].default_value = 0.28
        link(node.outputs["Color"], normal.inputs["Color"])
        link(normal.outputs["Normal"], shader.inputs["Normal"])
    else:
        link(node.outputs["Color"], shader.inputs[{"basecolor": "Base Color",
             "roughness": "Roughness", "metallic": "Metallic"}[key]])
mesh.data.materials.append(material)

color = mesh.data.color_attributes.new(name="Finish", type="FLOAT_COLOR", domain="CORNER")
material = mesh.data.materials[0]
nodes = material.node_tree.nodes
links = material.node_tree.links
socket = nodes.get("Principled BSDF").inputs["Base Color"]
base = socket.links[0].from_socket
vertex_color = nodes.new("ShaderNodeVertexColor")
vertex_color.layer_name = color.name
multiply = nodes.new("ShaderNodeMixRGB")
multiply.blend_type = "MULTIPLY"
multiply.inputs[0].default_value = 1
links.new(base, multiply.inputs[1])
links.new(vertex_color.outputs["Color"], multiply.inputs[2])
links.new(multiply.outputs["Color"], socket)
for face in mesh.data.polygons:
    x, y, z = face.center * 1000
    radius = hypot(x, y)
    dark = face.normal.z > 0.3 and ((23.55 < radius < 24.7 and 6.15 < z < 6.41)
                                    or (27.4 < radius < 28.45 and 5.65 < z < 5.95))
    bright = radius < 22 and z > 8.08
    tint = (0.46, 0.39, 0.33, 1) if dark else (1, 1, 1, 1) if bright else (0.81, 0.77, 0.72, 1)
    for index in face.loop_indices:
        color.data[index].color = tint

bpy.context.view_layer.objects.active = mesh
mesh.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(island_margin=0.012)
bpy.ops.object.mode_set(mode="OBJECT")
mesh.data.calc_loop_triangles()
assert 0 < len(mesh.data.loop_triangles) <= 6000
print("BROOCH TRIANGLES", len(mesh.data.loop_triangles))
bpy.ops.wm.save_as_mainfile(filepath=str(archive))
bpy.ops.export_scene.gltf(filepath=str(runtime), export_format="GLB",
                         export_tangents=True, export_vertex_color="ACTIVE")

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(runtime))
loaded, = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
assert loaded.data.polygons and loaded.data.uv_layers and loaded.data.color_attributes
assert abs(loaded.dimensions.x - 0.066) < 0.00001
shader = loaded.data.materials[0].node_tree.nodes.get("Principled BSDF")
for field in ("Base Color", "Roughness", "Metallic", "Normal"):
    assert shader.inputs[field].is_linked, field
print("BROOCH BLENDER REIMPORT PASS")
