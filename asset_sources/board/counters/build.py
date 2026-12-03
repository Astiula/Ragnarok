"""Build the reusable board counter with the pinned Blender executable.

Pass the texture directory, roster JSON, output source directory and output
runtime directory after --. All dimensions below are in metres.
"""
import json
import math
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

textures, roster_path, source, runtime = map(Path, sys.argv[sys.argv.index("--") + 1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"

# Each course gives the half-width, corner chamfer and height.
courses = [
    (0.569, 0.057, 0.000), (0.625, 0.070, 0.036),
    (0.625, 0.070, 0.101), (0.591, 0.064, 0.135),
    (0.541, 0.060, 0.135), (0.517, 0.055, 0.114),
]
vertices = []
for width, cut, height in courses:
    a = width - cut
    vertices.extend((x, y, height) for x, y in (
        (-a, -width), (a, -width), (width, -a), (width, a),
        (a, width), (-a, width), (-width, a), (-width, -a),
    ))
faces = [tuple(reversed(range(8)))]
for above in range(8, len(vertices), 8):
    below = above - 8
    for i in range(8):
        j = (i + 1) % 8
        faces.append((below + i, below + j, above + j, above + i))
faces.append(tuple(range(len(vertices) - 8, len(vertices))))
mesh = bpy.data.meshes.new("Chamfered counter")
mesh.from_pydata(vertices, [], faces)
mesh.update()
bm = bmesh.new()
bm.from_mesh(mesh)
assert all(edge.is_manifold and edge.is_contiguous for edge in bm.edges)
assert bm.calc_volume(signed=True) > 0
bm.free()
mesh.calc_loop_triangles()
assert len(mesh.loop_triangles) <= 500
counter = bpy.data.objects.new("Counter", mesh)
scene.collection.objects.link(counter)
bpy.context.view_layer.objects.active = counter
counter.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(island_margin=0.025)
bpy.ops.object.mode_set(mode="OBJECT")

material = bpy.data.materials.new("Ash wood")
material.use_nodes = True
mesh.materials.append(material)
nodes = material.node_tree.nodes
links = material.node_tree.links
shader = nodes.get("Principled BSDF")
shader.inputs["Metallic"].default_value = 0.0
for name, socket in [("basecolor", "Base Color"), ("roughness", "Roughness"), ("normal", "Normal")]:
    original = bpy.data.images.load(str(textures / f"{name}.png"))
    assert tuple(original.size) == (1024, 1024)
    if name != "basecolor":
        original.colorspace_settings.name = "Non-Color"
    original.scale(512, 512)
    original.pack()
    image = nodes.new("ShaderNodeTexImage")
    image.image = original
    output = image.outputs["Color"]
    if name == "normal":
        normal = nodes.new("ShaderNodeNormalMap")
        links.new(output, normal.inputs["Color"])
        output = normal.outputs["Normal"]
    links.new(output, shader.inputs[socket])

bpy.ops.export_scene.gltf(
    filepath=str(runtime / "counter.glb"), use_selection=True,
    export_format="GLB", export_image_format="AUTO",
)
camera_data = bpy.data.cameras.new("Counter preview")
camera_data.type = "ORTHO"
camera = bpy.data.objects.new("Counter preview", camera_data)
scene.collection.objects.link(camera)
scene.camera = camera

def aim(obj, location, target):
    obj.location = location
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()

for name, location, energy, size in [
    ("Key", (-2, -3, 5), 650, 3.5), ("Fill", (2, 1, 4), 450, 3.0),
]:
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.shape = "DISK"
    data.size = size
    light = bpy.data.objects.new(name, data)
    scene.collection.objects.link(light)
    aim(light, location, (0, 0, 0))

scene.render.engine = "CYCLES"
scene.cycles.samples = 24
scene.cycles.use_denoising = True
scene.render.film_transparent = True
scene.render.image_settings.color_mode = "RGBA"
scene.render.resolution_percentage = 100
scene.render.resolution_x = scene.render.resolution_y = 512
scene.render.threads_mode = "FIXED"
scene.render.threads = 4
scene.view_settings.view_transform = "Standard"
aim(camera, (1.7, -2.4, 1.8), (0, 0, 0.07))
camera_data.ortho_scale = 1.95
scene.render.filepath = str(source / "closeup.png")
bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=str(source / "counter.blend"))

# Keep the board silhouette square and use the exact same mesh and PBR inputs.
scene.view_settings.look = "None"
aim(camera, (0, 0, 3), (0, 0, 0))
camera.rotation_euler = (0, 0, 0)
camera_data.ortho_scale = 1.28
scene.render.resolution_x = scene.render.resolution_y = 256
scene.render.filepath = str(runtime / "counter_top.png")
bpy.ops.render.render(write_still=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(runtime / "counter.glb"))
imported, = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
imported.data.calc_loop_triangles()
assert len(imported.data.loop_triangles) == len(faces) * 2 + 8
assert imported.data.uv_layers
assert imported.location.length < 1e-6
assert all(math.isclose(a, b, abs_tol=1e-5) for a, b in zip(imported.dimensions, (1.25, 1.25, 0.135)))
imported_images = [image for image in bpy.data.images if image.packed_file]
assert len(imported_images) == 3
assert all(tuple(image.size) == (512, 512) for image in imported_images)
roster = json.loads(roster_path.read_text())
inventory = [
    {**unit, "copy": index + 1}
    for unit in roster["units"] for index in range(unit["count"])
]
assert len(inventory) == 41
report = {
    "method": "Text-only deterministic Blender build under the simple board props provision",
    "blender": bpy.app.version_string,
    "blender_reimport": "passed",
    "closed_manifold_source": True,
    "triangles": len(imported.data.loop_triangles),
    "dimensions_m": list(imported.dimensions),
    "origin": "Bottom centre",
    "collision_proxy": "Centred BoxShape3D, 1.25 x 0.135 x 1.25 m",
    "lod": "Single shared mesh below the 500-triangle counter ceiling",
    "rig": "Static counter",
    "pbr_source": str(textures),
    "pbr_provenance": json.loads((textures / "provenance.json").read_text()),
    "pbr_maps": {"basecolor": "sRGB", "roughness": "linear", "normal": "OpenGL +Y", "metallic": 0},
    "embedded_image_sizes": [list(image.size) for image in imported_images],
    "top_sprite_size": [256, 256],
    "roster": "data/tsr_roster.json",
    "roster_source": roster["source"],
    "roster_scope": roster["note"],
    "inventory_count": len(inventory),
    "inventory": inventory,
}
(source / "validation.json").write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n")
