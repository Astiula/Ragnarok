"""Apply the die finish to the accepted die.blend opened in Blender.

blender -b die.blend --python-exit-code 1 --python apply_finish.py -- TEXTURES OUTPUT
"""
from collections import Counter
import hashlib
import json
from pathlib import Path
import struct
import sys

import bpy

textures, output = map(Path, sys.argv[sys.argv.index("--") + 1:])
source = Path(bpy.data.filepath)
die = bpy.data.objects["BoardDie"]
maps = {}


def finish(material, identity, metallic):
    directory = textures / identity
    inputs = material.node_tree.nodes.get("Principled BSDF").inputs
    inputs["Metallic"].default_value = metallic
    for node in list(material.node_tree.nodes):
        if node.type == "TEX_IMAGE":
            material.node_tree.nodes.remove(node)
    maps[identity] = {"provenance": json.loads((directory / "provenance.json").read_text())}
    for channel, socket, color_space in (
        ("basecolor", "Base Color", "sRGB"),
        ("roughness", "Roughness", "Non-Color"),
        ("normal", "Normal", "Non-Color"),
    ):
        path = directory / (channel + ".png")
        image = bpy.data.images.load(str(path))
        assert tuple(image.size) == (1024, 1024)
        image.name = identity + "_" + channel
        image.colorspace_settings.name = color_space
        image.pack()
        image.filepath = "//" + image.name + ".png"
        maps[identity][channel] = {
            "path": str(path), "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            "color_space": color_space, "size": list(image.size),
        }
        node = material.node_tree.nodes.new("ShaderNodeTexImage")
        node.image = image
        color = node.outputs["Color"]
        if channel == "normal":
            normal = material.node_tree.nodes.new("ShaderNodeNormalMap")
            normal.inputs["Strength"].default_value = 0.35 if metallic else 0.55
            material.node_tree.links.new(color, normal.inputs["Color"])
            color = normal.outputs["Normal"]
        material.node_tree.links.new(color, inputs[socket])


def triangles(obj):
    mesh = obj.data
    mesh.calc_loop_triangles()
    counts = Counter()
    for triangle in mesh.loop_triangles:
        name = mesh.materials[triangle.material_index].name.split(".")[0]
        vertices = [
            tuple(round(coordinate, 5) for coordinate in obj.matrix_world @ mesh.vertices[i].co)
            for i in triangle.vertices
        ]
        counts[(name, tuple(sorted(vertices)))] += 1
    return counts


finish(die.data.materials["die_body"], "ash_wood", 0.0)
finish(die.data.materials["die_pips"], "gold", 1.0)
for image in list(bpy.data.images):
    if image.users == 0:
        bpy.data.images.remove(image)
bpy.ops.object.select_all(action="DESELECT")
die.select_set(True)
bpy.context.view_layer.objects.active = die
expected = triangles(die)
glb = output / "die.glb"
bpy.ops.export_scene.gltf(filepath=str(glb), export_format="GLB", use_selection=True)
bpy.ops.import_scene.gltf(filepath=str(glb))
imported, = [obj for obj in bpy.context.selected_objects if obj.type == "MESH"]
assert triangles(imported) == expected
assert imported.data.uv_layers
bpy.data.objects.remove(imported, do_unlink=True)

data = glb.read_bytes()
length, = struct.unpack_from("<I", data, 12)
document = json.loads(data[20:20 + length])
sizes = []
for image in document["images"]:
    view = document["bufferViews"][image["bufferView"]]
    start = 28 + length + view.get("byteOffset", 0)
    assert data[start:start + 8] == b"\x89PNG\r\n\x1a\n"
    sizes.append(struct.unpack_from(">II", data, start + 16))
assert sizes == [(1024, 1024)] * 6
for material in document["materials"]:
    pbr = material["pbrMetallicRoughness"]
    assert "baseColorTexture" in pbr and "metallicRoughnessTexture" in pbr
    assert "normalTexture" in material
    assert pbr.get("metallicFactor", 1.0) == (1.0 if material["name"] == "die_pips" else 0.0)

scene = bpy.context.scene
camera = scene.camera
for filename, position in (
    ("preview_124.png", (2, -2, 2)),
    ("preview_356.png", (-2, 2, -2)),
):
    camera.location = position
    camera.rotation_euler = (-camera.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(output / filename)
    bpy.ops.render.render(write_still=True)
scene.render.filepath = "//preview_356.png"
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(output / "die_finish.blend"))
(output / "finish_validation.json").write_text(json.dumps({
    "method": "Material-only Blender repair using accepted geometry and UVs",
    "source_blend_sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
    "runtime_glb_sha256": hashlib.sha256(data).hexdigest(),
    "materials": maps,
    "blender_reimport": "Matched triangle positions and material assignments against accepted source",
    "triangles": sum(expected.values()),
    "embedded_image_sizes": sizes,
}, indent=2) + "\n")
