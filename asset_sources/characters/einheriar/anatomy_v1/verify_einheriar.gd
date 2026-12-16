extends SceneTree

const Factory = preload("res://scripts/character_factory.gd")
const Registry = preload("res://scripts/asset_registry.gd")
const FX = preload("res://scripts/cinematic_fx.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_verify")

func check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)

func _verify() -> void:
    if OS.get_cmdline_user_args() == PackedStringArray(["--fallback"]):
        var old := Factory.make_character("Wojownicy", 1)
        check(old.get_node_or_null("SelectionArea") != null and old.scene_file_path.is_empty(), "Missing asset fallback")
        old.free()
        print("EINHERIAR_FALLBACK errors=", failures)
        quit(int(failures > 0))
        return
    var scene := Registry.model("missing_test_pack", "einheriar")
    check(scene != null, "Default asset pack fallback")
    if scene == null:
        quit(1)
        return
    var canonical := Factory.make_character("Einheriar", 0)
    var warrior := Factory.make_character("Wojownicy", 1)
    check(canonical.scene_file_path == scene.resource_path and warrior.scene_file_path == scene.resource_path, "Registry aliases")
    canonical.free()
    root.add_child(warrior)
    var skeleton: Skeleton3D = warrior.skeleton
    var player := warrior.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
    var mesh_node := warrior.find_child("EinheriarBody", true, false) as MeshInstance3D
    var mesh := mesh_node.mesh as ArrayMesh
    check(skeleton.get_bone_count() == 24 and mesh_node.get_node(mesh_node.skeleton) == skeleton, "Fitted skin")
    var reference_scene := Registry.humanoid_rig("default")
    var reference := reference_scene.instantiate()
    root.add_child(reference)
    for i in skeleton.get_bone_count():
        var name := skeleton.get_bone_name(i)
        var ref_index: int = reference.skeleton.find_bone(name)
        check(ref_index >= 0, "Rig name " + name)
        var p := skeleton.get_bone_parent(i)
        var ref_parent: int = reference.skeleton.get_bone_parent(ref_index)
        check(p == -1 if ref_parent == -1 else p >= 0 and skeleton.get_bone_name(p) == reference.skeleton.get_bone_name(ref_parent), "Hierarchy " + name)
        var rest := skeleton.get_bone_rest(i)
        check(rest.is_finite() and absf(rest.basis.determinant()-1.0) < .001, "Rigid transform " + name)
    reference.free()

    var budgets := [40000, 20000, 6000, 1500, 500]
    var lod_totals: Array[int] = []
    for tier in warrior.LOD_MESHES.size():
        var lod := warrior.find_child(warrior.LOD_MESHES[tier], true, false) as MeshInstance3D
        check(lod.get_node(lod.skeleton) == skeleton, "LOD does not share the fitted rig")
        var begin: float = 0.0 if tier == 0 else warrior.LOD_SWITCHES[tier - 1]
        var end: float = 0.0 if tier == budgets.size()-1 else warrior.LOD_SWITCHES[tier]
        check(lod.visibility_range_begin == begin and lod.visibility_range_end == end, "LOD distance range")
        var result := check_mesh(lod)
        var triangles: int = result[0]
        check(triangles > 0 and triangles <= budgets[tier], "LOD triangle budget " + str(tier))
        lod_totals.append(triangles)
    print("EINHERIAR_BUDGET tier_triangle_totals=", lod_totals)
    var bounds := mesh.get_aabb()
    check(absf(bounds.position.y) < .003 and absf(bounds.size.y-1.80) < .008, "Metric bounds " + str(bounds))
    var collider := warrior.get_node("SelectionArea/CollisionShape3D") as CollisionShape3D
    check(collider.shape is CapsuleShape3D and is_equal_approx(collider.position.y, .90), "Selection capsule")
    await physics_frame
    await physics_frame
    var ray := PhysicsRayQueryParameters3D.create(Vector3(0, .90, -1), Vector3(0, .90, 1))
    ray.collide_with_areas = true
    ray.collide_with_bodies = false
    var hit := root.world_3d.direct_space_state.intersect_ray(ray)
    check(hit.get("collider") == collider.get_parent(), "Selection ray missed capsule")
    var probe := Marker3D.new()
    var right: BoneAttachment3D = warrior.attachment(&"RightHandSocket")
    right.add_child(probe)
    probe.position.y = .025
    for socket_name: StringName in warrior.SOCKET_BONES:
        var socket: BoneAttachment3D = warrior.attachment(socket_name)
        check(socket.bone_name == warrior.SOCKET_BONES[socket_name], "Bone-local socket mapping")

    for name: String in ["idle", "walk", "attack"]:
        var names: Array[String] = [name]
        check(FX.animate(warrior, names), "Existing game animation entry point " + name)
        player.advance(.25)
    player.play("RigCalibration")
    player.pause()
    player.seek(0., true)
    skeleton.force_update_all_bone_transforms()
    await process_frame
    var rest := probe.global_position
    player.seek(.8, true)
    skeleton.force_update_all_bone_transforms()
    await process_frame
    check(probe.global_position.distance_to(rest) > .09, "Attachment failed to follow skeletal playback")
    var hand := skeleton.find_bone("Hand.R")
    check(right.global_transform.is_equal_approx(skeleton.global_transform * skeleton.get_bone_global_pose(hand)), "Socket differs from animated bone")
    player.seek(1.6, true)
    skeleton.force_update_all_bone_transforms()
    await process_frame
    check(probe.global_position.distance_to(rest) < .01, "Clip did not return to fitted rest")
    print("EINHERIAR_RUNTIME bones=24 bounds=", bounds, " clips=", player.get_animation_list(), " errors=", failures)
    if not OS.get_cmdline_user_args().is_empty() and not failures:
        await render_views(warrior, player, lod_totals)
    quit(int(failures > 0))

