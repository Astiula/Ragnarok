"""Build a closed, skinned silhouette proxy from the verified distance mesh."""
import itertools

import bmesh
import bpy
from mathutils import Vector

DIRECTIONS = [Vector(v).normalized() for v in itertools.product((-1, 0, 1), repeat=3)
              if sum(value != 0 for value in v) in (1, 3)]


def silhouette(lod, source):
    src = source.data
    names = {material.name: index for index, material in enumerate(src.materials)}
    points = {}
    for polygon in src.polygons:
        material = src.materials[polygon.material_index].name
        for loop_index in polygon.loop_indices:
            vertex = src.vertices[src.loops[loop_index].vertex_index]
            points.setdefault(material, {})[vertex.index] = (
                vertex, src.uv_layers.active.data[loop_index].uv.copy(),
            )

    verts, faces, materials, uvs, weights = [], [], [], [], []

    def part(material, limit):
        samples = [item for item in points[material].values() if limit(*item[0].co)]
        assert len(samples) >= 4, material
        extrema = {}
        for direction in DIRECTIONS:
            vertex, uv = max(samples, key=lambda item: direction.dot(item[0].co))
            extrema[vertex.index] = (vertex, uv)
        bm = bmesh.new()
        original = {}
        for vertex, uv in extrema.values():
            original[bm.verts.new(vertex.co)] = (vertex, uv)
        bmesh.ops.convex_hull(bm, input=list(bm.verts))
        bmesh.ops.triangulate(bm, faces=list(bm.faces))
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        indices = {}
        for face in bm.faces:
            face_indices = []
            for vert in face.verts:
                vertex, uv = original[vert]
                if vert not in indices:
                    indices[vert] = len(verts)
                    verts.append(vertex.co.copy())
                    uvs.append(uv)
                    weights.append([(g.group, g.weight) for g in vertex.groups])
                face_indices.append(indices[vert])
            faces.append(face_indices)
            materials.append(names[material])
        bm.free()

    wool = "Blue_gray_woven_wool"
    trousers = "Charcoal_undyed_wool"
    part(wool, lambda x, y, z: abs(x) < .24 and 1.015 < z < 1.55)
    part(wool, lambda x, y, z: abs(x) < .25 and z < 1.045)
    part("Dark_brown_belt_leather", lambda x, y, z: .98 < z < 1.075)
    part("Weathered_warm_skin", lambda x, y, z: z > 1.49)
    part("Ash_brown_coarse_hair", lambda x, y, z: z > 1.62)
    for sign in (-1, 1):
        part(trousers, lambda x, y, z: sign*x > .01 and z < 1.04)
        part("Walnut_boot_leather", lambda x, y, z: sign*x > 0)
        part(wool, lambda x, y, z: sign*x > .19 and 1.06 < z < 1.49)
        part("Oiled_bracer_leather", lambda x, y, z: sign*x > .20)
        part("Weathered_warm_skin", lambda x, y, z: sign*x > .31 and z < 1.06)

    mesh = bpy.data.meshes.new("EinheriarFarSilhouette")
    mesh.from_pydata(verts, [], faces)
    for material in src.materials:
        mesh.materials.append(material)
    uv_layer = mesh.uv_layers.new(name="UVMap")
    for polygon, material in zip(mesh.polygons, materials):
        polygon.material_index = material
        polygon.use_smooth = True
        for loop in polygon.loop_indices:
            uv_layer.data[loop].uv = uvs[mesh.loops[loop].vertex_index]
    mesh.validate(clean_customdata=False)
    mesh.update()
    lod.data = mesh
    for group in source.vertex_groups:
        lod.vertex_groups.new(name=group.name)
    for index, group_weights in enumerate(weights):
        for group, weight in group_weights:
            lod.vertex_groups[group].add([index], weight, "REPLACE")
