extends RefCounted
const F = preload("res://scripts/character_factory.gd")
const TREE_MODEL := "res://assets/packs/default/terrain/trees/trees.glb"
const ROCK_MODEL := "res://assets/packs/default/terrain/rocks/rocks.glb"
const COUNTER_MODEL := "res://assets/packs/default/board/counters/counter.glb"

static func counter(label: String, strength: int, team: int) -> Node3D:
    var root := Node3D.new()
    var color := Color("#5488ba") if team == 0 else Color("#bc8d48")
    if team == 2:
        color = Color("#bc9cc7")
    var model: PackedScene
    if ResourceLoader.exists(COUNTER_MODEL, "PackedScene"):
        model = load(COUNTER_MODEL) as PackedScene
    if model != null:
        var visual := model.instantiate()
        root.add_child(visual)
        for node in visual.find_children("*", "MeshInstance3D", true, false):
            var mesh := node as MeshInstance3D
            var wood := mesh.get_active_material(0) as BaseMaterial3D
            if wood != null:
                var tinted := wood.duplicate() as BaseMaterial3D
                tinted.albedo_color = color
                mesh.set_surface_override_material(0, tinted)
    else:
        F.box(root, Vector3(0, 0.06, 0), Vector3(1.25, 0.12, 1.25), color)
        F.box(root, Vector3(0, 0.13, 0), Vector3(1.12, 0.025, 1.12), color.lightened(0.2))
    var text := Label3D.new()
    root.add_child(text)
    text.text = label+"\n"+(str(strength) if strength>=0 else "—")
    text.font_size = 48
    text.pixel_size = 0.006
    text.rotation.x = -PI/2
    text.position.y = 0.15
    return root

static func _place_tree(parent: Node3D, model: PackedScene, position: Vector3, height: float, yaw: float) -> bool:
    if model == null:
        return false
    var tree := model.instantiate() as Node3D
    var near_mesh := tree.get_node_or_null("TreeNear") as MeshInstance3D
    var mid_mesh := tree.get_node_or_null("TreeMid") as MeshInstance3D
    var far_mesh := tree.get_node_or_null("TreeFar") as MeshInstance3D
    if near_mesh == null or mid_mesh == null or far_mesh == null:
        tree.free()
        return false
    near_mesh.visibility_range_end = 8.0
    mid_mesh.visibility_range_begin = 8.0
    mid_mesh.visibility_range_end = 15.0
    far_mesh.visibility_range_begin = 15.0
    var model_scale := height / 3.6
    tree.scale = Vector3.ONE * model_scale
    tree.rotation.y = yaw

    var trunk := StaticBody3D.new()
    trunk.name = "Spruce"
    trunk.position = position
    var proxy := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = 0.12 * model_scale
    shape.height = 1.2 * model_scale
    proxy.shape = shape
    proxy.position.y = shape.height * 0.5
    trunk.add_child(proxy)
    trunk.add_child(tree)
    parent.add_child(trunk)
    return true

static func terrain(parent: Node3D, kind: String) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 1982
    var color := Color("#655d4d")
    match kind:
        "las": color = Color("#354c30")
        "lodowiec": color = Color("#b4dce8")
        "rzeka": color = Color("#456e86")
        "wzgorza": color = Color("#82745a")
        "most": color = Color("#987248")
    var floor_body := StaticBody3D.new()
    parent.add_child(floor_body)
    F.box(floor_body,Vector3(0,-0.2,0),Vector3(18,0.4,14),color)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(18,0.4,14)
    collision.shape = shape
    collision.position.y = -0.2
    floor_body.add_child(collision)
    var tree_model: PackedScene
    if kind == "las" and ResourceLoader.exists(TREE_MODEL, "PackedScene"):
        tree_model = load(TREE_MODEL) as PackedScene
    var rock_model: PackedScene
    if kind in ["lodowiec", "wzgorza"] and ResourceLoader.exists(ROCK_MODEL, "PackedScene"):
        rock_model = load(ROCK_MODEL) as PackedScene
    var rock_collision: ConvexPolygonShape3D
    for i in range(24):
        var x := rng.randf_range(-8,8)
        var z := rng.randf_range(3,6)*(-1 if i%2==0 else 1)
        if kind=="las":
            var height := rng.randf_range(2.4,4.2)
            if _place_tree(parent, tree_model, Vector3(x, 0, z), height, float(i) * 2.399963):
                continue
            F.cylinder(parent,Vector3(x,height*0.5,z),0.15,height,Color("#49382a"))
            for j in range(3):
                var cone := CylinderMesh.new()
                cone.top_radius = 0.0
                cone.bottom_radius = 0.95-float(j)*0.18
                cone.height = 1.65
                F.part(parent,cone,Vector3(x,height*0.55+float(j)*0.65,z),Color("#28452e"))
        elif kind in ["lodowiec","wzgorza"]:
            var width := rng.randf_range(0.8, 2.1)
            var height := rng.randf_range(0.5, 1.6)
            var yaw := rng.randf_range(0, TAU)
            var rock := rock_model.instantiate() as Node3D if rock_model != null else null
            var near_mesh := rock.get_node_or_null("RockNear") as MeshInstance3D if rock != null else null
            var mid_mesh := rock.get_node_or_null("RockMid") as MeshInstance3D if rock != null else null
            var far_mesh := rock.get_node_or_null("RockFar") as MeshInstance3D if rock != null else null
            if near_mesh == null or mid_mesh == null or far_mesh == null:
                if rock != null:
                    rock.free()
                var fallback := F.sphere(parent, Vector3(x, 0.25, z), Vector3(width, height, 1.2), color.lightened(0.15))
                fallback.rotation.y = yaw
                continue
            near_mesh.visibility_range_end = 12.0
            mid_mesh.visibility_range_begin = 12.0
            mid_mesh.visibility_range_end = 24.0
            far_mesh.visibility_range_begin = 24.0
            if rock_collision == null:
                rock_collision = far_mesh.mesh.create_convex_shape(true, true)
            rock.position = Vector3(x, 0.0, z)
            rock.rotation.y = yaw
            var size := width / 2.8
            rock.scale = Vector3(size, size * lerpf(0.85, 1.15, (height - 0.5) / 1.1), size)
            var body := StaticBody3D.new()
            var proxy := CollisionShape3D.new()
            var points := PackedVector3Array()
            for point in rock_collision.points:
                points.append(rock.scale * (far_mesh.transform * point))
            var shape_for_rock := ConvexPolygonShape3D.new()
            shape_for_rock.points = points
            proxy.shape = shape_for_rock
            body.position = rock.position
            body.rotation = rock.rotation
            body.add_child(proxy)
            parent.add_child(body)
            parent.add_child(rock)
        elif kind=="rownina":
            for j in range(3):
                var grass := F.box(parent,Vector3(x+float(j)*0.1,0.12,z),Vector3(0.035,0.24,0.035),Color("#697b42"))
                grass.rotation.z = rng.randf_range(-0.3,0.3)
    if kind=="most":
        for i in range(18):
            F.box(parent,Vector3(float(i)-8.5,0.03,0),Vector3(0.96,0.12,4),color.lightened(float(i%3)*0.07))
    if kind=="rzeka":
        for i in range(12):
            F.sphere(parent,Vector3(-8+float(i)*1.4,0.05,2.5),Vector3(1.0,0.3,0.7),Color("#777a73"))
