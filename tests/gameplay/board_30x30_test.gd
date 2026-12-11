extends SceneTree
const Data = preload("res://scripts/board_30x30.gd")

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var errors := 0
    var old_cells := {}
    var new_cells := {}
    if Data.COLS != 30 or Data.ROWS != 30 or Data.TERRAIN_ROWS.size() != 30:
        push_error("Expected 30 x 30")
        quit(1)
        return
    for r in range(Data.ROWS):
        if Data.TERRAIN_ROWS[r].length() != 30:
            errors += 1
        for q in range(Data.COLS):
            var cell := Vector2i(q, r)
            var source := Data.source_cell(cell)
            old_cells[source] = true
            new_cells[cell] = true
            if Data.terrain(cell) != str(Data.TYPES[Data.SOURCE_TERRAIN[source.y].substr(source.x, 1)]):
                errors += 1
    if old_cells.size() != 176 or new_cells.size() != 900:
        errors += 1
    var board = (load("res://main.tscn") as PackedScene).instantiate()
    root.add_child(board)
    board.solo = false
    var positions := {}
    for p in board.pieces:
        var cell := Vector2i(int(p.q), int(p.r))
        if not Data.valid(cell) or positions.has(cell):
            errors += 1
        positions[cell] = true
    if positions.size() != 14:
        errors += 1
    for cell in new_cells:
        if board._hex_at(board._center(cell)) != cell:
            errors += 1
    if board._hex_at(Vector2(-100, -100)) != Vector2i(-1, -1):
        errors += 1
    # Godot and Unreal use the same portable terrain snapshot.
    var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://unreal/migration/board_30x30.json"))
    if not raw is Dictionary or raw.get("terrain_rows") != Data.TERRAIN_ROWS:
        errors += 1
    board.queue_free()
    print("BOARD_30X30 cells=", new_cells.size(), " source_cells=", old_cells.size(), " starts=", positions.size(), " errors=", errors)
    quit(1 if errors else 0)
