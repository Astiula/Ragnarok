"""Export the verified decorative shield with shared Viking Gods PBR textures."""

import json
from math import pi
from pathlib import Path
import sys

import bpy
from mathutils import Matrix

source, textures, output, budget_path, wood_atlas = map(Path, sys.argv[sys.argv.index('--') + 1:])
budget = json.loads(budget_path.read_text())
texture_size = 1024
assert texture_size <= budget['texture_limits']['weapon']
triangle_budget = budget['mesh_triangle_targets']['weapon_lod0']
look = {
    'weathered_dark_ash': 'ash_wood',
    'dark_forged_iron': 'iron',
    'rubbed_iron_rivet_relief': 'iron',
    'muted_oxide_red_pigment': 'ash_wood',
    'worn_brown_leather': 'leather',
    'rubbed_leather_bands': 'leather',
}

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
bpy.ops.wm.obj_import(filepath=str(source), forward_axis='NEGATIVE_Y', up_axis='Z')
shield = bpy.context.view_layer.objects.active
assert shield.type == 'MESH' and len(bpy.context.selected_objects) == 1
shield.name = 'ShieldVisual'
assert set(look) == {material.name for material in shield.data.materials}
# Convert Procedura's normalized units to metres. Blender +Y becomes Godot -Z.
scale = 0.74 / max(shield.dimensions.x, shield.dimensions.z)
shield.data.transform(Matrix.Rotation(pi, 4, 'Z') @ Matrix.Scale(scale, 4))
shield.data.update()

uv = shield.data.uv_layers.new(name='UVMap')
for face in shield.data.polygons:
    axis = max(range(3), key=lambda index: abs(face.normal[index]))
    u_axis, v_axis = ((1, 2), (0, 2), (0, 1))[axis]
    ash = look[shield.data.materials[face.material_index].name] == 'ash_wood'
    for index in face.loop_indices:
        pos = shield.data.vertices[shield.data.loops[index].vertex_index].co
        if ash:
            # One continuous vertical projection keeps the atlas seams aligned
            # with the original grooves, including their side walls.
            uv.data[index].uv = (0.5 + pos.x / 0.74, 0.5 + pos.z / 0.74)
        else:
            uv.data[index].uv = (0.5 + pos[u_axis] / 0.37, 0.5 + pos[v_axis] / 0.45)

for material in shield.data.materials:
    family = look[material.name]
    shader = next(node for node in material.node_tree.nodes if node.type == 'BSDF_PRINCIPLED')
    channels = {'roughness': 'Roughness', 'metallic': 'Metallic',
                'normal': 'Normal', 'basecolor': 'Base Color'}
    for channel, socket in channels.items():
        tree = material.node_tree
        node = tree.nodes.new('ShaderNodeTexImage')
        image_path = textures / family / f'{channel}.png'
        if family == 'ash_wood' and channel == 'basecolor':
            image_path = wood_atlas / f'{material.name}.png'
        node.image = bpy.data.images.load(str(image_path), check_existing=True)
        assert tuple(node.image.size) == (texture_size, texture_size)
        if channel != 'basecolor':
            node.image.colorspace_settings.name = 'Non-Color'
        if channel == 'normal':
            normal = tree.nodes.new('ShaderNodeNormalMap')
            tree.links.new(node.outputs['Color'], normal.inputs['Color'])
            tree.links.new(normal.outputs['Normal'], shader.inputs[socket])
        else:
            tree.links.new(node.outputs['Color'], shader.inputs[socket])

shield.data.calc_loop_triangles()
triangles = len(shield.data.loop_triangles)
assert 0 < triangles <= triangle_budget
root = bpy.data.objects.new('RoundShield', None)
bpy.context.collection.objects.link(root)
shield.parent = root
bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.37, depth=0.076, rotation=(pi / 2, 0, 0))
proxy = bpy.context.object
proxy.name = 'Shield-convcolonly'
proxy.parent = root
triangulate = proxy.modifiers.new('Triangulate', 'TRIANGULATE')
bpy.ops.object.modifier_apply(modifier=triangulate.name)
bpy.ops.export_scene.gltf(filepath=str(output), export_format='GLB', export_tangents=True)

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
# Clear orphaned export datablocks so reimport retains the original material names.
bpy.data.orphans_purge(do_recursive=True)
bpy.ops.import_scene.gltf(filepath=str(output))
visual = bpy.data.objects['ShieldVisual']
visual.data.calc_loop_triangles()
assert len(visual.data.loop_triangles) == triangles and visual.data.uv_layers.active
assert abs(visual.dimensions.x - 0.74) < 0.001 and abs(visual.dimensions.z - 0.74) < 0.001
assert all(abs(sum(visual.bound_box[i][axis] for i in range(8)) / 8) < 0.001 for axis in (0, 2))
assert bpy.data.objects['Shield-convcolonly'].type == 'MESH'
materials = set(visual.data.materials)
assert {material.name for material in materials} == set(look)
images = set()
for material in materials:
    packed = {node.image for node in material.node_tree.nodes if node.type == 'TEX_IMAGE'}
    assert len(packed) == 3
    assert all(image and image.packed_file and tuple(image.size) == (texture_size, texture_size) for image in packed)
    images.update(packed)
print('SHIELD_VALIDATION', json.dumps({'visual_triangles': triangles, 'diameter_m': 0.74,
                                      'embedded_texture_size': [texture_size, texture_size],
                                      'embedded_images': len(images), 'collision_proxies': 1}), flush=True)
