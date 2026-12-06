"""Fit the accepted FK hierarchy to the sealed metric character."""
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

candidate, textures = map(Path, sys.argv[sys.argv.index("--") + 1:])
scene = bpy.context.scene
rig = next(obj for obj in scene.objects if obj.type == "ARMATURE")
for obj in list(scene.objects):
    if obj != rig:
        bpy.data.objects.remove(obj, do_unlink=True)
scene.frame_set(0)
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
bones = rig.data.edit_bones

def fit(name, head, tail):
    bone = bones[name]
    bone.head, bone.tail = head, tail

fit("Hips", (0, 0, .66), (0, 0, .79))
fit("Spine", (0, 0, .79), (0, 0, .96))
fit("Chest", (0, 0, .96), (0, 0, 1.14))
fit("Neck", (0, 0, 1.14), (0, .008, 1.23))
fit("Head", (0, .008, 1.23), (0, .008, 1.46))
for side, sign in (("L", -1), ("R", 1)):
    def at(x, y, z):
        return (sign*x, y, z)
    points = [at(.045, 0, 1.115), at(.225, 0, 1.11), at(.325, 0, .91),
              at(.403, 0, .738), at(.42, .01, .705), at(.437, .02, .668)]
    for index, name in enumerate(("Clavicle", "UpperArm", "Forearm", "Hand", "Fingers")):
        fit(f"{name}.{side}", points[index], points[index + 1])
    points = [at(.105, 0, .646), at(.120, .005, .355), at(.128, .002, .10),
              at(.138, .071, .038), at(.145, .115, .035)]
    for index, name in enumerate(("Thigh", "Shin", "Foot", "Toes")):
        fit(f"{name}.{side}", points[index], points[index + 1])
bpy.ops.object.mode_set(mode="OBJECT")

# Read the sealed OBJ directly to preserve its Z-up basis and exact material indices.
verts, faces, face_materials = [], [], []
description = json.loads((candidate / "materials.json").read_text())["materials"]
names = list(description)
for line in (candidate / "final_painted.obj").open():
    row = line.split()
    if not row:
        continue
    if row[0] == "v":
        x, y, z = map(float, row[1:4])
        verts.append((x*.74, y*.74, (z+1)*.74))
    elif row[0] == "usemtl":
        material_index = names.index(row[1])
    elif row[0] == "f":
        faces.append(tuple(int(index.split("/")[0])-1 for index in row[1:]))
        face_materials.append(material_index)
mesh = bpy.data.meshes.new("DwalinBody")
mesh.from_pydata(verts, [], faces)
mesh.update()
obj = bpy.data.objects.new("DwalinBody", mesh)
scene.collection.objects.link(obj)
for name, data in description.items():
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    bsdf = nodes.get("Principled BSDF")
    bsdf.inputs["Metallic"].default_value = data["Pm"][0]
    bsdf.inputs["Roughness"].default_value = data["Pr"][0]

    def texture(path, space):
        node = nodes.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(str(path), check_existing=True)
        node.image.colorspace_settings.name = space
        node.image.pack()
        return node.outputs["Color"]

    links.new(texture(candidate / "maps" / f"{name}.png", "sRGB"), bsdf.inputs["Base Color"])
    original = textures / data["family"]
    links.new(texture(original / "roughness.png", "Non-Color"), bsdf.inputs["Roughness"])
    normal = nodes.new("ShaderNodeNormalMap")
    normal.inputs["Strength"].default_value = .22 if data["family"] in {"skin", "hair"} else .35
    links.new(texture(original / "normal.png", "Non-Color"), normal.inputs["Color"])
    links.new(normal.outputs["Normal"], bsdf.inputs["Normal"])
    mesh.materials.append(material)

for face, idx in zip(mesh.polygons, face_materials):
    face.material_index = idx
    face.use_smooth = True

bm = bmesh.new()
bm.from_mesh(mesh)
bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=.000018)
bmesh.ops.dissolve_degenerate(bm, edges=list(bm.edges), dist=.000001)
for face in list(bm.faces):
    if face.calc_area() <= 1e-11:
        bm.faces.remove(face)
bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
bm.to_mesh(mesh)
bm.free()
bpy.ops.object.select_all(action="DESELECT")
obj.select_set(True)
bpy.context.view_layer.objects.active = obj
decimate = obj.modifiers.new("Near triangle budget", "DECIMATE")
decimate.ratio = min(1., 38800 / len(mesh.polygons))
decimate.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier=decimate.name)
mesh = obj.data
mesh.validate(verbose=True, clean_customdata=False)
mesh.update()
# Cylindrical projection keeps the prominent front panels and rear hairline continuous.
uv_layer = mesh.uv_layers.new(name="UVMap")
for polygon in mesh.polygons:
    coordinates = []
    cap = abs(polygon.normal.z) > .84
    center_x = polygon.center.x
    center_z = polygon.center.z
    if center_z < .61:
        center_x = math.copysign(.115, center_x)
    elif abs(center_x) > .30 and center_z < 1.12:
        center_x = math.copysign(.34, center_x)
    else:
        center_x = 0.
    for index in polygon.vertices:
        x, y, z = mesh.vertices[index].co
        coordinates.append((x, y, z, math.atan2(x-center_x, y) / math.tau))
    crosses_seam = max(v[3] for v in coordinates) - min(v[3] for v in coordinates) > .5
    for loop, (x, y, z, azimuth) in zip(polygon.loop_indices, coordinates):
        if crosses_seam and azimuth < 0:
            azimuth += 1.
        uv = (x*2, y*2) if cap else (azimuth, z*2)
        uv_layer.uv[loop].vector = uv

obj.parent = rig
skin = obj.modifiers.new("Humanoid Skin", "ARMATURE")
skin.object = rig
groups = {bone.name: obj.vertex_groups.new(name=bone.name)
          for bone in rig.data.bones if bone.use_deform}

def smooth(value, lower, upper):
    t = min(1, max(0, (value-lower)/(upper-lower)))
    return t*t*(3-2*t)

def blend(a, b, amount):
    return {name: a.get(name, 0)*(1-amount) + b.get(name, 0)*amount for name in a.keys() | b.keys()}

def weights(point, material):
    x, y, z = point
    side = "L" if x < 0 else "R"
    x = abs(x)
    def limb(name):
        return {f"{name}.{side}": 1.}
    if z < .69 and x < .33:
        leg = blend(limb("Foot"), limb("Toes"), smooth(y, .045, .12))
        leg = blend(leg, limb("Shin"), smooth(z, .07, .145))
        leg = blend(leg, limb("Thigh"), smooth(z, .30, .41))
        hips = smooth(z, .55, .70)
        if "leather" in material and y > .095 and x < .168 and z > .645:
            hips = 1.
        return blend(leg, {"Hips": 1.}, hips)
    torso = blend({"Hips":1.}, {"Spine":1.}, smooth(z, .71, .90))
    torso = blend(torso, {"Chest":1.}, smooth(z, .87, 1.02))
    torso = blend(torso, {"Neck":1.}, smooth(z, 1.12, 1.20))
    torso = blend(torso, {"Head":1.}, smooth(z, 1.175, 1.255))
    if z > 1.092 and ("auburn" in material or (y > .125 and x < .085 and material == "dull_bronze")):
        torso = {"Head":1.}
    arm = blend(limb("Fingers"), limb("Hand"), smooth(z, .682, .722))
    arm = blend(arm, limb("Forearm"), smooth(z, .707, .774))
    arm = blend(arm, limb("UpperArm"), smooth(z, .865, .964))
    arm = blend(arm, limb("Clavicle"), smooth(z, 1.07, 1.16)*.35)
    # Below the armpit, the inner edge of the sleeve must follow the arm.
    # Restrict the torso/arm blend to the joined shoulder instead of the elbow.
    shoulder = smooth(x, .157, .283)
    detached_arm = smooth(x, .203, .253)
    shoulder = shoulder * smooth(z, .99, 1.083) + detached_arm * (1-smooth(z, .99, 1.083))
    if z < .945 and x > .252:
        shoulder = 1.
    return blend(torso, arm, shoulder)

mesh = obj.data
incident = {}
for polygon in mesh.polygons:
    for index in polygon.vertices:
        incident.setdefault(index, []).append(polygon.material_index)
