extends RefCounted
## Intro-only set and seated stand-in. Never changes gameplay character assets.
const F = preload("res://scripts/character_factory.gd")
const ROCK := "res://assets/packs/default/terrain/rocks/rocks.glb"
const TREE := "res://assets/packs/default/terrain/trees/trees.glb"
const BENCH_TOP := 0.94

static func build(stage: Node3D, prison_path: String) -> Node3D:
    var set_root := Node3D.new()
    set_root.name = "LokiIntroSet"
    stage.add_child(set_root)
    if ResourceLoader.exists(prison_path, "PackedScene"):
        var prison := load(prison_path) as PackedScene
        if prison != null:
            set_root.add_child(prison.instantiate())
    if set_root.get_child_count() == 0:
        F.box(set_root, Vector3(0, 0.23, 0.15), Vector3(7.4, 0.46, 5.3), Color("#484b49"))
        F.box(set_root, Vector3(0, 1.8, -2.05), Vector3(4.6, 2.7, 1.1), Color("#494650"))
        F.box(set_root,Vector3(-0.26,0.79,-0.45),Vector3(1.2,0.692,2.0),Color("#555b57"))
    # Reuse the prison's central basalt slab. Its accepted chain contact plane is 1.136 m.
    var stone := Node3D.new()
    stone.name = "StoneSeat"
    set_root.add_child(stone)
    stone.position = Vector3(-0.26,1.136,-0.45)
    # The shipped chain assembly is a static prop with empty cuffs. Hide it in this animated shot only.
    for child in set_root.get_children():
        if child != stone and child is Node3D:
            for chain in child.get_children():
                if chain is Node3D and chain.scene_file_path.ends_with("/loki_chains.tscn"):
                    chain.hide()
    var loki := _seated_loki()
    set_root.add_child(loki)
    loki.position = stone.position + Vector3(0,0,0.90)
    loki.rotation.y = PI
    var beasts := Node3D.new()
    beasts.name = "Portents"
    set_root.add_child(beasts)
    var wolf := F.make_character("Fenris",1)
    beasts.add_child(wolf)
    wolf.position = Vector3(-7.3,0,5.5)
    wolf.scale = Vector3.ONE*2.15
    wolf.rotation.y = PI*0.85
    var serpent := F.make_character("Jormungandr",1)
    beasts.add_child(serpent)
    serpent.position = Vector3(7.5,0,4.8)
    serpent.scale = Vector3.ONE*2.9
    # Procedural serpent head is at +Z, unlike the humanoid convention.
    serpent.rotation.y = -0.25
    var rocks := Node3D.new()
    rocks.name = "RockEnclosure"
    set_root.add_child(rocks)
    var trees := Node3D.new()
    trees.name = "ForestEnclosure"
    set_root.add_child(trees)
    var rock_scene := _load_scene(ROCK)
    var tree_scene := _load_scene(TREE)
    var rocks_at: Array[Vector3] = [Vector3(-4.2,0,-1.7), Vector3(4.4,0,-2.0), Vector3(-4.4,0,-5.7), Vector3(4.6,0,-5.7), Vector3(-5.3,0,-4), Vector3(5.1,0,-4)]
    for i in range(rocks_at.size()):
        _terrain_prop(rocks, rock_scene, rocks_at[i], 1.2 + 0.12 * (i % 3), i * 1.1, false)
    for i in range(12):
        _terrain_prop(rocks,rock_scene,Vector3(float(i-6)*2.5,0,-9.0-float(i%2)*2.3),1.1,i*1.1,false)
    for i in range(40):
        var side := -1.0 if i % 2 == 0 else 1.0
        var row := floori(float(i) / 8.0)
        var column := floori(float(i % 8) / 2.0)
        var position := Vector3(side * (5.0 + 2.0 * float(column)), 0, -15.0 + float(row) * 2.2)
        _terrain_prop(trees, tree_scene, position, 1.15 + 0.12 * (i % 4), i * 2.399963, true)
    var warm := OmniLight3D.new()
    warm.position = Vector3(-1.7, 2.0, 2.3)
    warm.light_color = Color("#c78954")
    warm.light_energy = 1.2
    warm.omni_range = 5.0
    set_root.add_child(warm)
    return set_root

static func _load_scene(path: String) -> PackedScene:
    if ResourceLoader.exists(path, "PackedScene"):
        return load(path) as PackedScene
    return null

