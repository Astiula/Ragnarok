extends SceneTree

const World = preload("res://scripts/world_objects.gd")
const Battle = preload("res://scripts/battle_view.gd")
const NAMES = ["TreeNear", "TreeMid", "TreeFar"]
const BASELINE = "res://comparison/accepted.glb"
var failures := 0
var scene := Node3D.new()
var camera: Camera3D
var views := OS.get_environment("TREE_PREVIEWS")

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        push_error(label)

func triangles(mesh: Mesh) -> int:
    return mesh.get_faces().size() / 3

func capture(label: String, position: Vector3, target: Vector3, ortho := 0.0, viewport: Viewport = null) -> int:
    if viewport == null:
        viewport = root
    var view_camera := viewport.get_camera_3d()
    view_camera.position = position
    view_camera.look_at(target, Vector3.FORWARD if absf(position.x) + absf(position.z) < 0.001 else Vector3.UP)
    view_camera.projection = Camera3D.PROJECTION_ORTHOGONAL if ortho > 0 else Camera3D.PROJECTION_PERSPECTIVE
    if ortho > 0:
        view_camera.size = ortho
    var profiling := OS.get_environment("TREE_BENCHMARK") == "1"
    for frame in range(60 if profiling else 4):
        await RenderingServer.frame_post_draw
    var durations := PackedFloat64Array()
    for frame in range(120 if profiling else 10):
        var start := Time.get_ticks_usec()
        await RenderingServer.frame_post_draw
        durations.append((Time.get_ticks_usec() - start) / 1000.0)
    durations.sort()
    var draws := viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
    var primitives := viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
    var image := viewport.get_texture().get_image()
    print(label, " actual=", image.get_size(), " p50_ms=", durations[int(durations.size() * 0.5)],
          " p95_ms=", durations[ceili(durations.size() * 0.95) - 1], " draws=", draws, " triangles=", primitives, " texture_memory=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED))
    if profiling:
        var expected := OS.get_environment("TREE_RESOLUTION").split("x")
        if expected.size() == 2:
            check(image.get_size() == Vector2i(int(expected[0]), int(expected[1])), "Effective render target " + label)
    if not views.is_empty():
        check(image.save_png(views.path_join(label + ".png")) == OK, "Save " + label)
    return primitives

func run() -> void:
    root.add_child(scene)
    var forest := Node3D.new()
    scene.add_child(forest)
    World.terrain(forest, "las")
    if "--fallback" in OS.get_cmdline_user_args():
        check(forest.get_child_count() == 97, "Procedural tree fallback count")
        print("FALLBACK errors=", failures)
        quit(int(failures != 0))
        return
    var candidate := (load(World.TREE_MODEL) as PackedScene).instantiate()
    var accepted := (load(BASELINE) as PackedScene).instantiate()
    var counts: Array[int] = []
    for index in range(NAMES.size()):
        var node := candidate.get_node(NAMES[index]) as MeshInstance3D
        check(node != null, "LOD child " + NAMES[index])
        var bounds := node.get_aabb()
        var count := triangles(node.mesh)
        counts.append(count)
        check(count > 0 and count <= [24000, 6000, 600][index], "Triangle ceiling")
        check(absf(bounds.position.y) <= 0.002 and absf(bounds.size.y - 3.6) <= 0.01,
              "Ground contact and height")
        check(maxf(bounds.size.x, bounds.size.z) >= 1.5 and maxf(bounds.size.x, bounds.size.z) <= 1.95,
              "Crown width")
        for surface in range(node.mesh.get_surface_count()):
            var material := node.mesh.surface_get_material(surface) as BaseMaterial3D
            var uv: PackedVector2Array = node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_TEX_UV]
            check(not uv.is_empty(), "UVs")
            if material.resource_name.begins_with("Spruce needle"):
                check(material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, "Alpha scissor")
                check(material.albedo_texture.get_size() == Vector2(2048, 2048), "Needle atlas")
                check(material.albedo_texture.get_image().has_mipmaps(), "Needle mipmaps")
            else:
                check(material.albedo_texture.get_size() == Vector2(1024, 1024), "Reused bark")
                check(material.normal_enabled and material.roughness_texture != null, "Bark PBR")
    check(forest.get_child_count() == 25, "24 tree forest")
    await physics_frame
    await physics_frame
    for index in range(1, forest.get_child_count()):
        var trunk := forest.get_child(index) as StaticBody3D
        check(trunk != null and trunk.position.y == 0.0, "Grounded trunk")
        var near := trunk.get_child(1).get_node("TreeNear") as MeshInstance3D
        var mid := trunk.get_child(1).get_node("TreeMid") as MeshInstance3D
        var far := trunk.get_child(1).get_node("TreeFar") as MeshInstance3D
        check(near.visibility_range_end == 8 and mid.visibility_range_begin == 8 and
              mid.visibility_range_end == 15 and far.visibility_range_begin == 15, "Integrated LOD ranges")
        var ray := PhysicsRayQueryParameters3D.create(trunk.position + Vector3.UP * 5, trunk.position)
        var hit := scene.get_world_3d().direct_space_state.intersect_ray(ray)
        check(not hit.is_empty() and hit.collider == trunk and hit.position.y > 0.7, "Trunk collision")

    var battle := Battle.new()
    root.add_child(battle)
    battle.play({"label": "Odin", "team": 0, "terrain": "las"}, {"label": "Thor", "team": 1}, true)
    await process_frame
    check(battle.find_children("TreeNear", "MeshInstance3D", true, false).size() == 24,
          "Integrated forest battle population")
    battle.free()
    print("GEOMETRY counts=", counts, " errors=", failures)
    if "--visual" not in OS.get_cmdline_user_args() or failures != 0:
        candidate.free()
        accepted.free()
        quit(int(failures != 0))
        return

    root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
    root.size = Vector2i(960, 720)
    var resolution := OS.get_environment("TREE_RESOLUTION").split("x")
    if resolution.size() == 2:
        root.size = Vector2i(int(resolution[0]), int(resolution[1]))
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    Engine.max_fps = OS.get_environment("TREE_FPS_CAP").to_int()
    print("ADAPTER ", RenderingServer.get_video_adapter_name(), " driver=",
          RenderingServer.get_current_rendering_driver_name(), " cap=", Engine.max_fps)
    var world := WorldEnvironment.new()
    world.environment = Environment.new()
    world.environment.background_mode = Environment.BG_COLOR
    world.environment.background_color = Color("#778695")
    world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    world.environment.ambient_light_color = Color("#dfebf8")
    world.environment.ambient_light_energy = 0.64
    scene.add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-43, -34, 0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    scene.add_child(sun)
    camera = Camera3D.new()
    scene.add_child(camera)
    camera.make_current()
    for model in [candidate, accepted]:
        var label := "candidate" if model == candidate else "accepted"
        forest.hide()
        scene.add_child(model)
        model.get_node("TreeMid").hide()
        model.get_node("TreeFar").hide()
        var center := Vector3(0, 1.8, 0)
        await capture(label + "_front", Vector3(0, 1.8, 5), center, 4.1)
        await capture(label + "_side", Vector3(5, 1.8, 0), center, 4.1)
        await capture(label + "_top", Vector3(0, 7, 0), Vector3.ZERO, 2.8)
        await capture(label + "_isometric", Vector3(4, 3.6, 5), center, 4.35)
        model.get_node("TreeMid").show()
        model.get_node("TreeFar").show()
        model.get_node("TreeNear").visibility_range_end = 8.0
        model.get_node("TreeMid").visibility_range_begin = 8.0
        model.get_node("TreeMid").visibility_range_end = 15.0
        model.get_node("TreeFar").visibility_range_begin = 15.0
        for index in range(NAMES.size()):
            var distance: float = [7.6, 8.4, 15.6][index]
            var rendered := await capture(label + "_" + NAMES[index],
                                          Vector3(0, 1.8, distance), center, 4.4)
            check(rendered == triangles(model.get_node(NAMES[index]).mesh), "Rendered " + NAMES[index])
        scene.remove_child(model)
        forest.show()
        for index in range(1, forest.get_child_count()):
            for name in NAMES:
                forest.get_child(index).get_child(1).get_node(name).mesh = model.get_node(name).mesh
        var anchor: Vector3 = forest.get_child(1).position
        await capture(label + "_fpp", anchor + Vector3(0.65, 1.65, 2.8), anchor + Vector3.UP * 1.35)
        await capture(label + "_strategic", Vector3(0, 16, 14), Vector3.ZERO, 17)
    forest.hide()
    var visual_battle := Battle.new()
    root.add_child(visual_battle)
    visual_battle.play({"label": "Odin", "team": 0, "terrain": "las"}, {"label": "Thor", "team": 1}, true)
    for tween in get_processed_tweens():
        tween.pause()
    var viewport := visual_battle.find_children("*", "SubViewport", true, false)[0] as SubViewport
    var dice := viewport.find_children("BattleDie", "RigidBody3D", true, false)
    for die in dice:
        die.freeze = true
    var battle_trees := viewport.find_children("TreeNear", "MeshInstance3D", true, false)
    check(battle_trees.size() == 24, "Visual forest battle tree count")
    for model in [candidate, accepted]:
        var label := "candidate" if model == candidate else "accepted"
        for tree in battle_trees:
            for name in NAMES:
                tree.get_parent().get_node(name).mesh = model.get_node(name).mesh
        await capture(label + "_battle_fpp", Vector3(-2, 1.8, 0), Vector3(2, 1.4, 0), 0.0, viewport)
        await capture(label + "_battle_strategic", Vector3(0, 4.4, 8), Vector3(0, 1.3, 0), 0.0, viewport)
    visual_battle.free()
    candidate.free()
    accepted.free()
    print("VISUAL errors=", failures)
    quit(int(failures != 0))
