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
    var bench := Node3D.new()
    bench.name = "Bench"
    set_root.add_child(bench)
    bench.position = Vector3(0, 0, 0.78)
    var wood := Color("#4b392b")
    for i in range(3):
        F.box(bench, Vector3(0, BENCH_TOP - 0.055, (i - 1) * 0.20), Vector3(1.68, 0.11, 0.19), wood.lightened(i * 0.035))
    for x in [-0.62, 0.62]:
        F.box(bench, Vector3(x, 0.65, 0), Vector3(0.18, 0.38, 0.49), wood.darkened(0.22))
    F.box(bench, Vector3(0, 0.65, 0), Vector3(1.36, 0.14, 0.14), wood.darkened(0.1))
    var loki := _seated_loki()
    set_root.add_child(loki)
    loki.position = Vector3(0, BENCH_TOP, 0.78)
    # Character factory's face convention is -Z; turn it toward the prison entrance (+Z).
    loki.rotation.y = PI
    var rocks := Node3D.new()
    rocks.name = "RockEnclosure"
    set_root.add_child(rocks)
    var trees := Node3D.new()
    trees.name = "ForestEnclosure"
    set_root.add_child(trees)
    var rock_scene := _load_scene(ROCK)
    var tree_scene := _load_scene(TREE)
    var rocks_at: Array[Vector3] = [Vector3(-4.2,0,-1.7), Vector3(4.4,0,-2.0), Vector3(-3.9,0,2.7), Vector3(4.1,0,2.7), Vector3(-5.3,0,-4), Vector3(5.1,0,-4)]
    for i in range(rocks_at.size()):
        _terrain_prop(rocks, rock_scene, rocks_at[i], 1.2 + 0.12 * (i % 3), i * 1.1, false)
    for i in range(18):
        var side := -1.0 if i % 2 == 0 else 1.0
        var row := floori(float(i) / 2.0)
        var position := Vector3(side * (5.0 + 0.8 * (i % 3)), 0, -6.5 + float(row) * 1.35)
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

static func _terrain_prop(parent: Node3D, packed: PackedScene, pos: Vector3, factor: float, yaw: float, tree: bool) -> void:
    var prop: Node3D
    if packed != null:
        var instance := packed.instantiate()
        if instance is Node3D:
            prop = instance as Node3D
        else:
            instance.free()
    var prefix := "Tree" if tree else "Rock"
    if prop != null:
        if prop.get_node_or_null(prefix + "Near") == null or prop.get_node_or_null(prefix + "Mid") == null or prop.get_node_or_null(prefix + "Far") == null:
            prop.free()
            prop = null
    if prop == null:
        prop = Node3D.new()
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
        var near := prop.get_node(prefix + "Near") as MeshInstance3D
        var mid := prop.get_node(prefix + "Mid") as MeshInstance3D
        var far := prop.get_node(prefix + "Far") as MeshInstance3D
        near.visibility_range_end = 8.0 if tree else 12.0
        mid.visibility_range_begin = near.visibility_range_end
        mid.visibility_range_end = 15.0 if tree else 24.0
        far.visibility_range_begin = mid.visibility_range_end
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
        var hip := Vector3(side * 0.20, 0.10, 0)
        var knee := Vector3(side * 0.23, -0.045, -0.48)
        var ankle := Vector3(side * 0.23, -0.38, -0.50)
        _limb(root, hip, knee, 0.14, coat)
        F.sphere(root, knee, Vector3(0.28, 0.25, 0.26), coat)
        _limb(root, knee, ankle, 0.105, leather)
        F.box(root, Vector3(side * 0.23, -0.42, -0.61), Vector3(0.23, 0.12, 0.35), leather)
        var shoulder := Vector3(side * 0.36, 0.65, 0)
        var elbow := Vector3(side * 0.41, 0.31, -0.08)
        var wrist := Vector3(side * 0.22, 0.10, -0.40)
        _limb(root, shoulder, elbow, 0.11, coat)
        _limb(root, elbow, wrist, 0.095, coat)
        F.sphere(root, wrist, Vector3(0.18, 0.16, 0.22), skin)
        var cuff := F.cylinder(root, wrist + Vector3(0, 0.035, 0.045), 0.115, 0.075, Color("#626970"))
        cuff.quaternion = Quaternion(Vector3.UP, (elbow - wrist).normalized())
    F.sphere(head, Vector3(0, -0.005, -0.21), Vector3(0.075, 0.105, 0.085), skin)
    F.box(head, Vector3(0, -0.078, -0.182), Vector3(0.105, 0.016, 0.023), Color("#754c42"))
    F.box(root, Vector3(0, 0.36, 0.245), Vector3(0.69, 0.68, 0.065), Color("#24232c"))
    # Intro-only visual links between the two cuffs; no physics or gameplay changes.
    var wrist_chain := Node3D.new()
    wrist_chain.name = "WristChain"
    root.add_child(wrist_chain)
    for i in range(7):
        var ring := TorusMesh.new()
        ring.inner_radius = 0.024
        ring.outer_radius = 0.046
        var piece := F.part(wrist_chain, ring, Vector3(-0.19 + i * 0.063, 0.085 - sin(float(i) * PI / 6.0) * 0.055, -0.455), Color("#737a80"), 0.75)
        piece.rotation.z = PI / 2.0 if i % 2 == 0 else 0.0
    return root

static func frame_camera(camera: Camera3D, seconds: float) -> void:
    # Each shot is a deliberate cut with a restrained dolly. No full orbit.
    var starts: Array[float] = [0.0, 3.0, 5.5, 9.0]
    var lengths: Array[float] = [3.0, 2.5, 3.5, 3.0]
    var positions: Array[Vector3] = [Vector3(1.95, 1.85, 4.0), Vector3(1.0, 1.48, 2.65), Vector3(0.88, 2.04, 2.65), Vector3(-1.75, 2.1, 4.0)]
    var ends: Array[Vector3] = [Vector3(1.55, 1.72, 3.5), Vector3(0.82, 1.40, 2.40), Vector3(0.65, 1.98, 2.35), Vector3(-2.10, 2.2, 4.6)]
    var targets: Array[Vector3] = [Vector3(0, 1.42, 0.85), Vector3(0, 1.10, 1.10), Vector3(0, 1.95, 0.80), Vector3(0, 1.55, 0.7)]
    var fovs: Array[float] = [57.0, 43.0, 38.0, 65.0]
    var index := 0
    for i in range(starts.size()):
        if seconds >= starts[i]:
            index = i
    var t := clampf((seconds - starts[index]) / lengths[index], 0.0, 1.0)
    t = t * t * (3.0 - 2.0 * t)
    camera.fov = fovs[index]
    camera.position = positions[index].lerp(ends[index], t)
    camera.look_at(targets[index])
