extends SceneTree

const Registry = preload("res://scripts/asset_registry.gd")
const PARENTS := {
    "Root": "", "Hips": "Root", "Spine": "Hips", "Chest": "Spine",
    "Neck": "Chest", "Head": "Neck",
}
var failures := 0

func _initialize() -> void:
    call_deferred("_verify")

func check(condition: bool, description: String) -> void:
    if not condition:
        failures += 1
        push_error(description)

func _verify() -> void:
    var scene := Registry.humanoid_rig("missing_test_pack")
    check(scene != null, "Default rig fallback failed")
    check(Registry.humanoid_rig("../invalid") == null, "Invalid pack accepted")
    if scene == null:
        quit(1)
        return
    var rig := scene.instantiate()
    root.add_child(rig)
    var skeleton: Skeleton3D = rig.skeleton
    var mesh: MeshInstance3D = rig.calibration_mesh
    var player: AnimationPlayer = rig.animation_player
    check(skeleton.get_bone_count() == 24, "Unexpected bone count")
    for bone_name: String in PARENTS:
        check_parent(skeleton, bone_name, PARENTS[bone_name])
    for side in [".L", ".R"]:
        for pair in [
            ["Clavicle", ""], ["UpperArm", "Clavicle"], ["Forearm", "UpperArm"],
            ["Hand", "Forearm"], ["Fingers", "Hand"], ["Thigh", ""],
            ["Shin", "Thigh"], ["Foot", "Shin"], ["Toes", "Foot"],
        ]:
            var parent_name: String = pair[1] + side
            if pair[1].is_empty():
                parent_name = "Chest" if pair[0] == "Clavicle" else "Hips"
            check_parent(skeleton, pair[0] + side, parent_name)
    for i in skeleton.get_bone_count():
        var rest := skeleton.get_bone_rest(i)
        check(rest.is_finite() and is_equal_approx(rest.basis.determinant(), 1.0), "Nonrigid rest transform")
    var hips := skeleton.find_bone("Hips")
    check(skeleton.get_bone_global_rest(hips).origin.distance_to(Vector3(0, 0.93, 0)) < 0.001, "Metric hips rest")
    var hand := skeleton.find_bone("Hand.R")
    check(skeleton.get_bone_global_rest(hand).origin.distance_to(Vector3(0.71, 1.17, 0)) < 0.001, "Hand rest or handedness")
    check(not mesh.visible, "Calibration mesh should default to hidden")
    check(mesh.skin != null and mesh.get_node(mesh.skeleton) == skeleton, "Mesh not bound to rig")
    var arrays := mesh.mesh.surface_get_arrays(0)
    var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
    var surface_data: Dictionary = mesh.mesh.get("_surfaces")[0]
    var lod_data: Array = surface_data.get("lods", [])
    var index_stride := (surface_data.index_data as PackedByteArray).size() / indices.size()
    var lod_triangles: Array[int] = []
    var previous := indices.size() / 3
    for i in range(1, lod_data.size(), 2):
        var count := (lod_data[i] as PackedByteArray).size() / (index_stride * 3)
        check(count > 0 and count < previous, "Invalid generated LOD")
        lod_triangles.append(count)
        previous = count
    check(not lod_triangles.is_empty() and lod_triangles[0] <= 1500, "Missing strategic LOD")
    print("RIG_LODS triangles=", lod_triangles)
    var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
    var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
    check(indices.size() / 3 <= 6000 and indices.size() > 0, "Calibration mesh triangle budget")
    check(not arrays[Mesh.ARRAY_TEX_UV].is_empty() and not arrays[Mesh.ARRAY_TANGENT].is_empty(), "Missing UVs or tangents")
    check(weights.size() == joints.size() and weights.size() > 0, "Missing skin weights")
    var blended := 0
    for v in range(0, weights.size(), 4):
        var total := 0.0
        var influence_count := 0
        for offset in 4:
            var weight := weights[v + offset]
            total += weight
            if weight > 0.0:
                influence_count += 1
                check(joints[v + offset] >= 0 and joints[v + offset] < mesh.skin.get_bind_count(), "Invalid skin bind")
        check(absf(total - 1.0) < 0.002, "Unnormalized weights")
        if influence_count > 1:
            blended += 1
    check(blended > 0, "No blended joint weights")
    var material := mesh.mesh.surface_get_material(0) as StandardMaterial3D
    for texture in [material.albedo_texture, material.roughness_texture, material.normal_texture]:
        check(texture != null and texture.get_size() == Vector2(1024, 1024), "Missing or resized wool map")
    var socket := rig.attachment(&"RightHandSocket") as BoneAttachment3D
    for socket_name: StringName in rig.SOCKET_BONES:
        var attachment := rig.attachment(socket_name) as BoneAttachment3D
        check(attachment != null and attachment.get_bone_name() == rig.SOCKET_BONES[socket_name], "Missing mapped socket")
    check(rig.attachment(&"unknown") == null, "Unknown socket should return null")
    var payload := Marker3D.new()
    socket.add_child(payload)
    payload.position.y = 0.07
    var clips := player.get_animation_list()
    if clips.has("RESET"):
        clips.remove_at(clips.find("RESET"))
    check(clips.size() == 1 and clips.has("RigCalibration"), "Expected the named calibration action")
    if clips.is_empty():
        quit(1)
        return
    var clip := clips[0]
    var length := player.get_animation(clip).length
    check(absf(length - 1.6) < 0.06, "Unexpected calibration duration")
    player.play(clip)
    player.pause()
    player.seek(0.0, true)
    skeleton.force_update_all_bone_transforms()
    await process_frame
    var rest := payload.global_position
    var elbow := skeleton.find_bone("Forearm.R")
    var elbow_rest := skeleton.get_bone_pose_rotation(elbow)
    player.seek(length / 2.0, true)
    skeleton.force_update_all_bone_transforms()
    await process_frame
    check(elbow_rest.angle_to(skeleton.get_bone_pose_rotation(elbow)) > 0.8, "Elbow did not animate")
    check(rest.distance_to(payload.global_position) > 0.12, "Attached payload did not follow animated hand")
    check(socket.global_transform.is_equal_approx(skeleton.global_transform * skeleton.get_bone_global_pose(hand)), "Socket does not match animated joint")
    player.seek(length, true)
    skeleton.force_update_all_bone_transforms()
    await process_frame
    check(rest.distance_to(payload.global_position) < 0.01, "Clip failed to return to rest")
    print("RIG_RUNTIME bones=%d triangles=%d blended_vertices=%d clip=%s errors=%d" % [
        skeleton.get_bone_count(), indices.size() / 3, blended, clip, failures,
    ])
    if not OS.get_cmdline_user_args().is_empty() and failures == 0:
        await render_views(rig, mesh, player, clip, length)
    quit(int(failures > 0))

