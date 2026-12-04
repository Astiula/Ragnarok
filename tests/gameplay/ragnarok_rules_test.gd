extends SceneTree
var failures := 0
var game
const Rules = preload("res://scripts/encore_rules.gd")

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func unit(label: String) -> Dictionary:
    for p in game.pieces:
        if p.label == label:
            return p
    return {}

func reset_board() -> void:
    game.pieces.clear()
    game.collapsed.clear()
    game.attackers.clear()
    game.retreat_queue.clear()
    game.storm_target = {}
    game.game_over = false
    game.winner = -1
    game.current_side = 0
    game.attack_phase = false
    game.hela_active = false
    game.bridge_active = false
    game.setup_active = false
    game.advanced = false
    game.command_points[0] = 5
    game.command_points[1] = 5
    game.pool_amount = 0
    game.pool_queue.clear()
    game.pending_retreat.clear()
    game.turn_number = 1
    game.hela_home = Vector2i(8,5)

func _run() -> void:
    game = (load("res://main.tscn") as PackedScene).instantiate()
    game.play_intro_on_start = false
    root.add_child(game)
    game.set_process(false)
    game.mode_picker.select(1)
    game.hela_manual.button_pressed = false
    for i in range(50):
        game.new_game()
        check(game.pieces.size() == 40,"40 pieces plus storm marker")
        check(game._distance(game.hela_home,game.heimdall_home) >= 2,"Start distance >= 2")
        var occupied: Array[Vector2i] = []
        var counts := [0,0,0]
        var bridge := 0
        var ice := 0
        for p in game.pieces:
            var pos: Vector2i = game._pos(p)
            check(game._valid_cell(pos) and pos not in occupied,"Unique legal start")
            occupied.append(pos)
            counts[int(p.team)] += 1
            if int(p.team) == 1:
                if p.label in ["Thyrm","Lodowy gigant"]:
                    check(game._terrain(pos) == "lodowiec","Ice army starts on glacier")
                    ice += 1
                else:
                    check(game._is_bridge(pos),"Chaos starts on bridge")
                    bridge += 1
            if int(p.team) == 0 and p.label != "Heimdall":
                check(game._west(pos),"Asgard west of river")
        check(counts == [21,18,1] and bridge == 11 and ice == 7,"Roster counts")
    for cell in game._bridge_cells():
        for neighbor in game._neighbors(cell):
            if game._valid_cell(neighbor) and not game._is_bridge(neighbor):
                check(neighbor == game.CONNECTOR,"Single bridge connector")
    check(game._bridge_cells().size() == 16,"Bridge capacity")
    game.end_turn()
    game.end_turn()
    game.end_turn()
    game.end_turn()
    check(game.hela_active,"Hela after Asgard attack")
    for i in range(3):
        game._process(1.0)
        check(game.hela_steps == i+1,"Three Hela steps")
    game._process(1.0)
    check(game.bridge_active and game.turn_number == 1,"Bridge before next round")
    var empties: Array[Vector2i] = []
    for cell in game._bridge_cells():
        if game._occupied(cell) < 0:
            empties.append(cell)
    check(empties.size() >= 2,"Bridge empty tiles for test")
    if empties.size() >= 2:
        game._collapse_bridge(empties[0])
        check(game.bridge_active and not game._valid_cell(empties[0]),"One collapsed tile")
        game._collapse_bridge(empties[1])
        check(game.turn_number == 2 and not game.bridge_active and game.collapsed.size() == 2,"Two collapsed tiles and next round")
    reset_board()
    game._add_piece("Odin",0,4,Vector2i(0,4))
    game._add_piece("Thor",0,5,Vector2i(1,4))
    check(Vector2i(2,4) in game._movement_cells(0),"Pass through friend")
    check(Vector2i(1,4) not in game._movement_cells(0),"Cannot stop on friend")
    game._add_piece("Garm",1,4,Vector2i(0,3))
    check(game._movement_cells(0).is_empty(),"Enemy adjacency blocks movement")
    reset_board()
    game._add_piece("Thor",0,5,Vector2i(5,4))
    var moves: Array[Vector2i] = game._movement_cells(0)
    check(Vector2i(6,4) in moves and Vector2i(7,4) not in moves,"River crossing only one step")
    reset_board()
    game._add_piece("Freke/Gere",0,2,Vector2i(0,4))
    game.advanced = true
    check(Vector2i(5,4) in game._movement_cells(0) and Vector2i(6,4) not in game._movement_cells(0),"Teleport up to five")
    reset_board()
    game.advanced = true
    game._add_piece("Frey",0,3,Vector2i(2,4))
    game._add_piece("Garm",1,4,Vector2i(5,4))
    check(game._use_storm(unit("Frey"),unit("Garm")),"Storm activates")
    game.current_side = 1
    check(game._movement_cells(1).is_empty(),"Storm prevents movement")
    game._advance_phase()
    check(game.storm_target.is_empty(),"Storm expires after movement phase")
    reset_board()
    game._add_piece("Thor",0,5,Vector2i(1,4))
    game._add_piece("Odin",0,4,Vector2i(2,3))
    game._add_piece("Garm",1,4,Vector2i(2,4))
    game.attack_phase = true
    var group: Array[Dictionary] = [unit("Thor"),unit("Odin")]
    check(game._attack_difference(group,unit("Garm")) == 5,"Combined strength")
    check(game._combat_group(group,unit("Garm"),1,false),"Group attack legal")
    check(unit("Garm").hp == 4 and unit("Thor").acted and unit("Odin").acted,"Both attackers spent, defender wounded")
    reset_board()
    game._add_piece("Wojownicy",0,1,Vector2i(1,4))
    game._add_piece("Garm",1,4,Vector2i(2,4))
    game.attack_phase = true
    group = [unit("Wojownicy")]
    check(game._combat_group(group,unit("Garm"),5,false),"Retreat outcome")
    check(game.retreat_side == 1 and game.retreat_queue.size() == 1,"Opponent controls retreat")
    var options: Array[Vector2i] = game._retreat_options(group[0])
    if not options.is_empty():
        game._retreat_to(options[0])
        check(game._pos(group[0]) == options[0] and game.retreat_queue.is_empty(),"Retreat selection")
    reset_board()
    game._add_piece("Loki",1,4,Vector2i(13,9))
    game.bridge_active = true
    game.bridge_remaining = 2
    game._collapse_bridge(Vector2i(13,9))
    check(game.game_over and game.winner == 0,"Loki on collapsing hex loses immediately")
    var expected := [
        "AU AU DRAW DRAW BU BU BP BP BP BP BP",
        "AP AU AU DRAW DRAW BU BU BP BP BP BP",
        "AP AP AU AU DRAW DRAW BU BU BP BP BP",
        "AP AP AP AU AU DRAW DRAW BU BU BP BP",
        "AP AP AP AP AU AU DRAW DRAW BU BU BP",
        "AP AP AP AP AP AU AU DRAW DRAW BU BU"]
    for row in range(6):
        for col in range(11):
            check(Rules.outcome(col-5,row+1,"Thor",false) == expected[row].split(" ")[col],"Combat table")
    check(Rules.outcome(5,6,"Sif",true) == "DRAW","Legacy helper unchanged")
    check(Rules.outcome(0,1,"Yggdrasill",true) == "DRAW","Tree advanced retreat")
    check(Rules.attack_power("Thor",5,"Jormungandr","las",true,true,[]) == 5,"Nonstacking terrain and matchup")
    game.free()
    if failures == 0:
        print("PASS Ragnarok rules")
    else:
        print("FAIL Ragnarok rules: %d" % failures)
    quit(0 if failures == 0 else 1)
