"""Keep accepted bark and trunk meshes and rebuild crown as connected sprays."""
import math
import random
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

directory = Path(__file__).resolve().parent
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(directory / "accepted.glb"))

foliage = bpy.data.materials.new("Spruce needle sprays")
foliage.use_nodes = True
nodes = foliage.node_tree.nodes
links = foliage.node_tree.links
shader = nodes.get("Principled BSDF")
shader.inputs["Roughness"].default_value = 0.83
shader.inputs["Specular IOR Level"].default_value = 0.22
atlas = nodes.new("ShaderNodeTexImage")
atlas.image = bpy.data.images.load(str(directory / "maps/needles.png"))
atlas.extension = "EXTEND"
cutout = nodes.new("ShaderNodeMath")
cutout.operation = "GREATER_THAN"
cutout.inputs[1].default_value = 0.32
links.new(atlas.outputs["Alpha"], cutout.inputs[0])
links.new(cutout.outputs[0], shader.inputs["Alpha"])
links.new(atlas.outputs["Color"], shader.inputs["Base Color"])


class Geometry:
    def __init__(self):
        self.vertices = []
        self.faces = []
        self.uvs = []
        self.materials = []

    def face(self, indices, uvs, material):
        self.faces.append(indices)
        self.uvs.append(uvs)
        self.materials.append(material)

    def branch(self, points, radii, sides):
        base = len(self.vertices)
        axis = (points[-1] - points[0]).normalized()
        side = axis.cross(Vector((0, 0, 1))).normalized()
        normal = axis.cross(side)
        for point, radius in zip(points, radii):
            for i in range(sides):
                angle = math.tau * i / sides
                self.vertices.append(point + radius * (math.cos(angle)*side + math.sin(angle)*normal))
        distances = [0.0]
        for a, b in zip(points, points[1:]):
            distances.append(distances[-1] + (b-a).length / 0.9)
        for ring in range(len(points) - 1):
            for i in range(sides):
                j = (i + 1) % sides
                a = base + ring * sides
                self.face((a+i, a+j, a+sides+j, a+sides+i),
                          ((i/sides, distances[ring]), ((i+1)/sides, distances[ring]),
                           ((i+1)/sides, distances[ring+1]), (i/sides, distances[ring+1])), 0)

    def distant_branch(self, root, tip, radius):
        axis = (tip - root).normalized()
        side = axis.cross(Vector((0, 0, 1))).normalized()
        up = axis.cross(side)
        start = len(self.vertices)
        for i in range(3):
            angle = i * math.tau / 3
            self.vertices.append(root + radius * (math.cos(angle)*side + math.sin(angle)*up))
        self.vertices.append(tip)
        height = (tip - root).length / 0.9
        for i in range(3):
            self.face((start+i, start+(i+1)%3, start+3),
                      ((i/3, 0), ((i+1)/3, 0), ((i+0.5)/3, height)), 0)

    def spray(self, start, end, width, cross, tile):
        axis = (end - start).normalized()
        side = axis.cross(Vector((0, 0, 1))).normalized()
        up = side.cross(axis)
        side = (math.cos(cross) * side + math.sin(cross) * up) * width
        i = len(self.vertices)
        self.vertices.extend((start-side*0.36, end-side, end+side, start+side*0.36))
        u = (tile % 2) * 0.5
        v = (1 - tile // 2) * 0.5
        pad = 2 / 2048
        self.face((i, i+1, i+2, i+3), ((u+pad, v+pad), (u+0.5-pad, v+pad),
                  (u+0.5-pad, v+0.5-pad), (u+pad, v+0.5-pad)), 1)

    def mesh(self, name, bark, uv_name):
        mesh = bpy.data.meshes.new(name + " boughs")
        mesh.from_pydata(self.vertices, [], self.faces)
        mesh.materials.append(bark)
        mesh.materials.append(foliage)
        uv = mesh.uv_layers.new(name=uv_name)
        for polygon, coords, material in zip(mesh.polygons, self.uvs, self.materials):
            polygon.material_index = material
            polygon.use_smooth = material == 0
            for index, value in zip(polygon.loop_indices, coords):
                uv.uv[index].vector = value
        obj = bpy.data.objects.new(name + " boughs", mesh)
        bpy.context.collection.objects.link(obj)
        return obj


def crown(tier):
    mesh = Geometry()
    for layer, (height, length, branches) in enumerate((
        (0.96, 0.80, 6), (1.22, 0.76, 6), (1.48, 0.68, 6),
        (1.82, 0.60, 6), (2.14, 0.52, 5), (2.45, 0.43, 5),
        (2.74, 0.34, 5), (2.99, 0.25, 4), (3.22, 0.16, 4),
        (3.40, 0.10, 3),
    )):
        for branch in range(branches):
            rng = random.Random(9671 + 101 * layer + branch)
            z = height + rng.uniform(-0.17, 0.17) * (0.50 + length / 1.6)
            reach = length * rng.uniform(0.72, 1.05)
            angle = layer * 1.82 + branch * math.tau / branches + rng.uniform(-0.36, 0.36)
            direction = Vector((math.cos(angle), math.sin(angle), 0))
            sideways = Vector((-direction.y, direction.x, 0))
            root = Vector((0, 0, z))
            elbow = root + reach * direction * 0.56 - Vector((0, 0, reach * 0.16))
            tip = root + reach * (direction + Vector((0, 0, rng.uniform(-0.25, 0.20))))
            if tier == 2:
                mesh.distant_branch(root, tip, reach*0.035)
                mesh.spray(root.lerp(tip, 0.25), tip + reach*0.10*direction,
                           reach*0.26, 0.27, rng.randrange(4))
                for sign, fraction in ((-1, 0.38), (1, 0.56)):
                    origin = root.lerp(tip, fraction)
                    end = origin + reach * (direction*0.46 + sideways*sign*0.31 + Vector((0, 0, 0.09)))
                    mesh.spray(origin, end, reach*0.26, sign*0.81, rng.randrange(4))
                continue
            mesh.branch((root, elbow, tip), (reach*0.043, reach*0.021, reach*0.005), 7 if tier == 0 else 4)
            for fraction in (0.19, 0.37, 0.57, 0.79):
                origin = root.lerp(elbow, fraction / 0.56) if fraction < 0.56 else elbow.lerp(tip, (fraction-0.56)/0.44)
                for sign in (-1, 1):
                    twig = origin + reach * (direction * 0.31 +
                                              sideways * sign * (0.40 - fraction*0.24) +
                                              Vector((0, 0, rng.uniform(-0.02, 0.30))))
                    tile = rng.randrange(4)
                    if tier == 0:
                        mesh.branch((origin, twig), (reach*0.012, reach*0.003), 4)
                    mesh.spray(origin, twig, reach*0.22, rng.uniform(-0.86, 0.86), tile)
                    if tier == 0 and sign == 1:
                        mesh.spray(origin, twig, reach*0.16, rng.choice((-1, 1))*1.18, tile)
            mesh.spray(root.lerp(elbow, 0.48), tip + reach * 0.09 * direction, reach*0.21, 0.27, rng.randrange(4))
            mesh.spray(root.lerp(elbow, 0.35), tip, reach*0.20, -1.30, rng.randrange(4))
    leader_base = Vector((0, 0, 3.18))
    leader_tip = Vector((0.022, -0.015, 3.6))
    mesh.branch((leader_base, leader_tip), (0.017, 0.0007), 5)
    for index in range(5):
        start = leader_base.lerp(leader_tip, index * 0.15)
        angle = index * 2.4
        end = start + Vector((0.082 * math.cos(angle), 0.082 * math.sin(angle), 0.13))
        mesh.spray(start, end, 0.044, 0.4, index % 4)
    return mesh


def triangles(obj):
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)


