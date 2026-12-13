"""Reshape the published Einheriar mesh and refit its cervical pivot."""
from pathlib import Path
import math
import runpy
import sys

import bpy
from mathutils import Vector

destination, lod_builder = map(Path, sys.argv[sys.argv.index("--") + 1:])
body = bpy.data.objects["EinheriarBody"]
rig = body.parent


def smooth(lower, upper, value):
    t = min(1.0, max(0.0, (value - lower) / (upper - lower)))
    return t * t * (3 - 2 * t)


def window(value, a, b, c, d):
    return smooth(a, b, value) * (1 - smooth(c, d, value))


def reshape(point):
    x, y, z = point
    # Work in anatomical coordinates with the face toward negative y.
    y = -y
    central = 1 - smooth(.105, .170, abs(x))
    cervical = 1 - smooth(.070, .110, abs(y))
    base = window(z, 1.439, 1.483, 1.495, 1.539)
    throat = window(z, 1.489, 1.520, 1.545, 1.573)
    nape = window(z, 1.516, 1.551, 1.572, 1.602)
    under_beard = smooth(-.090, -.056, y)
    base_lift = .006 * base * central * cervical * under_beard
    cranial = max(smooth(1.484, 1.552, z),
                  (1 - smooth(-.079, -.059, y)) * smooth(1.494, 1.516, z))
    x += x * (.125 * base - .052 * throat) * central * cervical * under_beard
    y += (.005 * throat * (1 - smooth(-.058, -.014, y))
          + .005 * nape * smooth(.012, .053, y)
          + .004 * base * smooth(.015, .062, y)) * central * cervical
    z += base_lift - .005 * cranial
    return Vector((x, -y, z))


vertices = [vertex.co.copy() for vertex in body.data.vertices]
faces = [tuple(face.vertices) for face in body.data.polygons]
for vertex, original in zip(body.data.vertices, vertices):
    vertex.co = reshape(original)

# Relax the connected lateral junction that reads as a horizontal rim.
neighbor = [[] for _ in vertices]
for edge in body.data.edges:
    a, b = edge.vertices
    neighbor[a].append(b)
    neighbor[b].append(a)
skin = {index for face in body.data.polygons if face.material_index == 4 for index in face.vertices}
for _ in range(5):
    previous = [vertex.co.copy() for vertex in body.data.vertices]
    for index in skin:
        x, y, z = vertices[index]
        amount = .50 * window(z, 1.524, 1.545, 1.555, 1.576)
        amount *= 1 - smooth(.038, .074, y)
        if amount and neighbor[index]:
            center = sum((previous[n] for n in neighbor[index]), Vector()) / len(neighbor[index])
            body.data.vertices[index].co = previous[index].lerp(center, amount)
# Join the neck's cap and cylindrical UV islands across the visible crease.
uv = body.data.uv_layers.active
for face in body.data.polygons:
    if face.material_index != 4 or not 1.480 <= sum(vertices[i].z for i in face.vertices) / len(face.vertices) <= 1.610:
        continue
    azimuths = [math.atan2(vertices[i].x, vertices[i].y) / math.tau for i in face.vertices]
    wraps = max(azimuths) - min(azimuths) > .5
    for loop, index, angle in zip(face.loop_indices, face.vertices, azimuths):
        if wraps and angle < 0:
            angle += 1
        z = vertices[index].z
        lift = window(z, 1.484, 1.511, 1.565, 1.605)
        uv.uv[loop].vector = (angle, 2 * (z + lift * (body.data.vertices[index].co.z - z)))
body.data.update()
assert [tuple(face.vertices) for face in body.data.polygons] == faces
assert all(math.isfinite(value) for vertex in body.data.vertices for value in vertex.co)
assert all(face.area > 1e-12 for face in body.data.polygons)

bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
neck, head = (rig.data.edit_bones[name] for name in ("Neck", "Head"))
head_base = Vector((0, -.002, head.head.z - .005))
neck.tail = head_base
head.tail += head_base - head.head
head.head = head_base
bpy.ops.object.mode_set(mode="OBJECT")

for tier in range(1, 5):
    bpy.data.objects.remove(bpy.data.objects[f"EinheriarLOD{tier}"], do_unlink=True)

print(f"ANATOMY vertices={len(vertices)} max_delta_m={max((vertex.co-original).length for vertex, original in zip(body.data.vertices,vertices)):.6f}")
print("ANATOMY landmark original_m corrected_m")
for name, point in {
    "neck_base_lateral": (.069, -.007, 1.483),
    "throat_reference": (0, .048, 1.520),
    "nape_reference": (0, -.052, 1.551),
    "shoulder_reference": (.191, 0, 1.445),
    "jaw_reference": (0, .075, 1.551),
    "skull_top": (0, .008, max(p.z for p in vertices)),
}.items():
    print(name, point, tuple(round(v, 6) for v in reshape(point)))

runpy.run_path(str(lod_builder), run_name="__main__")