func check_parent(skeleton: Skeleton3D, name: String, expected: String) -> void:
    var index := skeleton.find_bone(name)
    check(index >= 0, "Missing bone " + name)
    if index < 0:
        return
    var parent := skeleton.get_bone_parent(index)
    check((skeleton.get_bone_name(parent) if parent >= 0 else "") == expected, "Unexpected parent of " + name)

func render_views(rig: Node3D, mesh: MeshInstance3D, player: AnimationPlayer, clip: String, length: float) -> void:
    mesh.show()
    var viewport := SubViewport.new()
    viewport.size = Vector2i(1280, 720)
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    viewport.own_world_3d = true
    root.add_child(viewport)
    rig.reparent(viewport)
    var world := WorldEnvironment.new()
    world.environment = Environment.new()
    world.environment.background_mode = Environment.BG_COLOR
    world.environment.background_color = Color("#28313d")
    world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    world.environment.ambient_light_color = Color("#f2f4ff")
    world.environment.ambient_light_energy = 0.72
    viewport.add_child(world)
    var light := DirectionalLight3D.new()
    viewport.add_child(light)
    light.rotation_degrees = Vector3(-35, -25, 0)
    light.light_energy = 1.5
    var camera := Camera3D.new()
    viewport.add_child(camera)
    camera.current = true
    camera.fov = 34.0
    player.play(clip)
    player.pause()
    var views := {
        "rest_front": [Vector3(0, 1.0, -3.55), Vector3(0, 0.94, 0), 0.0],
        "rest_side": [Vector3(3.55, 1.0, 0), Vector3(0, 0.94, 0), 0.0],
        "flex_front": [Vector3(0, 1.0, -3.55), Vector3(0, 0.94, 0), length / 2],
        "flex_side": [Vector3(3.55, 1.0, 0), Vector3(0, 0.94, 0), length / 2],
        "flex_close": [Vector3(0.9, 1.67, -1.7), Vector3(0, 1.25, 0), length / 2],
        "flex_strategic": [Vector3(4.0, 5.2, -5.0), Vector3(0, 0.86, 0), length / 2],
    }
    for name: String in views:
        var view: Array = views[name]
        camera.look_at_from_position(view[0], view[1])
        player.seek(view[2], true)
        await process_frame
        await RenderingServer.frame_post_draw
        var capture := viewport.get_texture().get_image()
        check(capture.get_size() == viewport.size, "Capture dimensions mismatch")
        check(capture.save_png(OS.get_cmdline_user_args()[0].path_join(name + ".png")) == OK, "Capture failed")
        print("RIG_RENDER %s %dx%d" % [name, capture.get_width(), capture.get_height()])