limits = {"TreeNear": 24000, "TreeMid": 6000, "TreeFar": 600}
counts = {}
for tier, (name, budget) in enumerate(limits.items()):
    trunk = bpy.data.objects[name]
    bark_index = next(i for i, material in enumerate(trunk.data.materials) if material.name.startswith("Spruce bark"))
    bark = trunk.data.materials[bark_index]
    edit = bmesh.new()
    edit.from_mesh(trunk.data)
    bmesh.ops.delete(edit, geom=[f for f in edit.faces if f.material_index != bark_index], context="FACES")
    edit.to_mesh(trunk.data)
    edit.free()
    new_boughs = crown(tier).mesh(name, bark, trunk.data.uv_layers.active.name)
    bpy.ops.object.select_all(action="DESELECT")
    trunk.select_set(True)
    new_boughs.select_set(True)
    bpy.context.view_layer.objects.active = trunk
    bpy.ops.object.join()
    bpy.ops.object.material_slot_remove_unused()
    counts[name] = triangles(trunk)
    assert 0 < counts[name] <= budget, (name, counts)
    assert all(face.area > 1e-12 for face in trunk.data.polygons)
print("CANDIDATE_COUNTS", counts, flush=True)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(directory / "spruce_detail.blend"))
glb = directory / "trees.glb"
assert bpy.ops.export_scene.gltf(filepath=str(glb), export_format="GLB",
                                 export_tangents=True) == {"FINISHED"}
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
assert bpy.ops.import_scene.gltf(filepath=str(glb)) == {"FINISHED"}
assert set(limits) == {obj.name for obj in bpy.context.scene.objects}
for obj in bpy.context.scene.objects:
    points = [obj.matrix_world @ vertex.co for vertex in obj.data.vertices]
    assert all(math.isfinite(value) for point in points for value in point)
    size = [max(p[i] for p in points) - min(p[i] for p in points) for i in range(3)]
    print("BOUNDS", obj.name, min(p.z for p in points), size, flush=True)
    assert abs(min(p.z for p in points)) < 0.001 and 3.59 <= size[2] <= 3.61
    assert 1.5 <= max(size[:2]) <= 1.95, (obj.name, size)
    assert triangles(obj) == counts[obj.name] and len(obj.data.uv_layers) == 1
    assert len(obj.data.materials) == 2
    for polygon in obj.data.polygons:
        if obj.data.materials[polygon.material_index].name.startswith("Spruce needle"):
            uv = obj.data.uv_layers.active.uv
            a, b, c = (uv[index].vector for index in list(polygon.loop_indices)[:3])
            assert abs((b - a).cross(c - a)) > 0.001, "Collapsed foliage UV"
    print("REIMPORT", obj.name, size, counts[obj.name])
