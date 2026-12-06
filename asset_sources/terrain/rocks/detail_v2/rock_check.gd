extends SceneTree

const Battle = preload("res://scripts/battle_view.gd")
const World = preload("res://scripts/world_objects.gd")
const NAMES = ["RockNear", "RockMid", "RockFar"]
var root_3d := Node3D.new()
var camera := Camera3D.new()
var terrain := Node3D.new()
var stage := Node3D.new()
var errors := 0

func check(ok: bool, message: String) -> void:
    if not ok:
        errors += 1
        push_error(message)

func _initialize() -> void:
    call_deferred("run")

func compare_geometry(old: Node3D, candidate: Node3D) -> void:
    for index in range(3):
        var before := old.get_node(NAMES[index]) as MeshInstance3D
        var after := candidate.get_node(NAMES[index]) as MeshInstance3D
        var bounds := after.get_aabb()
        check(absf(bounds.position.y) < 0.003, "LOD lost ground contact")
        check(bounds.size.distance_to(before.get_aabb().size) < 0.05, "LOD bounds changed")
        var arrays := after.mesh.surface_get_arrays(0)
        check(arrays[Mesh.ARRAY_INDEX].size() / 3 == [1757, 906, 182][index], "LOD budget")
        var material := after.mesh.surface_get_material(0) as BaseMaterial3D
        check(material.metallic == 0.0, "Stone metallic")
        for texture: Texture2D in [material.albedo_texture, material.normal_texture, material.roughness_texture]:
            check(texture != null and texture.get_size() == Vector2(2048, 2048), "Stone texture size")
            if texture != null:
                var image := texture.get_image()
                check(image.has_mipmaps() and image.is_compressed(), "Stone texture mipmaps and compression")
    var old_far := old.get_node("RockFar") as MeshInstance3D
    var new_far := candidate.get_node("RockFar") as MeshInstance3D
    var old_points := old_far.mesh.create_convex_shape(true, true).points
    var new_points := new_far.mesh.create_convex_shape(true, true).points
    check(old_points.size() == new_points.size(), "Collider vertex count changed")
    for point in old_points:
        var found := false
        for other in new_points:
            if point.distance_to(other) < 0.0001:
                found = true
                break
        check(found, "Collider point moved")