# Intro-only material overrides. Do not edit imported resources or production GLBs.
static var _tree_materials: Dictionary = {}

static func _tree_shader(mesh_node: MeshInstance3D) -> void:
    if mesh_node.mesh == null:
        return
    for i in range(mesh_node.mesh.get_surface_count()):
        var source := mesh_node.get_active_material(i) as StandardMaterial3D
        if source==null or source.albedo_texture==null:
            continue
        var is_needle := "needle" in source.resource_name.to_lower() or source.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
        var key := source.get_instance_id()
        var mat: ShaderMaterial = _tree_materials.get(key)
        if mat==null:
            mat = ShaderMaterial.new()
            mat.shader = preload("res://scripts/shaders/intro_tree.gdshader")
            mat.set_shader_parameter("foliage",is_needle)
            mat.set_shader_parameter("base_map",source.albedo_texture)
            mat.set_shader_parameter("base_tint",source.albedo_color)
            mat.set_shader_parameter("base_roughness",source.roughness)
            mat.set_shader_parameter("cutoff",source.alpha_scissor_threshold if is_needle else 0.5)
            if source.normal_enabled and source.normal_texture!=null:
                mat.set_shader_parameter("has_normal",true)
                mat.set_shader_parameter("normal_tex",source.normal_texture)
                mat.set_shader_parameter("normal_strength",source.normal_scale)
            if source.roughness_texture!=null:
                mat.set_shader_parameter("has_rough",true)
                mat.set_shader_parameter("rough_tex",source.roughness_texture)
                mat.set_shader_parameter("rough_channel",int(source.roughness_texture_channel))
            _tree_materials[key] = mat
        mesh_node.set_surface_override_material(i,mat)

static func _terrain_prop(parent: Node3D, packed: PackedScene, pos: Vector3, factor: float, yaw: float, tree: bool) -> void:
    var prop: Node3D
    if packed != null:
        var instance := packed.instantiate()
        if instance is Node3D:
            prop = instance as Node3D
        else:
            instance.free()
    var prefix := "Tree" if tree else "Rock"
    var near: MeshInstance3D
    var mid: MeshInstance3D
    var far: MeshInstance3D
    if prop != null:
        near = prop.find_child(prefix+"Near",true,false) as MeshInstance3D
        mid = prop.find_child(prefix+"Mid",true,false) as MeshInstance3D
        far = prop.find_child(prefix+"Far",true,false) as MeshInstance3D
        if near==null or mid==null or far==null:
            prop.free()
            prop = null
    if prop == null:
        prop = Node3D.new()
        prop.set_meta("intro_terrain_fallback",true)
        if tree:
            F.cylinder(prop, Vector3(0, 1.7, 0), 0.13, 3.4, Color("#473b2f"))
            for j in range(3):
                var cone := CylinderMesh.new()
                cone.top_radius = 0.0
                cone.bottom_radius = 0.85 - j * 0.17
                cone.height = 1.55
                F.part(prop, cone, Vector3(0, 1.45 + j * 0.65, 0), Color("#294333"))
        else:
            F.sphere(prop, Vector3(0, 0.55, 0), Vector3(2.5, 1.1, 1.8), Color("#555b57"))
    else:
        prop.set_meta("intro_terrain_fallback",false)
        var high := OS.get_environment("RAGNAROK_INTRO_TREES")=="high"
        var low := OS.get_environment("RAGNAROK_INTRO_TREES")=="low"
        var profile := OS.get_environment("RAGNAROK_INTRO_QUALITY")
        var premium := high and profile in ["high","ultra"]
        var near_end := (10.0 if low else (20.0 if premium else 13.0))*clampf(factor,0.85,1.6) if tree else 12.0
        var far_begin := (22.0 if low else (40.0 if premium else 28.0))*clampf(factor,0.85,1.6) if tree else 24.0
        near.visibility_range_begin = 0.0
        near.visibility_range_end = near_end
        mid.visibility_range_begin = near_end
        mid.visibility_range_end = far_begin
        far.visibility_range_begin = far_begin
        far.visibility_range_end = 0.0
        if tree:
            _tree_shader(near)
            if premium:
                _tree_shader(mid)
            # Original alpha-cutout materials are cheaper for mid/far instances.
            far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(prop)
    prop.position = pos
    prop.rotation.y = yaw
    prop.scale = Vector3.ONE * factor

static func _limb(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: Color) -> void:
    var segment := F.cylinder(parent, (a + b) * 0.5, radius, a.distance_to(b), color)
    segment.quaternion = Quaternion(Vector3.UP, (b - a).normalized())

