"""Refit the neck of the published Dwalin blend and rebuild its distance meshes."""
import math
import runpy
import sys
from pathlib import Path

import bpy

candidate = Path(sys.argv[sys.argv.index("--") + 1])
source = Path(bpy.data.filepath).parent
body = bpy.data.objects["DwalinBody"]
rig = body.parent
head_drop = .0065


def smooth(value, lower, upper):
    t = min(1., max(0., (value - lower) / (upper - lower)))
    return t * t * (3. - 2. * t)


materials = [set() for vertex in body.data.vertices]
for polygon in body.data.polygons:
    name = body.data.materials[polygon.material_index].name
    for index in polygon.vertices:
        materials[index].add(name)

source_coordinates = [vertex.co.copy() for vertex in body.data.vertices]
max_displacement = 0.
changed_vertices = 0
for vertex, names in zip(body.data.vertices, materials):
    original = vertex.co.copy()
    x, y, z = original
    head_accessory = any("auburn" in name for name in names) or (
        "dull_bronze" in names and y > .125 and abs(x) < .085 and z > 1.092
    )
    if head_accessory:
        vertex.co.z -= head_drop
    elif "warm_tan_skin" in names and z >= 1.15:
        rise = smooth(z, 1.178, 1.242)
        vertex.co.z -= head_drop * rise
        # Widen the buried root and hollow the throat under the jaw.
        base = 1. - smooth(z, 1.182, 1.211)
        throat = smooth(z, 1.181, 1.210) * (1. - smooth(z, 1.216, 1.245))
        rear = 1. - smooth(y, -.038, .006)
        vertex.co.x *= 1. + .105 * base - .060 * throat
        vertex.co.y *= 1. + .070 * base
        vertex.co.y -= .008 * throat * smooth(y, .005, .050)

        # The old peg ends at a horizontal shelf: slope it into the
        # underside of the skull and compress the shelf in depth.
        outer = smooth(z, 1.204, 1.230) * (1. - smooth(z, 1.231, 1.249))
        inner = smooth(z, 1.229, 1.236) * (1. - smooth(z, 1.247, 1.272))
        shelf = smooth(y, -.051, -.024)
        vertex.co.y += rear * .016 * outer * (1. - shelf)
        vertex.co.y -= (1. - smooth(y, -.024, .012)) * .016 * inner * shelf
        vertex.co.z += .009 * inner * (shelf - .5) * (1. - smooth(y, -.024, .012))
        vertex.co.x *= 1. - .12 * outer * (1. - smooth(y, .0, .058))
    elif z >= 1.242:
        vertex.co.z -= head_drop
    elif "slate_wool" in names:
        # Collar, clavicle and trapezius rise into the skin without moving sleeves.
        collar = smooth(z, 1.13, 1.194) * (1. - smooth(abs(x), .078, .198))
        vertex.co.x *= 1. + .065 * collar
        vertex.co.y *= 1. + .044 * collar
        vertex.co.z += .004 * collar

    displacement = (vertex.co - original).length
    max_displacement = max(max_displacement, displacement)
    changed_vertices += displacement > 0.

uv = body.data.uv_layers.active
uv_faces = 0
for polygon in body.data.polygons:
    if body.data.materials[polygon.material_index].name != "warm_tan_skin":
        continue
    points = [source_coordinates[index] for index in polygon.vertices]
    if min(z for x, y, z in points) < 1.196 or max(z for x, y, z in points) > 1.249:
        continue
    angles = [math.atan2(x, y) / math.tau for x, y, z in points]
    wraps = max(angles) - min(angles) > .5
    for loop, angle, point in zip(polygon.loop_indices, angles, points):
        uv.uv[loop].vector = (angle + int(wraps and angle < 0.), point.z * 2.)
    uv_faces += 1
print(f"NECK_UV continuous_projection_faces={uv_faces}")

assert not body.data.validate(clean_customdata=False)
body.data.update()
assert all(face.area > 1e-12 and math.isfinite(face.area) for face in body.data.polygons)

bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
neck = rig.data.edit_bones["Neck"]
head = rig.data.edit_bones["Head"]
head_end = head.tail.copy()
neck.tail.z -= head_drop
head.head = neck.tail
head.tail = head_end
head.tail.z -= head_drop
bpy.ops.object.mode_set(mode="OBJECT")

for tier in range(1, 5):
    lod = bpy.data.objects[f"DwalinLOD{tier}"]
    mesh = lod.data
    bpy.data.objects.remove(lod, do_unlink=True)
    bpy.data.meshes.remove(mesh)

print(f"ANATOMY vertices={changed_vertices} max_displacement_m={max_displacement:.6f} head_drop_m={head_drop}")
runpy.run_path(str(source / "build_lods.py"), run_name="__main__")
