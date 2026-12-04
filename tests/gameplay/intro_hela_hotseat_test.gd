extends SceneTree
# Run with Godot 4.5.1 in an isolated project copy.
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(condition: bool, message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)

func _run() -> void:
    var scene := load("res://main.tscn") as PackedScene
    var game = scene.instantiate()
    game.play_intro_on_start = false
    root.add_child(game)
    game.set_process(false)
    game.hela_manual.button_pressed = false
    check(not game.game_started, "No automatic Chaos turn before selecting a mode")
    game._process(2.0)
    check(not game.attack_phase, "AI must wait until explicit new game")
    game.mode_picker.select(1)
    game.mode_picker.item_selected.emit(1)
    game.new_game()
    var before := JSON.stringify(game.pieces)
    game._process(2.0)
    check(not game.solo and not game.attack_phase and before == JSON.stringify(game.pieces), "Hotseat: AI did not move Chaos")
    check(not game.button_end.disabled, "Hotseat: Chaos can end phase")
    var loki_index: int = -1
    for i in range(game.pieces.size()):
        if game.pieces[i].label == "Loki":
            loki_index = i
    check(loki_index >= 0, "Loki present")
    if loki_index >= 0:
        var start: Vector2i = game._pos(game.pieces[loki_index])
        var options: Array[Vector2i] = game._movement_cells(loki_index)
        check(not options.is_empty(), "Human Chaos has legal movement")
        if not options.is_empty():
            game._click_board(start)
            game._click_board(options[0])
            check(game._pos(game.pieces[loki_index]) == options[0], "Human Chaos movement works")
    game.end_turn()
    check(game.current_side == 1 and game.attack_phase, "Chaos attack phase")
    game.end_turn()
    check(game.current_side == 0 and not game.attack_phase, "Asgard movement phase")
    game.end_turn()
    check(game.current_side == 0 and game.attack_phase, "Asgard attack phase")
    game.end_turn()
    check(game.hela_active and game.turn_number == 1, "Hela phase before round increment")
    for step in range(3):
        game._process(1.0)
        check(game.hela_steps == step + 1, "Hela automatically makes step %d" % (step+1))
    game._process(1.0)
    check(game.bridge_active and game.turn_number == 1, "Bridge after Hela")
    for i in range(2):
        for cell in game._bridge_cells():
            if game._occupied(cell) < 0:
                game._collapse_bridge(cell)
                break
    check(not game.hela_active and game.current_side == 1 and not game.attack_phase and game.turn_number == 2, "Next Chaos round after bridge")
    game.pieces.clear()
    game.hela_home = Vector2i(8,5)
    game._add_piece("Hela", 2, 0, Vector2i(0,0))
    game._add_piece("Loki", 1, 4, Vector2i(1,0))
    game._add_piece("Yggdrasill", 0, 4, Vector2i(0,1))
    game._add_piece("Thor", 0, 5, game.hela_home + Vector2i(1,0))
    game._add_piece("Garm", 1, 4, Vector2i(0,0))
    game._add_piece("Odin", 0, 4, game.hela_home)
    check(not game._hela_die_allowed(Vector2i(0,0),2), "Hela may not enter Loki")
    check(not game._hela_die_allowed(Vector2i(0,0),3), "Hela may not enter Yggdrasill")
    check(game._hela_destination(Vector2i(0,0),5) == game.hela_home, "Off-board direction returns Hela home")
    game._start_hela_phase()
    check(game._occupied(game.hela_home) == -1, "Home is lethal even when Hela absent")
    check(game._occupied(Vector2i(1,0)) >= 0 and game._occupied(Vector2i(0,1)) >= 0, "Protected units survive adjacency")
    game.hela_pending_roll = 5
    game._resolve_hela_roll(0)
    check(game._pos(game._hela_piece()) == game.hela_home, "Hela returns home")
    check(game._occupied(game.hela_home + Vector2i(1,0)) == -1, "Adjacent unit eliminated")
    game.hela_pending_roll = 2
    game._resolve_hela_roll(1)
    check(game.hela_modified and game.hela_steps == 2, "One Chaos adjustment accepted")
    game.hela_pending_roll = 2
    game._resolve_hela_roll(-1)
    check(game.hela_steps == 2 and game.hela_pending_roll == 2, "Second adjustment rejected")
    game._resolve_hela_roll(0)
    game._process(1.0)
    for i in range(2):
        game._collapse_bridge(game._bridge_cells()[0])
    # Switching from solo to hotseat before the scheduled AI phase cancels AI.
    game.mode_picker.select(0)
    game.mode_picker.item_selected.emit(0)
    game.new_game()
    game._process(0.1)
    game.mode_picker.select(1)
    game.mode_picker.item_selected.emit(1)
    var pending_before := JSON.stringify(game.pieces)
    game._process(2.0)
    check(not game.attack_phase and pending_before == JSON.stringify(game.pieces), "Switching to hotseat cancels pending AI")
    game.mode_picker.select(0)
    game.mode_picker.item_selected.emit(0)
    game.new_game()
    game._process(1.0)
    check(game.solo and game.attack_phase, "Solo Chaos AI still functions")
    game.free()
    var intro_game = scene.instantiate()
    root.add_child(intro_game)
    intro_game.set_process(false)
    check(intro_game.intro_active and not intro_game.control_panel.visible, "Board controls hidden during intro")
    var intro = null
    for child in intro_game.get_children():
        if child.get_script() != null and child.get_script().resource_path == "res://scripts/intro.gd":
            intro = child
            break
    check(intro != null, "Intro instance exists")
    if intro != null:
        await create_timer(0.7).timeout
        check(intro.modulate.a == 1.0, "Intro root remains opaque")
        intro._next_page()
        await create_timer(1.2).timeout
        check(intro.page == 1 and intro.modulate.a == 1.0 and intro_game.intro_active, "Transition does not expose gameplay")
        for page in range(1,6):
            intro.page = page
            intro._scene()
            check(intro.camera.position.z < 0.0, "Front camera shot %d" % page)
            if page != 3:
                for actor in intro.actors:
                    var toward := Vector3(intro.camera.position.x-actor.position.x,0,intro.camera.position.z-actor.position.z).normalized()
                    check((-actor.global_transform.basis.z.normalized()).dot(toward) > 0.95, "Actor faces camera in scene %d" % page)
            await process_frame
        intro.queue_free()
        await process_frame
        await process_frame
        check(not intro_game.intro_active and intro_game.control_panel.visible, "Board revealed only after intro finishes")
        check(not intro_game.game_started, "AI still awaits mode selection")
    intro_game.free()
    if failures == 0:
        print("PASS intro, Hela and hotseat regression")
    else:
        print("FAIL: %d checks" % failures)
    quit(0 if failures == 0 else 1)