static func _seated_loki() -> Node3D:
    # Explicit seated prototype until a verified Loki model and sitting clip exist.
    # No rotation of a standing mesh masquerading as a seated animation.
    var root := Node3D.new()
    root.name = "SeatedLoki"
    root.set_meta("intro_pose", "seated_prototype")
    var coat := Color("#303539")
    var leather := Color("#49352b")
    var skin := Color("#bf987b")
    var hair := Color("#392c29")
    var bronze := Color("#9b7a3d")
    F.sphere(root, Vector3(0, 0.13, 0), Vector3(0.68, 0.29, 0.49), coat)
    F.sphere(root, Vector3(0, 0.47, 0.015), Vector3(0.73, 0.75, 0.42), coat)
    F.box(root, Vector3(0, 0.23, -0.035), Vector3(0.63, 0.12, 0.44), leather)
    F.box(root, Vector3(0, 0.23, -0.27), Vector3(0.12, 0.10, 0.055), bronze, 0.65)
    F.cylinder(root, Vector3(0, 0.83, -0.018), 0.11, 0.17, skin)
    var head := Node3D.new()
    head.name = "Head"
    root.add_child(head)
    head.position = Vector3(0, 1.01, -0.02)
    head.rotation.x = -0.10
    F.sphere(head, Vector3.ZERO, Vector3(0.42, 0.52, 0.40), skin)
    F.sphere(head, Vector3(0, 0.14, 0.045), Vector3(0.47, 0.34, 0.44), hair)
    F.sphere(head, Vector3(0, -0.01, 0.14), Vector3(0.43, 0.48, 0.19), hair)
    for side in [-1.0, 1.0]:
        var x: float = float(side) * 0.095
        F.sphere(head, Vector3(x, 0.045, -0.185), Vector3(0.075, 0.035, 0.025), Color("#ded5c7"))
        F.sphere(head, Vector3(x, 0.045, -0.201), Vector3(0.028, 0.028, 0.015), Color("#526965"))
        F.box(head, Vector3(x, 0.092, -0.191), Vector3(0.10, 0.022, 0.028), hair)
        var horn := CylinderMesh.new()
        horn.top_radius = 0.015
        horn.bottom_radius = 0.055
        horn.height = 0.27
        var h := F.part(head, horn, Vector3(side * 0.15, 0.31, 0.015), bronze, 0.6)
        h.rotation.z = -side * 0.32
        var suffix := "L" if float(side)<0.0 else "R"
        for label in ["Thigh","Shin","Upper","Fore"]:
            var segment := F.cylinder(root,Vector3.ZERO,0.13 if label=="Thigh" else 0.095,1.0,coat if label in ["Thigh","Upper","Fore"] else leather)
            segment.name = label+suffix
        var hand := F.sphere(root,Vector3.ZERO,Vector3(0.18,0.17,0.22),skin)
        hand.name = "Hand"+suffix
        var cuff := F.cylinder(root,Vector3.ZERO,0.115,0.075,Color("#626970"))
        cuff.name = "Cuff"+suffix
        var boot := F.box(root,Vector3.ZERO,Vector3(0.23,0.12,0.35),leather)
        boot.name = "Boot"+suffix
    F.sphere(head, Vector3(0, -0.005, -0.21), Vector3(0.075, 0.105, 0.085), skin)
    F.box(head, Vector3(0, -0.078, -0.182), Vector3(0.105, 0.016, 0.023), Color("#754c42"))
    F.box(root, Vector3(0, 0.36, 0.245), Vector3(0.69, 0.68, 0.065), Color("#24232c"))
    for suffix in ["L","R"]:
        for i in range(8):
            var ring := TorusMesh.new()
            ring.inner_radius = 0.035
            ring.outer_radius = 0.058
            var piece := F.part(root,ring,Vector3.ZERO,Color("#737a80"),0.75)
            piece.name = "Link"+suffix+str(i)
    _pose(root,0.0,0.0,0.0)
    return root

static func _segment(root: Node3D, name: String, a: Vector3, b: Vector3) -> void:
    var segment := root.get_node(name) as Node3D
    segment.position = (a+b)*0.5
    segment.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
    segment.scale = Vector3(1,a.distance_to(b),1)

