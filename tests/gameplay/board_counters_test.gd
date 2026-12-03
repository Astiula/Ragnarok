extends SceneTree

const PATH := "res://assets/packs/default/board/counters/"
const WorldObjects = preload("res://scripts/world_objects.gd")

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func run() -> void:
    var roster: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tsr_roster.json"))
    var inventory := (load(PATH + "inventory.tscn") as PackedScene).instantiate()
    var offsets := {"asgard": 0, "chaos": 0}
    for unit in roster.units:
        var group: Node = inventory.get_node(str(unit.sheet_group).capitalize())
        for copy in range(1, int(unit.count) + 1):
            var item := group.get_child(offsets[unit.sheet_group])
            offsets[unit.sheet_group] += 1
            var expected_label := str(unit.name)
            if unit.strength != null:
                expected_label += "\n%d" % int(unit.strength)
            check(item.get_meta("roster_name") == unit.name, "Roster name")
            check(item.get_meta("sheet_group") == unit.sheet_group, "Sheet group")
            check(item.get_meta("sheet_copy") == copy, "Roster multiplicity")
            check((item.get_node("Print") as Label3D).text == expected_label, "Printed counter label")
    for group in offsets:
        check(inventory.get_node(group.capitalize()).get_child_count() == offsets[group], "No extra counters")
    inventory.free()

    var token := WorldObjects.counter("Thor", 5, 0)
    var visual := token.get_child(0)
    var mesh := visual.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
    var material := mesh.get_active_material(0) as BaseMaterial3D
    check((mesh.mesh as ArrayMesh).surface_get_array_len(0) > 0, "Imported counter geometry")
    check(mesh.get_aabb().size.is_equal_approx(Vector3(1.25, 0.135, 1.25)), "Metric counter scale")
    for texture in [material.albedo_texture, material.roughness_texture, material.normal_texture]:
        check(texture != null and texture.get_size() == Vector2(512, 512), "Embedded counter PBR map")
    var proxy := load(PATH + "counter_collision.tres") as BoxShape3D
    check(proxy.size.is_equal_approx(mesh.get_aabb().size), "Collision proxy covers the mesh")
    token.free()

    var board = load("res://main.tscn").instantiate()
    root.add_child(board)
    await process_frame
    check(board.counter_top != null and board.counter_top.get_size() == Vector2(256, 256), "Board loaded counter artwork")
    check(board.pieces.size() == 14, "Original playable setup")
    board.solo = false
    board.current_side = 0
    var odin := Vector2i(1, 7)
    var click := InputEventMouseButton.new()
    click.button_index = MOUSE_BUTTON_LEFT
    click.pressed = true
    click.position = board._center(odin)
    board._input(click)
    check(board.chosen == 0, "Counter selection uses original hex input")
    var movement: Array[Vector2i] = board._movement_cells(0)
    check(not movement.is_empty(), "Odin has a legal move")
    if not movement.is_empty():
        click.position = board._center(movement[0])
        board._input(click)
        check(board._occupied(movement[0]) == 0 and board.pieces[0].acted, "Counter follows legal board movement")
    board.queue_free()
    await process_frame
    if failures == 0:
        print("Counter inventory, imported assets and playable board checks passed")
    quit(1 if failures else 0)