func measure(label: String, viewport: Viewport) -> void:
    for frame in range(60):
        await RenderingServer.frame_post_draw
    for repeat in range(3):
        var samples := PackedFloat64Array()
        var start := Time.get_ticks_usec()
        for frame in range(120):
            await RenderingServer.frame_post_draw
            var end := Time.get_ticks_usec()
            samples.append((end - start) / 1000.0)
            start = end
        samples.sort()
        var draws := viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
        print(label, " repeat=", repeat + 1, " p50_ms=", samples[59],
              " p95_ms=", samples[113], " p99_ms=", samples[118], " draw_calls=", draws,
              " static_mem=", Performance.get_monitor(Performance.MEMORY_STATIC),
              " texture_mem=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED))

func benchmark_battle(accepted: Node3D, candidate: Node3D) -> void:
    var battle := Battle.new()
    root.add_child(battle)
    battle.play({"label": "Odin", "team": 0, "terrain": "lodowiec"}, {"label": "Thor", "team": 1}, true)
    await process_frame
    var viewport := battle.find_children("*", "SubViewport", true, false)[0] as SubViewport
    for tween in get_processed_tweens():
        tween.pause()
    var battle_camera := viewport.get_camera_3d()
    battle_camera.position = Vector3(-2, 1.8, 0)
    battle_camera.look_at(Vector3(2, 1.4, 0))
    var rocks := viewport.find_children("RockNear", "MeshInstance3D", true, false)
    check(rocks.size() == 24, "Populated glacier battle benchmark")
    for model in [accepted, candidate]:
        for rock in rocks:
            for lod in NAMES:
                rock.get_parent().get_node(lod).mesh = model.get_node(lod).mesh
        await measure("accepted_battle" if model == accepted else "candidate_battle", viewport)
    battle.free()

func capture(path: String, label: String, position: Vector3, target: Vector3, size: float = 0.0) -> void:
    camera.position = position
    camera.look_at(target, Vector3.FORWARD if absf(position.x) + absf(position.z) < 0.001 else Vector3.UP)
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL if size > 0 else Camera3D.PROJECTION_PERSPECTIVE
    if size > 0:
        camera.size = size
    for frame in range(8):
        await RenderingServer.frame_post_draw
    var start := Time.get_ticks_usec()
    for frame in range(30):
        await RenderingServer.frame_post_draw
    var render_info := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
    var primitives := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
    print(label, " ms/frame=", (Time.get_ticks_usec() - start) / 30000.0, " draw_calls=", render_info, " primitives=", primitives)
    if not OS.get_environment("ROCK_BENCHMARK_RESOLUTION").is_empty() and (
        label.ends_with("_fpp") or label.ends_with("_strategic") or label.ends_with("_far")
    ):
        await measure(label, root)
    check(root.get_texture().get_image().save_png(path.path_join(label + ".png")) == OK, "Screenshot failed")

func run() -> void:
    root.add_child(root_3d)
    root_3d.add_child(stage)
    root_3d.add_child(terrain)
    var fallback := "--fallback" in OS.get_cmdline_user_args()
    World.terrain(terrain, "wzgorza")
    await physics_frame
    await physics_frame
    if fallback:
        check(terrain.get_child_count() == 25, "Fallback hill population")
        for index in range(1, terrain.get_child_count()):
            check(terrain.get_child(index) is MeshInstance3D and terrain.get_child(index).mesh is SphereMesh, "Missing-GLB sphere fallback")
        print("FALLBACK_CHECK errors=", errors)
        if camera.get_parent() == null:
            camera.free()
        quit(int(errors > 0))
        return
    var accepted := (load("res://comparison/accepted.glb") as PackedScene).instantiate() as Node3D
    var candidate := (load(World.ROCK_MODEL) as PackedScene).instantiate() as Node3D
    compare_geometry(accepted, candidate)
    for kind in ["wzgorza", "lodowiec"]:
        var test_terrain := Node3D.new()
        root_3d.add_child(test_terrain)
        World.terrain(test_terrain, kind)
        await physics_frame
        await physics_frame
        check(test_terrain.get_child_count() == 49, kind + " integrated population")
        var rock := test_terrain.get_child(2) as Node3D
        var rock_near := rock.get_node("RockNear") as MeshInstance3D
        var rock_mid := rock.get_node("RockMid") as MeshInstance3D
        var rock_far := rock.get_node("RockFar") as MeshInstance3D
        check(rock_near.visibility_range_end == 12 and rock_mid.visibility_range_begin == 12 and rock_mid.visibility_range_end == 24 and rock_far.visibility_range_begin == 24, "LOD range configuration")
        var from := rock.position + Vector3.UP * 3
        var ray := PhysicsRayQueryParameters3D.create(from, rock.position - Vector3.UP)
        var hit := root_3d.get_world_3d().direct_space_state.intersect_ray(ray)
        check(not hit.is_empty() and hit.position.y > 0.1 and hit.collider is StaticBody3D, kind + " collision ray")
        test_terrain.queue_free()
        await process_frame
    if "--visual" not in OS.get_cmdline_user_args():
        var battle := Battle.new()
        root.add_child(battle)
        battle.play({"label": "Odin", "team": 0, "terrain": "lodowiec"}, {"label": "Thor", "team": 1}, true)
        await process_frame
        var battle_viewport := battle.find_children("*", "SubViewport", true, false)[0]
        var battle_rocks := battle_viewport.find_children("RockNear", "MeshInstance3D", true, false)
        check(battle_rocks.size() == 24, "Actual glacier battle rock population")
        battle.queue_free()
        await process_frame
    print("GODOT_GEOMETRY errors=", errors)
    if "--visual" not in OS.get_cmdline_user_args() or errors:
        accepted.free()
        candidate.free()
        if camera.get_parent() == null:
            camera.free()
        quit(int(errors > 0))
        return

    var world := WorldEnvironment.new()
    world.environment = Environment.new()
    world.environment.background_mode = Environment.BG_COLOR
    world.environment.background_color = Color("#404854")
    world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    world.environment.ambient_light_color = Color("#d0d9eb")
    world.environment.ambient_light_energy = 0.58
    root_3d.add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-42, -38, 0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    root_3d.add_child(sun)
    root_3d.add_child(camera)
    camera.current = true
    root.size = Vector2i(960, 640)
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    Engine.max_fps = 0
    var resolution := OS.get_environment("ROCK_BENCHMARK_RESOLUTION").split("x")
    if resolution.size() == 2:
        root.size = Vector2i(int(resolution[0]), int(resolution[1]))
        if OS.get_environment("ROCK_BENCHMARK_MODE") == "capped":
            Engine.max_fps = 60
        print("BENCHMARK resolution=", root.size, " cap=", Engine.max_fps,
              " vsync=", DisplayServer.window_get_vsync_mode())
    var path := OS.get_environment("ROCK_PREVIEWS")
    print("GPU ", RenderingServer.get_video_adapter_name(), " CPU ", OS.get_processor_name())
    terrain.hide()
    for model in [accepted, candidate]:
        stage.add_child(model)
        for lod in ["RockMid", "RockFar"]:
            model.get_node(lod).hide()
        var label := "accepted" if model == accepted else "candidate"
        var center := Vector3(0, 0.65, 0)
        await capture(path, label + "_front", Vector3(0, 0.65, 6), center, 2.8)
        await capture(path, label + "_side", Vector3(6, 0.65, 0), center, 2.8)
        await capture(path, label + "_top", Vector3(0, 7, 0), Vector3.ZERO, 3.2)
        await capture(path, label + "_isometric", Vector3(3.5, 2.7, 4), center, 3.2)
        for lod in ["RockMid", "RockFar"]:
            model.get_node(lod).show()
        model.get_node("RockNear").visibility_range_end = 12.0
        model.get_node("RockMid").visibility_range_begin = 12.0
        model.get_node("RockMid").visibility_range_end = 24.0
        model.get_node("RockFar").visibility_range_begin = 24.0
        var counts := [676, 404, 182] if model == accepted else [1757, 906, 182]
        for index in range(3):
            var distance: float = [10.0, 16.0, 27.0][index]
            camera.position = Vector3(0, 2.0, distance)
            camera.look_at(center)
            for frame in range(4):
                await RenderingServer.frame_post_draw
            var primitive_count := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
            check(primitive_count == counts[index], label + " visual LOD selection at " + str(distance))
        stage.remove_child(model)
    terrain.show()
    for label in ["candidate", "accepted"]:
        if label == "accepted":
            var old_packed := load("res://comparison/accepted.glb") as PackedScene
            for index in range(2, 49, 2):
                var rock := terrain.get_child(index)
                var old_rock := old_packed.instantiate()
                rock.add_child(old_rock)
                for lod in NAMES:
                    var live_mesh := rock.get_node(lod) as MeshInstance3D
                    live_mesh.mesh = old_rock.get_node(lod).mesh
                old_rock.free()
        var anchor := (terrain.get_child(2) as Node3D).position
        await capture(path, label + "_fpp", anchor + Vector3(0, 1.6, 2.5), anchor + Vector3.UP * 0.4)
        await capture(path, label + "_strategic", Vector3(0, 19, 16), Vector3.ZERO, 16)
        await capture(path, label + "_far", Vector3(0, 24, 22), Vector3.ZERO, 19)
    if resolution.size() == 2:
        terrain.hide()
        await benchmark_battle(accepted, candidate)
    accepted.free()
    candidate.free()
    print("ROCK_VISUAL_DONE errors=", errors)
    quit(int(errors > 0))