static func _pose(root: Node3D, rise: float, spread: float, broken: float) -> void:
    root.position = Vector3(-0.26,lerpf(1.136,1.48,rise),lerpf(0.45,1.15,rise))
    for side_value in [-1.0,1.0]:
        var side: float = float(side_value)
        var suffix := "L" if side<0 else "R"
        var hip := Vector3(side*0.20,0.07,0)
        var knee := Vector3(side*0.23,lerpf(-0.08,-0.45,rise),lerpf(-0.50,-0.12,rise))
        var ankle := Vector3(side*0.23,0.52-root.position.y,lerpf(-0.60,-0.06,rise))
        _segment(root,"Thigh"+suffix,hip,knee)
        _segment(root,"Shin"+suffix,knee,ankle)
        (root.get_node("Boot"+suffix) as Node3D).position = ankle+Vector3(0,-0.015,-0.10)
        var shoulder := Vector3(side*0.36,0.65,0)
        var elbow := Vector3(side*lerpf(0.43,0.72,spread),lerpf(0.31,0.68,spread),-0.02)
        var wrist := Vector3(side*lerpf(0.45,1.06,spread),lerpf(0.16,0.66,spread),-0.03)
        _segment(root,"Upper"+suffix,shoulder,elbow)
        _segment(root,"Fore"+suffix,elbow,wrist)
        (root.get_node("Hand"+suffix) as Node3D).position = wrist
        var cuff := root.get_node("Cuff"+suffix) as Node3D
        cuff.position = wrist.lerp(elbow,0.15)
        cuff.quaternion = Quaternion(Vector3.UP,(elbow-wrist).normalized())
        var anchor_world := Vector3(-0.26-side*0.47,1.26,-0.45)
        var anchor := root.to_local(anchor_world) if root.is_inside_tree() else Vector3(side*0.47,0.124,0.32)
        for i in range(8):
            var link := root.get_node("Link"+suffix+str(i)) as Node3D
            var f := float(i)/7.0
            var pos := cuff.position.lerp(anchor,f)
            pos.y -= sin(f*PI)*0.02*(1.0-spread)
            if broken<=0.0:
                pos.y = maxf(pos.y,1.24-root.position.y)
            if broken>0.0:
                pos += Vector3(side*broken*0.12,-broken*(0.2+0.55*f),-broken*0.14)
            link.position = pos
            link.rotation.x = PI*0.5 if i%2==0 else 0.0
            link.visible = broken<0.7 or i<3

static func sample(world: Node3D, shot: int, t: float) -> void:
    var root := world.get_node("SeatedLoki") as Node3D
    var rise := clampf(t*4.0,0.0,1.0) if shot==3 else 0.0
    var spread := clampf((t-0.25)*4.0,0.0,1.0) if shot==3 else 0.0
    var broken := clampf((t-0.50)*4.0,0.0,1.0) if shot==3 else 0.0
    _pose(root,rise,spread,broken)
    var head := root.get_node("Head") as Node3D
    head.rotation.x = lerpf(-0.20,0.03,t) if shot==2 else (-0.20 if shot<2 else 0.03)
    (world.get_node("Portents") as Node3D).visible = true

static func frame_camera(camera: Camera3D, seconds: float) -> void:
    var starts: Array[float] = [0.0,4.0,8.0,12.0]
    var lengths: Array[float] = [4.0,4.0,4.0,8.0]
    var positions: Array[Vector3] = [Vector3(1.5,2.0,4.0),Vector3(0.9,1.55,2.0),Vector3(0.65,2.3,2.15),Vector3(-1.6,2.2,4.6)]
    var ends: Array[Vector3] = [Vector3(1.2,1.85,3.5),Vector3(0.7,1.52,1.75),Vector3(0.5,2.25,1.9),Vector3(-1.0,4.0,18.0)]
    var targets: Array[Vector3] = [Vector3(-0.26,1.65,0.45),Vector3(-0.26,1.24,0.45),Vector3(-0.26,2.15,0.45),Vector3(-0.26,1.95,0.8)]
    var index := 0
    for i in range(starts.size()):
        if seconds>=starts[i]:
            index=i
    var t := clampf((seconds-starts[index])/lengths[index],0,1)
    t=t*t*(3.0-2.0*t)
    var first: Array[float] = [55.0,35.0,35.0,55.0]
    var last: Array[float] = [45.0,35.0,35.0,80.0]
    camera.fov=lerpf(first[index],last[index],t)
    camera.position=positions[index].lerp(ends[index],t)
    camera.look_at(targets[index])
