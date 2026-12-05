extends SceneTree

const Intro = preload("res://scripts/intro.gd")

var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func capture_marker_frame(phase: String) -> void:
    if DisplayServer.get_name() == "headless":
        return
    await process_frame
    await RenderingServer.frame_post_draw
    var frame := root.get_texture().get_image()
    check(not frame.is_empty(), "Board with active markers rendered")
    if not frame.is_empty():
        check(frame.save_png("res://ability_markers_%s.png" % phase) == OK, "Saved marker screenshot")

func run() -> void:
    var board = (load("res://main.tscn") as PackedScene).instantiate()
    root.add_child(board)
    for child in board.get_children():
        if child.get_script() == Intro:
            child.queue_free()
    await process_frame
    board.solo = false
    board.pieces.clear()
    board._add_piece("Uller", 1, 3, Vector2i(4, 4))
    board._add_piece("Odin", 0, 4, Vector2i(6, 4))
    board._add_piece("Thor", 0, 5, Vector2i(7, 4))
    board._add_piece("Hela", 2, 0, Vector2i(5, 4))
    var markers = board.ability_markers
    if markers == null:
        check(false, "Board failed to instantiate the marker scene")
        quit(1)
        return
    check(not markers.visible, "Markers start hidden")
    board._click_board(Vector2i(4, 4))
    check(markers.visible and markers.selection == board._center(Vector2i(4, 4)), "Selection follows clicked unit")
    var expected_moves := PackedVector2Array()
    for cell in board._movement_cells(0):
        expected_moves.append(board._center(cell))
    check(not expected_moves.is_empty() and markers.moves == expected_moves, "Movement shows exactly the legal cells")
    check(markers.targets.is_empty(), "Movement phase hides attack markers")
    await capture_marker_frame("movement")
    board.end_turn()
    check(not markers.visible, "Advancing the phase clears selection")
    board._click_board(Vector2i(4, 4))
    check(markers.moves.is_empty(), "Attack phase hides movement markers")
    check(markers.targets == PackedVector2Array([board._center(Vector2i(6, 4))]), "Advanced range includes only the eligible enemy")
    board.advanced = false
    board._refresh()
    check(markers.targets.is_empty(), "Basic range excludes the distant enemy")
    board.advanced = true
    board._refresh()
    await capture_marker_frame("attack")
    board.new_game()
    check(not markers.visible, "Reset clears selection")
    board.queue_free()
    await process_frame
    if failures == 0:
        print("Ability markers passed")
    quit(1 if failures else 0)
