extends SceneTree

const Battle = preload("res://scripts/battle_view.gd")
const Die = preload("res://scripts/battle_die.gd")
const Rules = preload("res://scripts/encore_rules.gd")

var failures: Array[String] = []

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> void:
    if not condition:
        failures.append(message)
        push_error(message)

func run() -> void:
    var geometry := Node3D.new()
    root.add_child(geometry)
    var model := Die.MODEL.instantiate()
    geometry.add_child(model)
    var mesh_instance := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
    var dark_points := PackedVector3Array()
    for i in mesh_instance.mesh.get_surface_count():
        var material := mesh_instance.mesh.surface_get_material(i) as StandardMaterial3D
        check(material.albedo_texture.get_size() == Vector2(1024, 1024), "Embedded texture size")
        if material.resource_name.begins_with("die_pips"):
            var local_points: PackedVector3Array = mesh_instance.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
            for point in local_points:
                dark_points.append(mesh_instance.to_global(point))
    for i in range(6):
        var normal: Vector3 = Die.FACES[i]
        var centers := {}
        for point in dark_points:
            var depth := point.dot(normal)
            if is_equal_approx(depth, 0.325 * 0.9425):
                centers[(point - normal * depth).snapped(Vector3.ONE * 0.1625)] = true
        check(centers.size() == i + 1, "GLB face %d has %d recessed pips" % [i + 1, centers.size()])
    geometry.queue_free()

    var battles: Array[Control] = []
    var dice: Array[RigidBody3D] = []
    var contact_counts := {}
    for roll in range(1, 7):
        var battle := Battle.new()
        root.add_child(battle)
        var result := Rules.outcome(1, roll, "Loki", false)
        battle.play({"label": "Thor", "team": 0, "roll": roll, "result": result},
                    {"label": "Loki", "team": 1}, result == "BP")
        var die := battle.find_child("BattleDie", true, false) as RigidBody3D
        check(die != null, "Combat must instantiate die")
        die.body_entered.connect(func(body: Node):
            if body is StaticBody3D:
                contact_counts[roll] = contact_counts.get(roll, 0) + 1)
        battles.append(battle)
        dice.append(die)

    await create_timer(0.74).timeout
    for i in range(6):
        var die := dice[i]
        check(not die.freeze and die.position.x > -0.3, "Rigid-body movement for roll %d" % (i + 1))
        check(contact_counts.has(i + 1), "Floor impact for roll %d" % (i + 1))

    await create_timer(0.70).timeout
    for i in range(6):
        var die := dice[i]
        var roll := i + 1
        check(die.freeze and absf(die.position.y - 0.325) < 0.001, "Die sits on floor after roll %d" % roll)
        check((die.basis * Die.FACES[i]).dot(Vector3.UP) > 0.999, "Top face agrees with roll %d" % roll)
        var expected := "K6: %d | %s" % [roll, Rules.outcome(1, roll, "Loki", false)]
        var displayed := false
        for child in battles[i].get_children():
            if child is Label and child.text == expected and child.visible:
                displayed = true
        check(displayed, "Visible battle label agrees with rules for roll %d" % roll)
        battles[i].queue_free()
    await process_frame
    print("board/die: six imported faces, 21 pips, two 1024 textures, six physical impacts and six rules-driven landings checked")
    quit(0 if failures.is_empty() else 1)