for vertex in mesh.vertices:
    adjacent = incident.get(vertex.index, [])
    name = names[max(set(adjacent), key=adjacent.count)] if adjacent else ""
    ranked = sorted(weights(vertex.co, name).items(), key=lambda item: (-item[1], item[0]))
    primary = [(bone, weight) for bone, weight in ranked[:4] if weight > .0001]
    total = sum(weight for bone, weight in primary)
    for bone, weight in primary:
        groups[bone].add([vertex.index], weight/total, "REPLACE")

# Retain the accepted stress-test action and author fitted gameplay motions.
animation = rig.animation_data
calibration = animation.action

def keep_clip(action):
    track = animation.nla_tracks.new()
    track.name = action.name
    strip = track.strips.new(action.name, int(action.frame_range[0]), action)
    strip.action_slot = animation.action_slot
    track.mute = True

# Fit the shoulder excursions to the shorter sleeve and smaller armpit clearance.
for frame, strength in ((0, 0), (12, .7), (24, 1), (36, .55), (48, 0)):
    for name, degrees in {
        "Clavicle.L": (2, 0, 0), "Clavicle.R": (-2, 0, 0),
        "UpperArm.L": (13, 0, -11), "UpperArm.R": (26, 0, 12),
        "Forearm.L": (31, 0, 0), "Forearm.R": (44, 0, 0),
    }.items():
        bone = rig.pose.bones[name]
        bone.rotation_euler = tuple(math.radians(v)*strength for v in degrees)
        bone.keyframe_insert("rotation_euler", frame=frame, group=name)
keep_clip(calibration)


def gameplay(name, duration, poses):
    animation.action = bpy.data.actions.new(name)
    moving = set().union(*(pose.keys() for _, pose in poses))
    for frame, pose in poses:
        for bone_name in sorted(moving):
            bone = rig.pose.bones[bone_name]
            bone.rotation_mode = "XYZ"
            bone.rotation_euler = tuple(math.radians(v) for v in pose.get(bone_name, (0, 0, 0)))
            bone.keyframe_insert("rotation_euler", frame=frame, group=bone_name)
    assert animation.action.frame_range[1] == duration
    keep_clip(animation.action)

gameplay("idle", 60, [(0, {}), (30, {"Chest": (2, 0, 0), "Head": (-2, 3, 0)}), (60, {})])
gameplay("walk", 30, [
    (0, {"Thigh.L": (-17, 0, 0), "Thigh.R": (17, 0, 0), "Shin.R": (14, 0, 0),
         "UpperArm.L": (12, 0, 0), "UpperArm.R": (-12, 0, 0)}),
    (15, {"Thigh.L": (17, 0, 0), "Thigh.R": (-17, 0, 0), "Shin.L": (14, 0, 0),
          "UpperArm.L": (-12, 0, 0), "UpperArm.R": (12, 0, 0)}),
    (30, {"Thigh.L": (-17, 0, 0), "Thigh.R": (17, 0, 0), "Shin.R": (14, 0, 0),
          "UpperArm.L": (12, 0, 0), "UpperArm.R": (-12, 0, 0)}),
])
gameplay("attack", 27, [
    (0, {}), (9, {"UpperArm.R": (-20, 0, 13), "Forearm.R": (33, 0, 0), "Chest": (-7, 0, -9)}),
    (15, {"UpperArm.R": (43, 0, 11), "Forearm.R": (15, 0, 0), "Chest": (10, 0, 8)}), (27, {}),
])
animation.action = calibration
for bone in rig.pose.bones:
    bone.rotation_euler = (0, 0, 0)

scene.frame_set(0)
scene.tool_settings.use_keyframe_insert_auto = False
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(candidate / "dwalin.blend"))
bpy.ops.export_scene.gltf(filepath=str(candidate / "dwalin.glb"), export_format="GLB",
                          export_animations=True, export_tangents=True,
                          export_all_influences=False, export_animation_mode="ACTIONS")
print(f"DWALIN_BUILD vertices={len(mesh.vertices)} triangles={len(mesh.polygons)} bones={len(rig.data.bones)}")
