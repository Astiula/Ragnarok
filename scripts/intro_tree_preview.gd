extends Node3D
## Actual imported spruce GLB with and without intro shader overrides.
const L = preload("res://scripts/intro_loki.gd")
const Story = preload("res://scripts/intro_story.gd")
var camera: Camera3D
var label: Label
var trees: Array[Node3D] = []
func _ready() -> void:
    if DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="forward_plus":
        push_error("Use visible Forward+ Vulkan for the tree comparison")
        get_tree().quit(1)
        return
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("#718594")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#c2d4eb")
    env.ambient_light_energy = 0.50
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    var world_env := WorldEnvironment.new()
    world_env.environment = env
    add_child(world_env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-32,-42,0)
    sun.light_color = Color("#ffe4bb")
    sun.light_energy = 1.8
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 18.0
    add_child(sun)
    Story._floor(self,Color("#4c5940"),24.0)
    var packed := L._load_scene(L.TREE)
    if packed==null:
        push_error("Missing imported spruce GLB")
        get_tree().quit(1)
        return
    for i in range(2):
        var holder := Node3D.new()
        add_child(holder)
        L._terrain_prop(holder,packed,Vector3(-2.0 if i==0 else 2.0,0,0),1.0,0.35,true)
        var model := holder.get_child(0) as Node3D
        trees.append(model)
        if bool(model.get_meta("intro_terrain_fallback",true)):
            push_error("Imported spruce LODs not found; refusing prototype")
            get_tree().quit(1)
            return
        var near := model.find_child("TreeNear",true,false) as MeshInstance3D
        near.visibility_range_begin = 0.0
        near.visibility_range_end = 0.0
        (model.find_child("TreeMid",true,false) as MeshInstance3D).hide()
        (model.find_child("TreeFar",true,false) as MeshInstance3D).hide()
        var custom_count := 0
        for surface in range(near.mesh.get_surface_count()):
            if near.get_surface_override_material(surface) is ShaderMaterial:
                custom_count += 1
            if i==0:
                near.set_surface_override_material(surface,null)
        if i==1 and custom_count==0:
            push_error("No new shader was applied to the spruce")
            get_tree().quit(1)
            return
        if i==1:
            print("TREE_SHADER_SURFACES ",custom_count," / ",near.mesh.get_surface_count())
    camera = Camera3D.new()
    camera.fov = 52.0
    add_child(camera)
    camera.current = true
    var canvas := CanvasLayer.new()
    add_child(canvas)
    label = Label.new()
    canvas.add_child(label)
    label.position = Vector2(18,18)
    label.add_theme_font_size_override("font_size",19)
    _view(0)
    print("TREE_PREVIEW renderer=",RenderingServer.get_current_rendering_method()," adapter=",RenderingServer.get_video_adapter_name())
    var output := OS.get_environment("RAGNAROK_CAPTURE_DIR")
    if not output.is_empty():
        call_deferred("_capture",output)
func _view(index: int) -> void:
    if index==0:
        camera.position = Vector3(0,2.2,9.2)
        camera.look_at(Vector3(0,1.75,0))
        label.text = "Lewo: oryginalny PBR    |    Prawo: nowy shader    |    1 porównanie • 2 igły • 3 kora • Esc"
    elif index==1:
        camera.position = Vector3(3.0,2.5,3.0)
        camera.look_at(Vector3(2.0,2.0,0))
        label.text = "Nowy shader: igły i gałęzie • 1 porównanie • 3 kora"
    else:
        camera.position = Vector3(2.65,1.0,1.7)
        camera.look_at(Vector3(2.0,0.8,0))
        label.text = "Nowy shader: kora • 1 porównanie • 2 igły"
func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_1: _view(0)
            KEY_2: _view(1)
            KEY_3: _view(2)
            KEY_ESCAPE: get_tree().quit()
func _capture(output: String) -> void:
    if DirAccess.make_dir_recursive_absolute(output)!=OK:
        get_tree().quit(1)
        return
    label.hide()
    for i in range(3):
        _view(i)
        await get_tree().create_timer(1.0).timeout
        for frame in range(8):
            await RenderingServer.frame_post_draw
        var image := get_viewport().get_texture().get_image()
        var path := output.path_join(["trees-comparison.png","trees-needles.png","trees-bark.png"][i])
        if image==null or image.is_empty() or image.save_png(path)!=OK:
            push_error("Tree capture failed: "+path)
            get_tree().quit(1)
            return
        print("TREE_CAPTURE ",path," ",image.get_size())
    get_tree().quit()
