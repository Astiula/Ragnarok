"""Build the editable FK rig and its skinned calibration mesh in Blender."""
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

output, wool = map(Path, sys.argv[sys.argv.index("--") + 1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
scene.render.fps = 30
scene.frame_end = 48

armature = bpy.data.armatures.new("HumanoidSkeleton")
rig = bpy.data.objects.new("HumanoidSkeleton", armature)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
rig.show_in_front = True
bpy.ops.object.mode_set(mode="EDIT")

def bone(name, head, tail, parent=None, connected=False, deform=True):
    item = armature.edit_bones.new(name)
    item.head, item.tail = head, tail
    if parent:
        item.parent = armature.edit_bones[parent]
        item.use_connect = connected
    item.use_deform = deform

bone("Root", (0, 0, 0), (0, 0, .18), deform=False)
bone("Hips", (0, 0, .93), (0, 0, 1.08), "Root")
bone("Spine", (0, 0, 1.08), (0, 0, 1.28), "Hips", True)
bone("Chest", (0, 0, 1.28), (0, 0, 1.51), "Spine", True)
bone("Neck", (0, 0, 1.51), (0, 0, 1.62), "Chest", True)
bone("Head", (0, 0, 1.62), (0, 0, 1.85), "Neck", True)

for side, sign in (("L", -1), ("R", 1)):
    def at(x, y, z):
        return (sign * x, y, z)

    bone(f"Clavicle.{side}", at(.04, 0, 1.48), at(.22, 0, 1.47), "Chest")
    bone(f"UpperArm.{side}", at(.22, 0, 1.47), at(.49, -.02, 1.30), f"Clavicle.{side}", True)
    bone(f"Forearm.{side}", at(.49, -.02, 1.30), at(.71, 0, 1.17), f"UpperArm.{side}", True)
    bone(f"Hand.{side}", at(.71, 0, 1.17), at(.80, .01, 1.13), f"Forearm.{side}", True)
    bone(f"Fingers.{side}", at(.80, .01, 1.13), at(.87, .018, 1.10), f"Hand.{side}", True)
    bone(f"Thigh.{side}", at(.105, 0, .97), at(.115, .022, .54), "Hips")
    bone(f"Shin.{side}", at(.115, .022, .54), at(.121, -.014, .11), f"Thigh.{side}", True)
    bone(f"Foot.{side}", at(.121, -.014, .11), at(.121, .115, .055), f"Shin.{side}", True)
    bone(f"Toes.{side}", at(.121, .115, .055), at(.121, .22, .055), f"Foot.{side}", True)
bpy.ops.object.mode_set(mode="OBJECT")

vertices, faces, weights, face_uvs = [], [], [], []

def tube(rings, segments, reference):
    """Sweep elliptical rings with normalized weights and a longitudinal UV seam."""
    start = len(vertices)
    for index, (center, width, depth, influences) in enumerate(rings):
        before = Vector(rings[max(index - 1, 0)][0])
        after = Vector(rings[min(index + 1, len(rings) - 1)][0])
        axis = (after - before).normalized()
        across = axis.cross(Vector(reference)).normalized()
        other = axis.cross(across)
        for i in range(segments):
            theta = math.tau * i / segments
            vertices.append(Vector(center) + across * (math.cos(theta) * width)
                            + other * (math.sin(theta) * depth))
            weights.append(influences)
    for ring in range(len(rings) - 1):
        for i in range(segments):
            j = (i + 1) % segments
            a = start + ring * segments
            b = a + segments
            faces.append((a+i, a+j, b+j, b+i))
            u, next_u = i / segments, (i + 1) / segments
            v, next_v = ring / (len(rings)-1), (ring+1) / (len(rings)-1)
            face_uvs.append(((u, v), (next_u, v), (next_u, next_v), (u, next_v)))
    for ring, order in ((0, reversed(range(segments))), (len(rings)-1, range(segments))):
        indices = list(order)
        faces.append(tuple(start + ring * segments + i for i in indices))
        face_uvs.append([(0.5+.45*math.cos(math.tau*i/segments),
                          0.5+.45*math.sin(math.tau*i/segments)) for i in indices])

def torso(z, width, depth, **influences):
    return ((0, 0, z), width, depth, influences)

tube([
    torso(.84, .12, .083, Hips=1), torso(.93, .185, .113, Hips=1),
    torso(1.02, .178, .108, Hips=.8, Spine=.2),
    torso(1.12, .159, .093, Hips=.35, Spine=.65),
    torso(1.23, .169, .098, Spine=.75, Chest=.25),
    torso(1.34, .207, .115, Spine=.15, Chest=.85),
    torso(1.44, .222, .104, Chest=1),
    torso(1.50, .157, .078, Chest=.9, Neck=.1),
    torso(1.54, .060, .052, Chest=.35, Neck=.65),
    torso(1.60, .058, .053, Neck=.85, Head=.15),
    torso(1.64, .074, .076, Neck=.20, Head=.80),
    torso(1.71, .099, .089, Head=1), torso(1.80, .096, .084, Head=1),
    torso(1.85, .061, .057, Head=1), torso(1.87, .024, .023, Head=1),
], 20, (0, 1, 0))

for side, sign in (("L", -1), ("R", 1)):
    def limb(x, y, z, width, depth, **influences):
        return ((x*sign, y, z), width, depth,
                {name if name in {"Hips", "Chest"} else f"{name}.{side}": value
                 for name, value in influences.items()})

    tube([
        limb(.130, 0, 1.462, .047, .054, Chest=.76, Clavicle=.24),
        limb(.222, 0, 1.47, .091, .093, Clavicle=.44, UpperArm=.56),
        limb(.30, -.01, 1.42, .084, .081, UpperArm=1),
        limb(.41, -.018, 1.35, .065, .065, UpperArm=.88, Forearm=.12),
        limb(.49, -.02, 1.30, .055, .056, UpperArm=.5, Forearm=.5),
        limb(.57, -.015, 1.25, .059, .054, UpperArm=.1, Forearm=.9),
        limb(.65, -.006, 1.20, .045, .044, Forearm=.9, Hand=.1),
        limb(.71, 0, 1.17, .032, .034, Forearm=.47, Hand=.53),
        limb(.766, .008, 1.142, .039, .026, Hand=.9, Fingers=.1),
        limb(.805, .011, 1.126, .038, .023, Hand=.45, Fingers=.55),
        limb(.853, .016, 1.107, .026, .016, Fingers=1),
        limb(.87, .018, 1.10, .016, .011, Fingers=1),
    ], 16, (0, 1, 0))
    tube([
        limb(.092, 0, 1.018, .059, .063, Hips=1),
        limb(.11, .004, .89, .106, .105, Hips=.2, Thigh=.8),
        limb(.114, .014, .72, .084, .087, Thigh=1),
        limb(.115, .020, .60, .066, .068, Thigh=.87, Shin=.13),
        limb(.115, .022, .54, .064, .065, Thigh=.5, Shin=.5),
        limb(.116, .008, .46, .071, .071, Thigh=.1, Shin=.9),
        limb(.118, -.014, .34, .073, .067, Shin=1),
        limb(.120, -.017, .20, .049, .049, Shin=.94, Foot=.06),
        limb(.121, -.014, .11, .052, .051, Shin=.45, Foot=.55),
        limb(.121, .047, .061, .055, .048, Foot=.94, Toes=.06),
        limb(.121, .115, .053, .061, .050, Foot=.5, Toes=.5),
        limb(.121, .188, .052, .055, .046, Toes=1),
        limb(.121, .218, .052, .039, .034, Toes=1),
    ], 16, (1, 0, 0))

mesh = bpy.data.meshes.new("CalibrationMesh")
mesh.from_pydata(vertices, [], faces)
mesh.update()
uvs = mesh.uv_layers.new(name="UVMap")
for polygon, coords in zip(mesh.polygons, face_uvs):
    polygon.use_smooth = polygon.loop_total == 4
    for loop, uv in zip(polygon.loop_indices, coords):
        uvs.data[loop].uv = uv

body = bpy.data.objects.new("CalibrationMesh", mesh)
scene.collection.objects.link(body)
body.parent = rig
groups = {item.name: body.vertex_groups.new(name=item.name) for item in armature.bones if item.use_deform}
for index, influences in enumerate(weights):
    for name, weight in influences.items():
        groups[name].add([index], weight, "REPLACE")
modifier = body.modifiers.new("Humanoid Skin", "ARMATURE")
modifier.object = rig

material = bpy.data.materials.new("Calibration Wool")
material.use_nodes = True
nodes = material.node_tree.nodes
links = material.node_tree.links
shader = nodes.get("Principled BSDF")
shader.inputs["Metallic"].default_value = 0

def texture(filename, color_space):
    node = nodes.new("ShaderNodeTexImage")
    node.image = bpy.data.images.load(str(wool / filename))
    node.image.colorspace_settings.name = color_space
    node.image.pack()
    return node.outputs["Color"]

links.new(texture("basecolor.png", "sRGB"), shader.inputs["Base Color"])
links.new(texture("roughness.png", "Non-Color"), shader.inputs["Roughness"])
normal = nodes.new("ShaderNodeNormalMap")
links.new(texture("normal.png", "Non-Color"), normal.inputs["Color"])
links.new(normal.outputs["Normal"], shader.inputs["Normal"])
mesh.materials.append(material)

# The calibration action exercises joints and returns to the metric rest pose.
excursion = {
    "Hips": (6, 0, 6), "Spine": (7, 0, 0), "Chest": (-8, 0, -6),
    "Neck": (-7, 0, 0), "Head": (0, 12, 0),
    "Clavicle.L": (8, 0, 0), "Clavicle.R": (-9, 0, 0),
    "UpperArm.L": (-36, 0, -24), "UpperArm.R": (-44, 0, 25),
    "Forearm.L": (57, 0, 0), "Forearm.R": (69, 0, 0),
    "Hand.L": (-14, 0, 0), "Hand.R": (-16, 0, 0),
    "Fingers.L": (23, 0, 0), "Fingers.R": (25, 0, 0),
    "Thigh.L": (-36, 0, -4), "Thigh.R": (-24, 0, 5),
    "Shin.L": (57, 0, 0), "Shin.R": (40, 0, 0),
    "Foot.L": (-20, 0, 0), "Foot.R": (-15, 0, 0),
    "Toes.L": (12, 0, 0), "Toes.R": (10, 0, 0),
}
for frame, strength in ((0, 0), (12, .7), (24, 1), (36, .55), (48, 0)):
    for name, rotation in excursion.items():
        pose = rig.pose.bones[name]
        pose.rotation_mode = "XYZ"
        pose.rotation_euler = tuple(math.radians(degrees) * strength for degrees in rotation)
        pose.keyframe_insert("rotation_euler", frame=frame, group=name)
    hips = rig.pose.bones["Hips"]
    hips.location = (0, -.11*strength, 0)
    hips.keyframe_insert("location", frame=frame, group="Hips")
rig.animation_data.action.name = "RigCalibration"
scene.frame_start = 0
scene.frame_set(0)
bpy.ops.wm.save_as_mainfile(filepath=str(output / "humanoid_rig.blend"))
triangles = bmesh.new()
triangles.from_mesh(mesh)
bmesh.ops.triangulate(triangles, faces=list(triangles.faces))
triangles.to_mesh(mesh)
triangles.free()
mesh.update()

bpy.ops.export_scene.gltf(
    filepath=str(output / "humanoid_rig.glb"),
    export_format="GLB",
    export_animations=True,
    export_animation_mode="ACTIONS",
    export_skins=True,
    export_all_influences=False,
    export_tangents=True,
)
