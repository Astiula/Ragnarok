"""Repair the completed Procedura OBJ in Blender, in its original axes."""
import hashlib
import itertools
import json
import struct
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

source = Path(sys.argv[sys.argv.index("--") + 1])
evidence = Path(__file__).parent
runtime = evidence.parents[2] / "assets/packs/default/board/die"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=str(source), forward_axis='NEGATIVE_Y', up_axis='Z')
die = bpy.context.selected_objects[0]
die.name = "BoardDie"
body = die.data.materials[0]
body.name = "die_body"
bm = bmesh.new()
bm.from_mesh(die.data)

axes = [
    (Vector((0, 0, 1)), 1), (Vector((0, 1, 0)), 2),
    (Vector((1, 0, 0)), 3), (Vector((-1, 0, 0)), 4),
    (Vector((0, -1, 0)), 5), (Vector((0, 0, -1)), 6),
]
floor_centers = []
for normal, count in axes:
    # Each recess has interior vertices in a small cluster around a grid point.
    samples = [v.co for v in bm.verts if 0.94 < normal.dot(v.co) < 0.95
               and max(abs(v.co[i]) for i in range(3) if not normal[i]) < 0.7]
    centers = {tuple(round(float(c) * 2) / 2 for c in p - normal * normal.dot(p))
               for p in samples}
    assert len(centers) == count, (normal, centers, count)
    floor_centers.extend((normal.copy(), Vector(c)) for c in sorted(centers))

def cut(normal, offset):
    result = bmesh.ops.bisect_plane(
        bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces),
        dist=0.000002, plane_co=normal * (offset / normal.length_squared),
        plane_no=normal.normalized(), clear_outer=True)
    boundary = [e for e in result["geom_cut"]
                if isinstance(e, bmesh.types.BMEdge) and e.is_boundary]
    if boundary:
        filled = bmesh.ops.holes_fill(bm, edges=boundary, sides=0)
        assert len(filled["faces"]) == 1

before = BVHTree.FromBMesh(bm)
missing_edges = []
for a, b in itertools.combinations(range(3), 2):
    for sa, sb in itertools.product((-1, 1), repeat=2):
        n = Vector((0, 0, 0))
        n[a], n[b] = sa, sb
        hit, _, _, _ = before.ray_cast(n * 2, -n.normalized())
        if abs(hit.dot(n) - 1.9) >= 0.0001:
            missing_edges.append(list(n))
assert len(missing_edges) == 4 and all(n[1] == 0 for n in missing_edges)
for n in missing_edges:
    cut(Vector(n), 1.9)
for signs in itertools.product((-1, 1), repeat=3):
    cut(Vector(signs), 2.8)
bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
assert all(e.is_manifold and e.is_contiguous for e in bm.edges)
seen = set()
pending = [next(iter(bm.verts))]
while pending:
    vertex = pending.pop()
    if vertex not in seen:
        seen.add(vertex)
        pending.extend(e.other_vert(vertex) for e in vertex.link_edges)
assert len(seen) == len(bm.verts) and bm.calc_volume(signed=True) > 0

def pbr(material, color, roughness):
    material.use_nodes = True
    material.diffuse_color = (*color, 1)
    bsdf = material.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = 0
    img = bpy.data.images.new(material.name + "_basecolor", 1024, 1024)
    img.generated_color = (*color, 1)
    img.pack()
    tex = material.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = img
    material.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

bsdf = body.node_tree.nodes.get("Principled BSDF")
pbr(body, tuple(bsdf.inputs["Base Color"].default_value[:3]), 0.74)
pips = bpy.data.materials.new("die_pips")
pbr(pips, (0.023, 0.014, 0.009), 0.66)
die.data.materials.append(pips)
for face in bm.faces:
    face.material_index = int(any(
        min(n.dot(v.co) for v in face.verts) < 0.999
        and all((v.co - n * n.dot(v.co) - c).length < 0.18
                and n.dot(v.co) > 0.94 for v in face.verts)
        for n, c in floor_centers))

bm.faces.ensure_lookup_table()
surface = BVHTree.FromBMesh(bm)
edges, corners, recesses = [], [], []
for a, b in itertools.combinations(range(3), 2):
    for sa, sb in itertools.product((-1, 1), repeat=2):
        n = Vector((0, 0, 0))
        n[a], n[b] = sa, sb
        for offset in (-0.75, 0, 0.75):
            start = n * 2
            start[3-a-b] = offset
            hit, outward, _, _ = surface.ray_cast(start, -n.normalized())
            assert abs(hit.dot(n) - 1.9) < 0.0001 and outward.dot(n.normalized()) > 0.999
        edges.append(list(n))
for signs in itertools.product((-1, 1), repeat=3):
    n = Vector(signs)
    hit, outward, _, _ = surface.ray_cast(n * 2, -n.normalized())
    assert abs(hit.dot(n) - 2.8) < 0.0001 and outward.dot(n.normalized()) > 0.999
    corners.append(signs)