func check_mesh(node: MeshInstance3D) -> Array[int]:
    var mesh := node.mesh as ArrayMesh
    var triangles := 0
    var mixed := 0
    for surface in mesh.get_surface_count():
        var arrays := mesh.surface_get_arrays(surface)
        var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
        var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
        check(not indices.is_empty(), "Missing index buffer")
        triangles += indices.size() / 3
        check(not arrays[Mesh.ARRAY_TEX_UV].is_empty() and not arrays[Mesh.ARRAY_TANGENT].is_empty(), "Missing UV or tangent")
        check(not weights.is_empty() and weights.size() == joints.size() and weights.size() == 4*vertices.size(), "Missing weights")
        for vertex in vertices.size():
            var total := 0.0
            var count := 0
            for slot in 4:
                var index := vertex*4+slot
                var weight := weights[index]
                total += weight
                if weight > 0.0:
                    count += 1
                    check(joints[index] >= 0 and joints[index] < node.skin.get_bind_count(), "Invalid skin bind")
            check(absf(total - 1.0) < .002, "Unnormalized weights")
            mixed += int(count > 1)
        var material := mesh.surface_get_material(surface) as StandardMaterial3D
        for tex in [material.albedo_texture, material.roughness_texture, material.normal_texture]:
            check(tex != null and tex.get_size() == Vector2(1024, 1024), "Missing reused PBR map")
    check(mixed > 0, "LOD without blended joint weights")
    print("EINHERIAR_SKIN ", node.name, " triangles=", triangles, " blended=", mixed)
    return [triangles, mixed]

func render_views(warrior: Node3D, player: AnimationPlayer, lod_totals: Array[int]) -> void:
    var viewport := SubViewport.new()
    viewport.size = Vector2i(1280, 720)
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    viewport.own_world_3d = true
    root.add_child(viewport)
    warrior.reparent(viewport)
    var world := WorldEnvironment.new()
    world.environment = Environment.new()
    world.environment.background_mode = Environment.BG_COLOR
    world.environment.background_color = Color("#28313d")
    world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    world.environment.ambient_light_color = Color("#d0dfed")
    world.environment.ambient_light_energy = .65
    viewport.add_child(world)
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-38, 133, 0)
    light.light_energy = 1.05
    light.shadow_enabled = true
    viewport.add_child(light)
    var camera := Camera3D.new()
    camera.fov = 34.
    viewport.add_child(camera)
    camera.current = true
    var destination := OS.get_cmdline_user_args()[0]
    var views := [
        ["front", Vector3(0, .91, -3.5), Vector3(0, .90, 0), 0.0],
        ["side", Vector3(3.5, .95, 0), Vector3(0, .90, 0), 0.0],
        ["three_quarter", Vector3(1.05, 1.63, -1.60), Vector3(0, 1.46, 0), 0.0],
        ["neck_profile", Vector3(1.7, 1.55, 0), Vector3(0, 1.48, 0), 0.0],
        ["neck_front", Vector3(0, 1.55, -1.7), Vector3(0, 1.48, 0), 0.0],
        ["idle", Vector3(1.05, 1.63, -1.60), Vector3(0, 1.46, 0), 1.0],
        ["back", Vector3(.35, 1.15, 3.45), Vector3(0, .9, 0), 0.0],
        ["top", Vector3(.03, 3.2, -.06), Vector3(0, .8, 0), 0.0],
        ["fpp", Vector3(.27, 1.5, -1.56), Vector3(0, 1.42, 0), 0.0],
        ["flex_front", Vector3(0, .95, -3.5), Vector3(0, .90, 0), .8],
        ["flex_side", Vector3(3.5, 1., -.12), Vector3(0, .73, 0), .8],
        ["attack", Vector3(.3, 1.08, -3.5), Vector3(0, .76, 0), .5],
        ["walk", Vector3(1.7, 1.2, -2.9), Vector3(0, .91, 0), .10],
        ["strategic", Vector3(2.4, 3.4, -4.5), Vector3(0, .7, 0), 0.0],
        ["mid", Vector3(2.4, 3.5, -7.5), Vector3(0, .7, 0), .25],
        ["distant", Vector3(5, 6, -13), Vector3(0, .75, 0), 0.0],
        ["far", Vector3(9, 15, -20), Vector3(0, .75, 0), 0.0],
    ]
    for view: Array in views:
        camera.position = view[1]
        camera.look_at(view[2])
        player.play(view[0] if view[0] in ["attack", "walk", "idle"] else "RigCalibration")
        player.pause()
        player.seek(view[3], true)
        for frame in 3:
            await RenderingServer.frame_post_draw
        var image := viewport.get_texture().get_image()
        check(image.get_size() == Vector2i(1280,720), "Unexpected actual viewport size")
        check(image.save_png(destination.path_join(view[0] + ".png")) == OK, "Could not write render")
        var primitives := viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
        var tier := {"strategic": 1, "mid": 2, "distant": 3, "far": 4}.get(view[0], 0) as int
        check(primitives == lod_totals[tier], "Unexpected visible triangles for " + str(view[0]) + ": " + str(primitives))
        print("EINHERIAR_RENDER ", view[0], " actual=", image.get_size(),
            " objects=", viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME),
            " primitives=", primitives,
            " draws=", viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
    print("EINHERIAR_VISUAL_DONE errors=", failures)