for n, c in floor_centers:
    hit, _, index, _ = surface.ray_cast(n * 2 + c, -n)
    assert bm.faces[index].material_index == 1
    assert abs(n.dot(hit) - 0.9425) < 0.0001
    recesses.append({"normal": list(n), "center": list(c), "depth": 1 - n.dot(hit)})
dark = {f for f in bm.faces if f.material_index == 1}
components = 0
while dark:
    components += 1
    pending = [dark.pop()]
    while pending:
        for edge in pending.pop().edges:
            for neighbor in edge.link_faces:
                if neighbor in dark:
                    dark.remove(neighbor)
                    pending.append(neighbor)
assert components == 21

# Planar UVs suffice for the existing flat-color finish and the dark insets.
uv = bm.loops.layers.uv.verify()
for face in bm.faces:
    axis = max(range(3), key=lambda i: abs(face.normal[i]))
    u, v = [i for i in range(3) if i != axis]
    for loop in face.loops:
        loop[uv].uv = ((loop.vert.co[u] + 1) / 2, (loop.vert.co[v] + 1) / 2)
for vert in bm.verts:
    vert.co *= 0.325
bm.to_mesh(die.data)
bm.free()
die.data.update()

# Pip-free convex hull of the chamfered envelope, in Godot coordinates.
points = []
for signs in itertools.product((-1, 1), repeat=3):
    for axis in range(3):
        x, y, z = [sign * (1 if i == axis else 0.9) * 0.325 for i, sign in enumerate(signs)]
        points.extend((x, z, -y))
(runtime / "die_collision.tres").write_text(
    '[gd_resource type="ConvexPolygonShape3D" format=3]\n\n[resource]\n'
    'points = PackedVector3Array(' + ', '.join(f'{v:.6f}' for v in points) + ')\n')
glb = runtime / "die.glb"
bpy.ops.export_scene.gltf(filepath=str(glb), export_format='GLB', use_selection=True)
original = die.data
bpy.ops.import_scene.gltf(filepath=str(glb))
imported, = [o for o in bpy.context.selected_objects if o.type == 'MESH']
tree = KDTree(len(original.vertices))
for v in original.vertices:
    tree.insert(die.matrix_world @ v.co, v.index)
tree.balance()
assert all(tree.find(imported.matrix_world @ v.co)[2] < 0.00001
           for v in imported.data.vertices)
assert {s.name.split(".")[0] for s in imported.material_slots} == {"die_body", "die_pips"}
original.calc_loop_triangles()
imported.data.calc_loop_triangles()
assert len(original.loop_triangles) == len(imported.data.loop_triangles)
bpy.data.objects.remove(imported, do_unlink=True)

data = glb.read_bytes()
length, = struct.unpack_from("<I", data, 12)
doc = json.loads(data[20:20+length])
sizes = []
for im in doc["images"]:
    view = doc["bufferViews"][im["bufferView"]]
    image_offset = 28 + length + view.get("byteOffset", 0)
    assert data[image_offset:image_offset + 8] == b"\x89PNG\r\n\x1a\n"
    sizes.append(struct.unpack_from(">II", data, image_offset + 16))
assert sizes == [(1024, 1024)] * 2

scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 16
scene.cycles.use_denoising = True
scene.world = bpy.data.worlds.new("Studio")
scene.world.color = (0.35, 0.35, 0.35)
scene.render.resolution_x = scene.render.resolution_y = 600
scene.render.resolution_percentage = 100
camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
scene.collection.objects.link(camera)
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 1.45
scene.camera = camera
for position, power in [((1, -2, 3), 220), ((-2, 1, 1.5), 170), ((-1, 2, -3), 190)]:
    light = bpy.data.lights.new("Softbox", 'AREA')
    light.energy, light.size = power, 3
    obj = bpy.data.objects.new("Softbox", light)
    scene.collection.objects.link(obj)
    obj.location = position
    obj.rotation_euler = (-obj.location).to_track_quat('-Z', 'Y').to_euler()
for filename, pos in [("preview_124.png", (2, -2, 2)), ("preview_356.png", (-2, 2, -2))]:
    camera.location = pos
    camera.rotation_euler = (-camera.location).to_track_quat('-Z', 'Y').to_euler()
    scene.render.filepath = str(evidence / filename)
    bpy.ops.render.render(write_still=True)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(evidence / "die.blend"))
(evidence / "geometry_validation.json").write_text(json.dumps({
    "status": "passed", "connected_closed_mesh": True,
    "source_obj_sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
    "repaired_missing_edges": missing_edges, "edge_bevels": edges, "corner_bevels": corners, "recesses": recesses,
    "opposite_faces": [[1, 6], [2, 5], [3, 4]],
    "blender_glb_reimport": "passed", "embedded_image_sizes": sizes,
    "triangles": len(original.loop_triangles), "collision_points": len(points) // 3,
}, indent=2) + "\n")
